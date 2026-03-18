import os
from pathlib import Path

from dotenv import load_dotenv
from flask import Flask, render_template, request

try:
    from .db import get_conn
    from .services.ocr_service import OCRService, save_upload
    from .services.qa_service import (
        build_answer,
        classify_subject,
        fetch_related_topics,
        fetch_similar_questions,
        fetch_subject_id,
        fetch_topic_for_question,
    )
except ImportError:
    from db import get_conn
    from services.ocr_service import OCRService, save_upload
    from services.qa_service import (
        build_answer,
        classify_subject,
        fetch_related_topics,
        fetch_similar_questions,
        fetch_subject_id,
        fetch_topic_for_question,
    )


load_dotenv()

app = Flask(__name__)
app.config["SECRET_KEY"] = os.getenv("SECRET_KEY", "dev-secret")
app.config["UPLOAD_FOLDER"] = os.getenv("UPLOAD_FOLDER", "uploads")
app.config["OCR_ENGINE"] = os.getenv("OCR_ENGINE", "easyocr")

Path(app.config["UPLOAD_FOLDER"]).mkdir(parents=True, exist_ok=True)
ocr_service = OCRService(app.config["OCR_ENGINE"])


def get_or_create_default_student() -> int:
    with get_conn() as conn:
        with conn.cursor() as cur:
            cur.execute("SELECT student_id FROM students ORDER BY student_id LIMIT 1")
            row = cur.fetchone()
            if row:
                return row[0]

            cur.execute(
                """
                INSERT INTO students (full_name, email, grade_level)
                VALUES (%s, %s, %s)
                RETURNING student_id
                """,
                ("Guest Student", "guest.student@example.com", 8),
            )
            return cur.fetchone()[0]


def store_query_and_answer(
    student_id: int,
    subject_id: int,
    topic_id,
    question_text: str,
    source_type: str,
    ocr_text,
    image_path,
    answer_payload,
):
    with get_conn() as conn:
        with conn.cursor() as cur:
            cur.execute(
                """
                INSERT INTO queries (
                    student_id, subject_id, topic_id, question_text, source_type,
                    ocr_text, image_path, difficulty_score, status
                )
                VALUES (
                    %s, %s, %s, %s, %s,
                    %s, %s,
                    calculate_difficulty_level(%s, %s, %s),
                    'answered'
                )
                RETURNING query_id
                """,
                (
                    student_id,
                    subject_id,
                    topic_id,
                    question_text,
                    source_type,
                    ocr_text,
                    image_path,
                    question_text,
                    subject_id,
                    topic_id,
                ),
            )
            query_id = cur.fetchone()[0]

            cur.execute(
                """
                INSERT INTO answers (query_id, direct_answer, step_by_step, related_recommendations, confidence_score)
                VALUES (%s, %s, %s, %s, %s)
                """,
                (
                    query_id,
                    answer_payload["direct_answer"],
                    answer_payload["step_by_step"],
                    answer_payload["related_recommendations"],
                    0.88,
                ),
            )

            cur.execute(
                "CALL log_user_query(%s, %s, %s)",
                (query_id, "answer_generated", "Answer and steps generated"),
            )

            return query_id


@app.route("/", methods=["GET", "POST"])
def index():
    result = None
    error = None

    if request.method == "POST":
        question_text = (request.form.get("question_text") or "").strip()
        subject_hint = request.form.get("subject") or None
        uploaded_image = request.files.get("question_image")

        source_type = "text"
        image_path = None
        ocr_text = None

        try:
            if uploaded_image and uploaded_image.filename:
                source_type = "image"
                image_path = save_upload(uploaded_image, app.config["UPLOAD_FOLDER"])
                ocr_text = ocr_service.extract_text(image_path)

                if not question_text:
                    question_text = ocr_text

            if not question_text:
                raise ValueError("Please provide a question as text or upload a readable image.")

            subject_name = classify_subject(question_text, subject_hint)
            subject_id = fetch_subject_id(subject_name)
            topic = fetch_topic_for_question(subject_id, question_text)
            topic_id = topic["topic_id"] if topic else None
            topic_name = topic["topic_name"] if topic else None

            similar_questions = fetch_similar_questions(question_text, subject_id)
            answer_payload = build_answer(subject_name, question_text, topic_name)
            related_topics = fetch_related_topics(subject_id, topic_id)

            answer_payload["related_recommendations"] = (
                answer_payload["related_recommendations"]
                + "\nRelated topics: "
                + ", ".join(related_topics)
            )

            student_id = get_or_create_default_student()
            query_id = store_query_and_answer(
                student_id=student_id,
                subject_id=subject_id,
                topic_id=topic_id,
                question_text=question_text,
                source_type=source_type,
                ocr_text=ocr_text,
                image_path=image_path,
                answer_payload=answer_payload,
            )

            result = {
                "query_id": query_id,
                "question": question_text,
                "subject": subject_name,
                "topic": topic_name or "Unclassified",
                "source_type": source_type,
                "ocr_text": ocr_text,
                "direct_answer": answer_payload["direct_answer"],
                "steps": answer_payload["step_by_step"],
                "related": answer_payload["related_recommendations"],
                "similar_questions": similar_questions,
            }
        except Exception as exc:
            error = str(exc)

    return render_template("index.html", result=result, error=error)


if __name__ == "__main__":
    app.run(debug=True)
