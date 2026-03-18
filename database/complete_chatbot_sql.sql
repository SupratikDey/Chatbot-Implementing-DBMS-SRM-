-- =========================================================
-- Intelligent Student Doubt Chatbot - Complete SQL Script
-- PostgreSQL-compatible (PL/pgSQL for procedures/functions)
-- Output order:
-- 1) CREATE TABLE
-- 2) INSERT
-- 3) QUERIES
-- 4) VIEWS
-- 5) FUNCTIONS / PROCEDURES
-- 6) TRIGGERS
-- 7) CURSOR
-- =========================================================

-- Optional cleanup for repeatable execution
DROP VIEW IF EXISTS frequently_asked_questions;
DROP VIEW IF EXISTS student_query_summary;

DROP TABLE IF EXISTS query_log CASCADE;
DROP TABLE IF EXISTS answers CASCADE;
DROP TABLE IF EXISTS queries CASCADE;
DROP TABLE IF EXISTS topics CASCADE;
DROP TABLE IF EXISTS subjects CASCADE;
DROP TABLE IF EXISTS students CASCADE;


-- =========================================================
-- 1. CREATE TABLE
-- =========================================================

CREATE TABLE students (
    student_id      SERIAL PRIMARY KEY,
    name            VARCHAR(100) NOT NULL,
    email           VARCHAR(150) NOT NULL UNIQUE,
    grade_level     INT NOT NULL CHECK (grade_level BETWEEN 6 AND 12),
    created_at      TIMESTAMP NOT NULL DEFAULT CURRENT_TIMESTAMP
);

CREATE TABLE subjects (
    subject_id      SERIAL PRIMARY KEY,
    subject_name    VARCHAR(50) NOT NULL UNIQUE,
    CHECK (subject_name IN ('Mathematics', 'Science', 'History'))
);

CREATE TABLE topics (
    topic_id        SERIAL PRIMARY KEY,
    subject_id      INT NOT NULL REFERENCES subjects(subject_id) ON DELETE CASCADE,
    topic_name      VARCHAR(100) NOT NULL,
    UNIQUE (subject_id, topic_name)
);

CREATE TABLE queries (
    query_id        SERIAL PRIMARY KEY,
    student_id      INT NOT NULL REFERENCES students(student_id) ON DELETE CASCADE,
    topic_id        INT NOT NULL REFERENCES topics(topic_id) ON DELETE RESTRICT,
    query_text      TEXT NOT NULL,
    source_type     VARCHAR(10) NOT NULL DEFAULT 'text',
    created_at      TIMESTAMP NOT NULL DEFAULT CURRENT_TIMESTAMP,
    CHECK (source_type IN ('text', 'image'))
);

CREATE TABLE answers (
    answer_id           SERIAL PRIMARY KEY,
    query_id            INT NOT NULL UNIQUE REFERENCES queries(query_id) ON DELETE CASCADE,
    answer_text         TEXT NOT NULL,
    step_by_step        TEXT NOT NULL,
    difficulty_level    INT NOT NULL CHECK (difficulty_level BETWEEN 1 AND 5),
    created_at          TIMESTAMP NOT NULL DEFAULT CURRENT_TIMESTAMP
);

CREATE TABLE query_log (
    log_id           SERIAL PRIMARY KEY,
    query_id         INT NOT NULL REFERENCES queries(query_id) ON DELETE CASCADE,
    event_type       VARCHAR(30) NOT NULL DEFAULT 'query_received',
    log_timestamp    TIMESTAMP NOT NULL DEFAULT CURRENT_TIMESTAMP,
    CHECK (event_type IN ('query_received', 'answer_added', 'manual_note'))
);


-- =========================================================
-- 2. INSERT SAMPLE DATA (15+ realistic records across tables)
-- =========================================================

INSERT INTO students (name, email, grade_level) VALUES
('Aarav Sharma', 'aarav.sharma@example.com', 8),
('Diya Menon', 'diya.menon@example.com', 9),
('Ishan Patel', 'ishan.patel@example.com', 10),
('Meera Iyer', 'meera.iyer@example.com', 7),
('Riya Gupta', 'riya.gupta@example.com', 11);

INSERT INTO subjects (subject_name) VALUES
('Mathematics'),
('Science'),
('History');

INSERT INTO topics (subject_id, topic_name) VALUES
(1, 'Algebra'),
(1, 'Geometry'),
(1, 'Calculus Basics'),
(2, 'Motion'),
(2, 'Cells'),
(2, 'Chemical Reactions'),
(3, 'Ancient Civilizations'),
(3, 'World War II'),
(3, 'Indian Freedom Movement');

INSERT INTO queries (student_id, topic_id, query_text, source_type) VALUES
(1, 1, 'How do I solve 3x + 7 = 22?', 'text'),
(2, 1, 'How do I solve 3x + 7 = 22?', 'text'),
(3, 2, 'How to calculate area of a triangle?', 'text'),
(4, 3, 'Find derivative of x^2 + 5x', 'image'),
(5, 4, 'Difference between speed and velocity?', 'text'),
(1, 5, 'Why are mitochondria called powerhouse?', 'text'),
(2, 6, 'What is rusting and why does it happen?', 'text'),
(3, 7, 'What made Indus Valley civilization unique?', 'text'),
(4, 8, 'Main causes of World War II?', 'text'),
(5, 9, 'Importance of Quit India Movement?', 'text'),
(1, 4, 'Define acceleration with example.', 'image'),
(2, 5, 'Function of nucleus in a cell?', 'text');

INSERT INTO answers (query_id, answer_text, step_by_step, difficulty_level) VALUES
(1, 'x = 5',
 '1) Subtract 7 from both sides. 2) Divide by 3. 3) Verify value.', 2),
(2, 'x = 5',
 '1) Subtract 7 from both sides. 2) Divide by 3. 3) Check in original equation.', 2),
(3, 'Area of triangle = 1/2 x base x height',
 '1) Identify base and height. 2) Multiply them. 3) Divide by 2.', 2),
(4, 'Derivative of x^2 + 5x is 2x + 5',
 '1) d/dx(x^2)=2x. 2) d/dx(5x)=5. 3) Add results.', 3),
(5, 'Speed is scalar; velocity is vector.',
 '1) Define distance and displacement. 2) Relate each to time. 3) Compare direction.', 2),
(6, 'Mitochondria generate energy through respiration.',
 '1) Cells need energy. 2) Mitochondria release usable energy. 3) Hence powerhouse.', 2),
(7, 'Rusting is oxidation of iron in presence of moisture and oxygen.',
 '1) Iron reacts with oxygen. 2) Water speeds reaction. 3) Rust forms over time.', 3),
(8, 'The civilization had planned cities and drainage systems.',
 '1) Note city planning. 2) Observe drainage and trade. 3) Compare with peers.', 3),
(9, 'Treaty tensions, expansionism, and invasion of Poland were key causes.',
 '1) Post-WWI tensions. 2) Aggressive expansion. 3) Trigger events in 1939.', 4),
(10, 'It intensified the demand for immediate independence.',
 '1) Started in 1942. 2) Mass movement spread. 3) Increased pressure on colonial rule.', 3),
(11, 'Acceleration is change in velocity per unit time.',
 '1) Write a=(v-u)/t. 2) Put values. 3) Keep units m/s^2.', 3),
(12, 'Nucleus stores genetic material and controls cell activities.',
 '1) Locate nucleus. 2) Understand DNA role. 3) Connect to cell control.', 2);

-- Manual log rows (trigger rows are added later for new inserts)
INSERT INTO query_log (query_id, event_type) VALUES
(1, 'manual_note'),
(5, 'manual_note'),
(9, 'manual_note');


-- =========================================================
-- 3. AGGREGATE / SET / COMPLEX QUERIES
-- =========================================================

-- 3A. AGGREGATE FUNCTIONS (COUNT, AVG, MAX, MIN + GROUP BY + HAVING)

-- Most asked topics
SELECT
    t.topic_name,
    COUNT(q.query_id) AS total_asked
FROM topics t
LEFT JOIN queries q ON q.topic_id = t.topic_id
GROUP BY t.topic_name
HAVING COUNT(q.query_id) >= 1
ORDER BY total_asked DESC, t.topic_name;

-- Average / max / min difficulty per subject
SELECT
    s.subject_name,
    COUNT(a.answer_id) AS answered_count,
    ROUND(AVG(a.difficulty_level)::numeric, 2) AS avg_difficulty,
    MAX(a.difficulty_level) AS max_difficulty,
    MIN(a.difficulty_level) AS min_difficulty
FROM subjects s
JOIN topics t ON t.subject_id = s.subject_id
JOIN queries q ON q.topic_id = t.topic_id
JOIN answers a ON a.query_id = q.query_id
GROUP BY s.subject_name
HAVING COUNT(a.answer_id) >= 2
ORDER BY s.subject_name;

-- 3B. SET OPERATIONS (UNION / INTERSECT / EXCEPT)

-- Topics asked in Mathematics OR Science
SELECT DISTINCT t.topic_name
FROM topics t
JOIN subjects s ON s.subject_id = t.subject_id
JOIN queries q ON q.topic_id = t.topic_id
WHERE s.subject_name = 'Mathematics'
UNION
SELECT DISTINCT t.topic_name
FROM topics t
JOIN subjects s ON s.subject_id = t.subject_id
JOIN queries q ON q.topic_id = t.topic_id
WHERE s.subject_name = 'Science';

-- Common asked topics between Mathematics and Science (typically empty by domain, but valid INTERSECT)
SELECT DISTINCT t.topic_name
FROM topics t
JOIN subjects s ON s.subject_id = t.subject_id
JOIN queries q ON q.topic_id = t.topic_id
WHERE s.subject_name = 'Mathematics'
INTERSECT
SELECT DISTINCT t.topic_name
FROM topics t
JOIN subjects s ON s.subject_id = t.subject_id
JOIN queries q ON q.topic_id = t.topic_id
WHERE s.subject_name = 'Science';

-- Students who asked queries EXCEPT students who asked History queries
SELECT DISTINCT st.name
FROM students st
JOIN queries q ON q.student_id = st.student_id
EXCEPT
SELECT DISTINCT st.name
FROM students st
JOIN queries q ON q.student_id = st.student_id
JOIN topics t ON t.topic_id = q.topic_id
JOIN subjects s ON s.subject_id = t.subject_id
WHERE s.subject_name = 'History';

-- 3C. COMPLEX QUERIES

-- INNER JOIN across multiple tables
SELECT
    q.query_id,
    st.name AS student_name,
    s.subject_name,
    t.topic_name,
    a.difficulty_level
FROM queries q
INNER JOIN students st ON st.student_id = q.student_id
INNER JOIN topics t ON t.topic_id = q.topic_id
INNER JOIN subjects s ON s.subject_id = t.subject_id
INNER JOIN answers a ON a.query_id = q.query_id
ORDER BY q.query_id;

-- LEFT JOIN to keep all topics
SELECT
    t.topic_name,
    q.query_id,
    q.query_text
FROM topics t
LEFT JOIN queries q ON q.topic_id = t.topic_id
ORDER BY t.topic_name, q.query_id;

-- RIGHT JOIN to keep all queries even if answer missing
SELECT
    q.query_id,
    q.query_text,
    a.answer_text
FROM answers a
RIGHT JOIN queries q ON q.query_id = a.query_id
ORDER BY q.query_id;

-- Nested subquery: queries with difficulty above overall average
SELECT
    q.query_id,
    q.query_text,
    a.difficulty_level
FROM queries q
JOIN answers a ON a.query_id = q.query_id
WHERE a.difficulty_level > (
    SELECT AVG(difficulty_level) FROM answers
)
ORDER BY a.difficulty_level DESC;

-- Correlated subquery: per-student above their own average difficulty
SELECT
    st.name,
    q.query_id,
    a.difficulty_level
FROM students st
JOIN queries q ON q.student_id = st.student_id
JOIN answers a ON a.query_id = q.query_id
WHERE a.difficulty_level > (
    SELECT AVG(a2.difficulty_level)
    FROM queries q2
    JOIN answers a2 ON a2.query_id = q2.query_id
    WHERE q2.student_id = st.student_id
)
ORDER BY st.name;


-- =========================================================
-- 4. VIEWS
-- =========================================================

CREATE OR REPLACE VIEW frequently_asked_questions AS
SELECT
    s.subject_name,
    t.topic_name,
    LOWER(q.query_text) AS normalized_query,
    COUNT(*) AS times_asked,
    MAX(q.created_at) AS last_asked_at
FROM queries q
JOIN topics t ON t.topic_id = q.topic_id
JOIN subjects s ON s.subject_id = t.subject_id
GROUP BY s.subject_name, t.topic_name, LOWER(q.query_text)
HAVING COUNT(*) >= 2;

CREATE OR REPLACE VIEW student_query_summary AS
SELECT
    st.student_id,
    st.name,
    st.grade_level,
    COUNT(q.query_id) AS total_queries,
    COUNT(a.answer_id) AS total_answered,
    ROUND(AVG(a.difficulty_level)::numeric, 2) AS avg_difficulty,
    MAX(q.created_at) AS last_query_time
FROM students st
LEFT JOIN queries q ON q.student_id = st.student_id
LEFT JOIN answers a ON a.query_id = q.query_id
GROUP BY st.student_id, st.name, st.grade_level;


-- =========================================================
-- 5. FUNCTIONS / PROCEDURES (with exception handling)
-- =========================================================

-- Function: calculate difficulty level from query text
CREATE OR REPLACE FUNCTION calculate_difficulty_level(p_query_text TEXT)
RETURNS INT
LANGUAGE plpgsql
AS $$
DECLARE
    text_len INT;
    word_count INT;
    difficulty INT;
BEGIN
    IF p_query_text IS NULL OR BTRIM(p_query_text) = '' THEN
        RAISE EXCEPTION 'Query text cannot be null or empty';
    END IF;

    text_len := LENGTH(p_query_text);
    word_count := COALESCE(array_length(regexp_split_to_array(BTRIM(p_query_text), '\s+'), 1), 0);

    difficulty := CASE
        WHEN text_len < 25 AND word_count <= 6 THEN 1
        WHEN text_len < 45 AND word_count <= 10 THEN 2
        WHEN text_len < 70 AND word_count <= 16 THEN 3
        WHEN text_len < 110 THEN 4
        ELSE 5
    END;

    RETURN difficulty;
EXCEPTION
    WHEN OTHERS THEN
        RAISE NOTICE 'Difficulty calculation failed: %', SQLERRM;
        RETURN 3;
END;
$$;

-- Procedure: insert a new query and (manually) log it
CREATE OR REPLACE PROCEDURE insert_new_query_and_log(
    p_student_id INT,
    p_topic_id INT,
    p_query_text TEXT,
    p_source_type VARCHAR DEFAULT 'text'
)
LANGUAGE plpgsql
AS $$
DECLARE
    v_query_id INT;
BEGIN
    IF p_source_type NOT IN ('text', 'image') THEN
        RAISE EXCEPTION 'Invalid source_type: %', p_source_type;
    END IF;

    INSERT INTO queries (student_id, topic_id, query_text, source_type)
    VALUES (p_student_id, p_topic_id, p_query_text, p_source_type)
    RETURNING query_id INTO v_query_id;

    INSERT INTO query_log (query_id, event_type)
    VALUES (v_query_id, 'manual_note');

    RAISE NOTICE 'Query inserted successfully with query_id=%', v_query_id;
EXCEPTION
    WHEN foreign_key_violation THEN
        RAISE NOTICE 'Insert failed: student_id or topic_id does not exist';
    WHEN not_null_violation THEN
        RAISE NOTICE 'Insert failed: required value missing';
    WHEN check_violation THEN
        RAISE NOTICE 'Insert failed: check constraint violation';
    WHEN OTHERS THEN
        RAISE NOTICE 'Unexpected insert error: %', SQLERRM;
END;
$$;


-- =========================================================
-- 6. TRIGGERS
-- =========================================================

-- Trigger function: auto-log whenever new query is added
CREATE OR REPLACE FUNCTION trg_auto_log_new_query()
RETURNS TRIGGER
LANGUAGE plpgsql
AS $$
BEGIN
    INSERT INTO query_log (query_id, event_type)
    VALUES (NEW.query_id, 'query_received');
    RETURN NEW;
EXCEPTION
    WHEN OTHERS THEN
        RAISE NOTICE 'Trigger log failure for query_id=%: %', NEW.query_id, SQLERRM;
        RETURN NEW;
END;
$$;

DROP TRIGGER IF EXISTS after_query_insert ON queries;

CREATE TRIGGER after_query_insert
AFTER INSERT ON queries
FOR EACH ROW
EXECUTE FUNCTION trg_auto_log_new_query();

-- Demonstration insert to fire trigger
INSERT INTO queries (student_id, topic_id, query_text, source_type)
VALUES (3, 1, 'Can you explain solving linear equations quickly?', 'text');


-- =========================================================
-- 7. CURSOR (iterate over queries and print summary)
-- =========================================================

CREATE OR REPLACE PROCEDURE iterate_query_summary()
LANGUAGE plpgsql
AS $$
DECLARE
    cur_queries CURSOR FOR
        SELECT
            q.query_id,
            st.name,
            s.subject_name,
            t.topic_name,
            q.created_at
        FROM queries q
        JOIN students st ON st.student_id = q.student_id
        JOIN topics t ON t.topic_id = q.topic_id
        JOIN subjects s ON s.subject_id = t.subject_id
        ORDER BY q.created_at DESC;

    rec RECORD;
BEGIN
    OPEN cur_queries;

    LOOP
        FETCH cur_queries INTO rec;
        EXIT WHEN NOT FOUND;

        RAISE NOTICE 'Query % | Student: % | Subject: % | Topic: % | Time: %',
            rec.query_id, rec.name, rec.subject_name, rec.topic_name, rec.created_at;
    END LOOP;

    CLOSE cur_queries;
EXCEPTION
    WHEN OTHERS THEN
        IF cur_queries IS NOT NULL THEN
            CLOSE cur_queries;
        END IF;
        RAISE NOTICE 'Cursor iteration failed: %', SQLERRM;
END;
$$;


-- =========================================================
-- Optional execution examples
-- =========================================================
-- SELECT * FROM frequently_asked_questions;
-- SELECT * FROM student_query_summary;
-- CALL insert_new_query_and_log(1, 2, 'How to find perimeter of a triangle?', 'text');
-- CALL iterate_query_summary();
