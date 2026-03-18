-- Enable required extension (MySQL alternative for trigram search)
-- Note: MySQL doesn't have built-in trigram indexes, consider using FULLTEXT instead

-- Drop views and tables in correct order
DROP VIEW IF EXISTS vw_student_usage_summary;
DROP VIEW IF EXISTS vw_frequently_asked_questions;
DROP TABLE IF EXISTS query_log;
DROP TABLE IF EXISTS answers;
DROP TABLE IF EXISTS queries;
DROP TABLE IF EXISTS students;
DROP TABLE IF EXISTS topics;
DROP TABLE IF EXISTS subjects;

-- Create subjects table
CREATE TABLE subjects (
    subject_id INT AUTO_INCREMENT PRIMARY KEY,
    subject_name VARCHAR(30) NOT NULL UNIQUE,
    description TEXT NOT NULL,
    CONSTRAINT check_subject_name CHECK (subject_name IN ('Mathematics', 'Science', 'History'))
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4;

-- Create topics table
CREATE TABLE topics (
    topic_id INT AUTO_INCREMENT PRIMARY KEY,
    subject_id INT NOT NULL,
    topic_name VARCHAR(100) NOT NULL,
    description TEXT NOT NULL,
    difficulty_base INT NOT NULL CHECK (difficulty_base BETWEEN 1 AND 5),
    concept_tags JSON NOT NULL DEFAULT (JSON_ARRAY()),
    FOREIGN KEY (subject_id) REFERENCES subjects(subject_id) ON DELETE CASCADE,
    UNIQUE KEY unique_subject_topic (subject_id, topic_name)
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4;

-- Create students table
CREATE TABLE students (
    student_id INT AUTO_INCREMENT PRIMARY KEY,
    full_name VARCHAR(120) NOT NULL,
    email VARCHAR(150) NOT NULL UNIQUE,
    grade_level INT NOT NULL CHECK (grade_level BETWEEN 6 AND 12),
    created_at TIMESTAMP NOT NULL DEFAULT CURRENT_TIMESTAMP,
    CONSTRAINT check_email_format CHECK (email LIKE '%@%.%')
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4;

-- Create queries table
CREATE TABLE queries (
    query_id INT AUTO_INCREMENT PRIMARY KEY,
    student_id INT NOT NULL,
    subject_id INT NOT NULL,
    topic_id INT NULL,
    question_text TEXT NOT NULL,
    source_type VARCHAR(10) NOT NULL,
    ocr_text TEXT NULL,
    image_path TEXT NULL,
    difficulty_score DECIMAL(4,2) NOT NULL CHECK (difficulty_score BETWEEN 1 AND 5),
    status VARCHAR(20) NOT NULL DEFAULT 'answered',
    asked_at TIMESTAMP NOT NULL DEFAULT CURRENT_TIMESTAMP,
    FOREIGN KEY (student_id) REFERENCES students(student_id) ON DELETE CASCADE,
    FOREIGN KEY (subject_id) REFERENCES subjects(subject_id),
    FOREIGN KEY (topic_id) REFERENCES topics(topic_id),
    CONSTRAINT check_source_type CHECK (source_type IN ('text', 'image')),
    CONSTRAINT check_status CHECK (status IN ('pending', 'answered', 'reviewed')),
    CONSTRAINT check_source_consistency CHECK (
        (source_type = 'text' AND image_path IS NULL)
        OR (source_type = 'image' AND image_path IS NOT NULL)
    )
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4;

-- Create answers table
CREATE TABLE answers (
    answer_id INT AUTO_INCREMENT PRIMARY KEY,
    query_id INT NOT NULL UNIQUE,
    direct_answer TEXT NOT NULL,
    step_by_step TEXT NOT NULL,
    related_recommendations TEXT NOT NULL,
    confidence_score DECIMAL(4,2) NOT NULL CHECK (confidence_score BETWEEN 0 AND 1),
    answered_at TIMESTAMP NOT NULL DEFAULT CURRENT_TIMESTAMP,
    FOREIGN KEY (query_id) REFERENCES queries(query_id) ON DELETE CASCADE
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4;

-- Create query_log table
CREATE TABLE query_log (
    log_id INT AUTO_INCREMENT PRIMARY KEY,
    query_id INT NOT NULL,
    event_type VARCHAR(40) NOT NULL,
    details TEXT NOT NULL,
    created_at TIMESTAMP NOT NULL DEFAULT CURRENT_TIMESTAMP,
    FOREIGN KEY (query_id) REFERENCES queries(query_id) ON DELETE CASCADE,
    CONSTRAINT check_event_type CHECK (event_type IN ('query_received', 'ocr_processed', 'similarity_checked', 'answer_generated', 'manual_audit'))
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4;

-- Create indexes (MySQL alternative)
CREATE INDEX idx_queries_student_date ON queries(student_id, asked_at DESC);
CREATE INDEX idx_topics_subject ON topics(subject_id);

-- For text search, use FULLTEXT index instead of trigram
CREATE FULLTEXT INDEX idx_queries_question_fulltext ON queries(question_text);

-- MySQL doesn't have native array type, using JSON instead
-- Also, MySQL stored functions/procedures have different syntax

DELIMITER //

-- Function to calculate difficulty level
DELIMITER //

CREATE FUNCTION calculate_difficulty_level(
    p_question_text TEXT,
    p_subject_id INT,
    p_topic_id INT
)
RETURNS DECIMAL(4,2)
DETERMINISTIC
BEGIN
    DECLARE word_count INT DEFAULT 0;
    DECLARE symbol_count INT DEFAULT 0;
    DECLARE base_difficulty DECIMAL(4,2) DEFAULT 2.00;
    DECLARE computed_score DECIMAL(4,2);

    IF p_question_text IS NULL OR TRIM(p_question_text) = '' THEN
        SIGNAL SQLSTATE '45000' 
        SET MESSAGE_TEXT = 'Question text cannot be empty';
    END IF;

    SET word_count = LENGTH(p_question_text) - LENGTH(REPLACE(p_question_text, ' ', '')) + 1;

    SET symbol_count = LENGTH(p_question_text) - LENGTH(REPLACE(p_question_text, ' ', ''));

    IF p_topic_id IS NOT NULL THEN
        SELECT COALESCE(difficulty_base, 2.00) INTO base_difficulty
        FROM topics
        WHERE topic_id = p_topic_id;
    ELSE
        SELECT COALESCE(AVG(difficulty_base), 2.00) INTO base_difficulty
        FROM topics
        WHERE subject_id = p_subject_id;
    END IF;

    SET computed_score = LEAST(5.00, GREATEST(1.00, 
        base_difficulty + (word_count / 18.0) + (symbol_count / 12.0)));

    RETURN ROUND(computed_score, 2);
END//

DELIMITER ;
RETURNS DECIMAL(4,2)
DETERMINISTIC
BEGIN
    DECLARE word_count INT DEFAULT 0;
    DECLARE symbol_count INT DEFAULT 0;
    DECLARE base_difficulty DECIMAL(4,2) DEFAULT 2.00;
    DECLARE computed_score DECIMAL(4,2);
    
    IF p_question_text IS NULL OR TRIM(p_question_text) = '' THEN
        SIGNAL SQLSTATE '45000' 
        SET MESSAGE_TEXT = 'Question text cannot be empty';
    END IF;
    
    -- Count words (simplified version)
    SET word_count = LENGTH(p_question_text) - LENGTH(REPLACE(p_question_text, ' ', '')) + 1;
    
    -- Count symbols (non-alphanumeric, non-space)
    SET symbol_count = LENGTH(p_question_text) - LENGTH(REPLACE(p_question_text, ' ', ''));
    
    -- Get base difficulty
    IF p_topic_id IS NOT NULL THEN
        SELECT COALESCE(difficulty_base, 2.00) INTO base_difficulty
        FROM topics
        WHERE topic_id = p_topic_id;
    ELSE
        SELECT COALESCE(AVG(difficulty_base), 2.00) INTO base_difficulty
        FROM topics
        WHERE subject_id = p_subject_id;
    END IF;
    
    -- Calculate score
    SET computed_score := LEAST(5.00, GREATEST(1.00, 
        base_difficulty + (word_count / 18.0) + (symbol_count / 12.0)));
    
    RETURN ROUND(computed_score, 2);
END//

-- Procedure to log user query
CREATE PROCEDURE log_user_query(
    p_query_id INT,
    p_event_type VARCHAR(40),
    p_details TEXT
)
BEGIN
    DECLARE EXIT HANDLER FOR 1452 -- Foreign key error
        GET DIAGNOSTICS @p1 = RETURNED_SQLSTATE, @p2 = MESSAGE_TEXT;
    
    INSERT INTO query_log (query_id, event_type, details)
    VALUES (p_query_id, p_event_type, COALESCE(p_details, 'System-generated event'));
END//

-- Trigger for auto-logging
CREATE TRIGGER after_query_insert
AFTER INSERT ON queries
FOR EACH ROW
BEGIN
    CALL log_user_query(NEW.query_id, 'query_received', 'Query stored successfully');
END//

-- Procedure to iterate student history
CREATE PROCEDURE iterate_student_query_history(IN p_student_id INT)
BEGIN
    DECLARE done INT DEFAULT FALSE;
    DECLARE v_query_id INT;
    DECLARE v_question_text TEXT;
    DECLARE v_asked_at TIMESTAMP;
    DECLARE v_subject_name VARCHAR(30);
    
    DECLARE history_cursor CURSOR FOR
        SELECT q.query_id, q.question_text, q.asked_at, s.subject_name
        FROM queries q
        INNER JOIN subjects s ON s.subject_id = q.subject_id
        WHERE q.student_id = p_student_id
        ORDER BY q.asked_at DESC;
    
    DECLARE CONTINUE HANDLER FOR NOT FOUND SET done = TRUE;
    
    OPEN history_cursor;
    
    read_loop: LOOP
        FETCH history_cursor INTO v_query_id, v_question_text, v_asked_at, v_subject_name;
        IF done THEN
            LEAVE read_loop;
        END IF;
        
        -- In MySQL, we can't directly RAISE NOTICE, so we'll use SELECT
        SELECT CONCAT('Query ', v_query_id, ' | ', v_subject_name, ' | ', 
                     v_asked_at, ' | ', v_question_text) AS debug_output;
    END LOOP;
    
    CLOSE history_cursor;
END//

DELIMITER ;

-- Create views
CREATE VIEW vw_frequently_asked_questions AS
SELECT
    s.subject_name,
    COALESCE(t.topic_name, 'Unclassified') AS topic_name,
    LOWER(q.question_text) AS normalized_question,
    COUNT(*) AS times_asked,
    AVG(q.difficulty_score) AS average_difficulty,
    MAX(q.asked_at) AS last_asked_at
FROM queries q
INNER JOIN subjects s ON s.subject_id = q.subject_id
LEFT JOIN topics t ON t.topic_id = q.topic_id
GROUP BY s.subject_name, COALESCE(t.topic_name, 'Unclassified'), LOWER(q.question_text)
HAVING COUNT(*) >= 2;

CREATE VIEW vw_student_usage_summary AS
SELECT
    st.student_id,
    st.full_name,
    st.grade_level,
    COUNT(q.query_id) AS total_queries,
    COUNT(a.answer_id) AS answered_queries,
    COALESCE(AVG(q.difficulty_score), 0) AS average_difficulty,
    MAX(q.asked_at) AS latest_query_at,
    MIN(q.difficulty_score) AS easiest_query,
    MAX(q.difficulty_score) AS hardest_query
FROM students st
LEFT JOIN queries q ON q.student_id = st.student_id
LEFT JOIN answers a ON a.query_id = q.query_id
GROUP BY st.student_id, st.full_name, st.grade_level;