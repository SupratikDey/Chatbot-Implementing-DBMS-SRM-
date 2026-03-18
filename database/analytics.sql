-- AGGREGATE FUNCTIONS WITH GROUP BY AND HAVING
SELECT
    s.subject_name,
    COUNT(q.query_id) AS total_queries,
    AVG(q.difficulty_score) AS average_difficulty,
    MAX(q.difficulty_score) AS max_difficulty,
    MIN(q.difficulty_score) AS min_difficulty
FROM queries q
INNER JOIN subjects s ON s.subject_id = q.subject_id
GROUP BY s.subject_name
HAVING COUNT(q.query_id) >= 2;

SELECT
    t.topic_name,
    COUNT(q.query_id) AS times_asked
FROM topics t
LEFT JOIN queries q ON q.topic_id = t.topic_id
GROUP BY t.topic_name
HAVING COUNT(q.query_id) >= 1
ORDER BY times_asked DESC;

-- SET OPERATIONS
SELECT topic_name
FROM topics
WHERE subject_id = (SELECT subject_id FROM subjects WHERE subject_name = 'Mathematics')
UNION
SELECT topic_name
FROM topics
WHERE subject_id = (SELECT subject_id FROM subjects WHERE subject_name = 'Science');

SELECT lower(question_text) AS repeated_question
FROM queries
WHERE subject_id = (SELECT subject_id FROM subjects WHERE subject_name = 'Mathematics')
INTERSECT
SELECT lower(question_text) AS repeated_question
FROM queries
WHERE student_id = 2;

SELECT full_name
FROM students
EXCEPT
SELECT DISTINCT st.full_name
FROM students st
INNER JOIN queries q ON q.student_id = st.student_id
WHERE q.subject_id = (SELECT subject_id FROM subjects WHERE subject_name = 'History');

-- COMPLEX JOINS
SELECT
    q.query_id,
    st.full_name,
    s.subject_name,
    t.topic_name,
    a.direct_answer
FROM queries q
INNER JOIN students st ON st.student_id = q.student_id
INNER JOIN subjects s ON s.subject_id = q.subject_id
LEFT JOIN topics t ON t.topic_id = q.topic_id
LEFT JOIN answers a ON a.query_id = q.query_id;

SELECT
    t.topic_name,
    q.query_id,
    q.question_text
FROM queries q
RIGHT JOIN topics t ON t.topic_id = q.topic_id
ORDER BY t.topic_name, q.query_id;

-- NESTED AND CORRELATED SUBQUERIES
SELECT
    st.full_name,
    q.question_text,
    q.difficulty_score
FROM students st
INNER JOIN queries q ON q.student_id = st.student_id
WHERE q.difficulty_score > (
    SELECT AVG(q2.difficulty_score)
    FROM queries q2
    WHERE q2.student_id = st.student_id
);

SELECT
    s.subject_name,
    t.topic_name,
    (
        SELECT COUNT(*)
        FROM queries q
        WHERE q.topic_id = t.topic_id
    ) AS query_count_for_topic
FROM subjects s
INNER JOIN topics t ON t.subject_id = s.subject_id
WHERE (
    SELECT COUNT(*)
    FROM queries q
    WHERE q.topic_id = t.topic_id
) >= 1;

-- VIEW QUERIES
SELECT * FROM vw_frequently_asked_questions;
SELECT * FROM vw_student_usage_summary;

-- FUNCTION / PROCEDURE / TRIGGER / CURSOR DEMONSTRATION
SELECT calculate_difficulty_level('Explain acceleration with an example.', 2, 4) AS calculated_difficulty;
CALL log_user_query(1, 'manual_audit', 'Analytics script validation log entry');
CALL iterate_student_query_history(1);
