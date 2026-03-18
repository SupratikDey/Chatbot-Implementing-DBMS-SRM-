from typing import Dict, List, Optional

try:
    from ..db import get_conn
except ImportError:
    from db import get_conn


KEYWORD_KB = {
    "Mathematics": {
        "algebra": (
            "To solve a linear equation, isolate the variable using inverse operations.",
            "1. Move constants to one side.\n2. Simplify both sides.\n3. Divide by variable coefficient.\n4. Verify by substitution.",
        ),
        "derivative": (
            "Use derivative rules term by term; for x^n use nx^(n-1).",
            "1. Apply power rule to each term.\n2. Differentiate constants to 0.\n3. Add the results.\n4. Simplify the final expression.",
        ),
        "triangle": (
            "Triangle area is 1/2 x base x height.",
            "1. Identify base and perpendicular height.\n2. Multiply base and height.\n3. Multiply by 1/2.\n4. Add square units.",
        ),
    },
    "Science": {
        "velocity": (
            "Velocity includes direction; speed does not.",
            "1. Define speed as distance/time.\n2. Define velocity as displacement/time.\n3. Compare displacement vs distance.\n4. Conclude velocity needs direction.",
        ),
        "mitochondria": (
            "Mitochondria produce energy through cellular respiration.",
            "1. Cells require energy.\n2. Mitochondria break down nutrients.\n3. Energy is released in usable form.\n4. Hence they are the cell's powerhouse.",
        ),
        "acceleration": (
            "Acceleration is the rate of change of velocity.",
            "1. Write a = (v - u)/t.\n2. Identify initial and final velocity.\n3. Divide velocity change by time.\n4. Include direction in interpretation.",
        ),
    },
    "History": {
        "world war": (
            "World War II was caused by unresolved tensions, aggressive expansion, and failed diplomacy.",
            "1. Treaty aftermath created resentment.\n2. Expansionist policies increased conflict.\n3. Appeasement delayed intervention.\n4. Invasion events triggered full-scale war.",
        ),
        "quit india": (
            "Quit India Movement intensified India's push for immediate independence.",
            "1. Launched in 1942.\n2. Called for end of British rule.\n3. Mass protests and arrests followed.\n4. It accelerated the independence momentum.",
        ),
    },
}


def classify_subject(question: str, subject_hint: Optional[str] = None) -> str:
    if subject_hint in ("Mathematics", "Science", "History"):
        return subject_hint

    q = question.lower()
    math_words = ["equation", "algebra", "derivative", "triangle", "area", "solve"]
    science_words = ["velocity", "speed", "cell", "mitochondria", "atom", "acceleration"]
    history_words = ["war", "movement", "independence", "civilization", "history"]

    if any(w in q for w in math_words):
        return "Mathematics"
    if any(w in q for w in science_words):
        return "Science"
    if any(w in q for w in history_words):
        return "History"
    return "Science"


def fetch_subject_id(subject_name: str) -> int:
    with get_conn() as conn:
        with conn.cursor() as cur:
            cur.execute("SELECT subject_id FROM subjects WHERE subject_name = %s", (subject_name,))
            row = cur.fetchone()
            if not row:
                raise ValueError(f"Subject not configured: {subject_name}")
            return row[0]


def fetch_topic_for_question(subject_id: int, question: str) -> Optional[Dict]:
    with get_conn() as conn:
        with conn.cursor() as cur:
            cur.execute(
                """
                SELECT topic_id, topic_name, concept_tags
                FROM topics
                WHERE subject_id = %s
                ORDER BY similarity(topic_name, %s) DESC
                LIMIT 1
                """,
                (subject_id, question),
            )
            row = cur.fetchone()
            if not row:
                return None
            return {"topic_id": row[0], "topic_name": row[1], "concept_tags": row[2] or []}


def fetch_similar_questions(question: str, subject_id: int, limit: int = 3) -> List[Dict]:
    with get_conn() as conn:
        with conn.cursor() as cur:
            cur.execute(
                """
                SELECT q.query_id, q.question_text, a.direct_answer,
                       similarity(q.question_text, %s) AS sim_score
                FROM queries q
                LEFT JOIN answers a ON a.query_id = q.query_id
                WHERE q.subject_id = %s
                ORDER BY sim_score DESC, q.asked_at DESC
                LIMIT %s
                """,
                (question, subject_id, limit),
            )
            rows = cur.fetchall()

    return [
        {
            "query_id": r[0],
            "question_text": r[1],
            "direct_answer": r[2],
            "similarity": float(r[3]) if r[3] is not None else 0.0,
        }
        for r in rows
    ]


def build_answer(subject: str, question: str, fallback_topic: Optional[str]) -> Dict[str, str]:
    ql = question.lower()
    knowledge = KEYWORD_KB.get(subject, {})

    for keyword, payload in knowledge.items():
        if keyword in ql:
            direct_answer, steps = payload
            break
    else:
        direct_answer = f"This is a {subject} question. Break it into known facts, apply the core rule, and verify your result."
        steps = "1. Identify key terms in the question.\n2. Pick the relevant principle.\n3. Apply it carefully.\n4. Cross-check with an example."

    related = f"Recommended related concepts: {fallback_topic or 'Core fundamentals'}, examples, and previous similar solved questions."
    return {
        "direct_answer": direct_answer,
        "step_by_step": steps,
        "related_recommendations": related,
    }


def fetch_related_topics(subject_id: int, current_topic_id: Optional[int]) -> List[str]:
    with get_conn() as conn:
        with conn.cursor() as cur:
            if current_topic_id is not None:
                cur.execute(
                    """
                    SELECT topic_name
                    FROM topics
                    WHERE subject_id = %s
                      AND topic_id <> %s
                    ORDER BY difficulty_base ASC, topic_name
                    LIMIT 4
                    """,
                    (subject_id, current_topic_id),
                )
            else:
                cur.execute(
                    """
                    SELECT topic_name
                    FROM topics
                    WHERE subject_id = %s
                    ORDER BY difficulty_base ASC, topic_name
                    LIMIT 4
                    """,
                    (subject_id,),
                )
            rows = cur.fetchall()
    return [r[0] for r in rows]
