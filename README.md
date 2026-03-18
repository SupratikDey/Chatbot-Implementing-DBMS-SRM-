# Intelligent Student Doubt Chatbot (DBMS Project)

A full-stack DBMS-based chatbot that accepts text/image questions (OCR), stores and analyzes them using relational SQL, and returns:
- Direct answer
- Step-by-step explanation
- Related concept recommendations

Supported subjects: **Mathematics, Science, History**.

## 1. Project Structure

- `backend/app.py` - Flask app and request pipeline
- `backend/db.py` - PostgreSQL connection handling
- `backend/services/ocr_service.py` - OCR logic (EasyOCR + Tesseract fallback)
- `backend/services/qa_service.py` - SQL retrieval, subject/topic matching, answer generation
- `backend/templates/index.html` - Web UI
- `backend/static/style.css` - Styles
- `database/schema.sql` - Tables, constraints, function, procedure, trigger, cursor, views
- `database/seed.sql` - Initial sample data
- `database/analytics.sql` - Aggregate, joins, set operations, subqueries, view/function/procedure/cursor demo queries

## 2. Setup and Run

## Option A: Docker (Recommended)

```bash
docker compose up --build
```

Open: http://localhost:5000

This initializes PostgreSQL with schema + seed automatically.

## Option B: Local Run

1. Start PostgreSQL and create DB `student_doubt_bot`.
2. Apply SQL scripts:

```bash
psql -U studentbot -d student_doubt_bot -f database/schema.sql
psql -U studentbot -d student_doubt_bot -f database/seed.sql
```

3. Create `.env` from `.env.example` and set `DATABASE_URL`.
4. Install dependencies and run:

```bash
pip install -r requirements.txt
flask --app backend/app.py run
```

## 3. Application Logic Flow

When a student submits a doubt:
1. If image input exists, OCR extracts text.
2. Question is classified to one of Mathematics/Science/History.
3. Query is stored in `queries` (difficulty from SQL function `calculate_difficulty_level`).
4. Similar past questions are retrieved with SQL similarity search.
5. Answer + step-by-step explanation is generated and stored in `answers`.
6. Related topics are fetched via SQL and shown in UI.
7. Trigger logs insertion automatically into `query_log`.

## 4. DBMS Requirements Coverage

### Constraints
Implemented in `database/schema.sql`:
- Primary keys and foreign keys across all core tables.
- `NOT NULL`, `UNIQUE`, and `CHECK` constraints.
- Example checks: allowed subjects, source type (`text|image`), status values, grade range, difficulty range.

### Aggregate Functions
In `database/analytics.sql` and views:
- `COUNT`, `AVG`, `MAX`, `MIN`
- `GROUP BY` and `HAVING`
- Use cases: most asked topics, average difficulty per subject, hardest/easiest queries.

### Set Operations
In `database/analytics.sql`:
- `UNION`: combined topic list across Mathematics and Science
- `INTERSECT`: repeated question overlap query
- `EXCEPT`: students not asking in History

### Complex Queries
In `database/analytics.sql`:
- `INNER JOIN`, `LEFT JOIN`, `RIGHT JOIN`
- Nested and correlated subqueries
- Multi-table retrieval of student-question-answer context

### Views
Defined in `database/schema.sql`:
- `vw_frequently_asked_questions`
- `vw_student_usage_summary`

### Stored Logic (PL/pgSQL)
Defined in `database/schema.sql`:
- Function: `calculate_difficulty_level(...)`
- Procedure: `log_user_query(...)`
- Trigger: `after_query_insert` with `trg_auto_log_query_insert()`
- Cursor: `iterate_student_query_history(...)`
- Exception handling included in function/procedures/trigger

## 5. Minimum Required Tables

Implemented tables:
- `students`
- `queries`
- `subjects`
- `topics`
- `answers`
- `query_log`

## 6. Evaluation Queries

Run:

```bash
psql -U studentbot -d student_doubt_bot -f database/analytics.sql
```

This demonstrates all required DBMS concepts in executable SQL.
