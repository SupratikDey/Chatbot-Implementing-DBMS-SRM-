INSERT INTO subjects (subject_name, description) VALUES
('Mathematics', 'Problem solving in algebra, geometry, arithmetic, and calculus basics.'),
('Science', 'Core concepts from physics, chemistry, and biology.'),
('History', 'World and Indian history topics, events, and timelines.');

INSERT INTO topics (subject_id, topic_name, description, difficulty_base, concept_tags) VALUES
(1, 'Algebra', 'Equations, variables, and simplifying expressions.', 3, ARRAY['equations', 'variables', 'linear']),
(1, 'Geometry', 'Shapes, angles, triangles, and area.', 2, ARRAY['triangles', 'angles', 'area']),
(1, 'Calculus Basics', 'Limits, rates of change, and derivatives.', 4, ARRAY['derivative', 'slope', 'rate of change']),
(2, 'Motion', 'Speed, velocity, acceleration, and Newtonian ideas.', 3, ARRAY['velocity', 'acceleration', 'force']),
(2, 'Atoms and Molecules', 'Atomic structure, compounds, and molecules.', 2, ARRAY['atom', 'molecule', 'compound']),
(2, 'Cells', 'Cell structure, organelles, and functions.', 2, ARRAY['cell', 'nucleus', 'mitochondria']),
(3, 'Ancient Civilizations', 'Early societies and their contributions.', 2, ARRAY['indus valley', 'mesopotamia', 'civilization']),
(3, 'World War II', 'Major events, alliances, and consequences.', 3, ARRAY['allies', 'axis', 'war']),
(3, 'Indian Freedom Movement', 'Events and leaders of the independence struggle.', 3, ARRAY['gandhi', 'swadeshi', 'independence']);

INSERT INTO students (full_name, email, grade_level) VALUES
('Aarav Mehta', 'aarav.mehta@example.com', 8),
('Diya Nair', 'diya.nair@example.com', 9),
('Ishan Rao', 'ishan.rao@example.com', 10),
('Meera Sen', 'meera.sen@example.com', 7),
('Riya Kapoor', 'riya.kapoor@example.com', 11);

INSERT INTO queries (student_id, subject_id, topic_id, question_text, source_type, ocr_text, image_path, difficulty_score, status) VALUES
(1, 1, 1, 'How do I solve 2x + 5 = 15?', 'text', NULL, NULL, calculate_difficulty_level('How do I solve 2x + 5 = 15?', 1, 1), 'answered'),
(2, 1, 1, 'How do I solve 2x + 5 = 15?', 'text', NULL, NULL, calculate_difficulty_level('How do I solve 2x + 5 = 15?', 1, 1), 'answered'),
(3, 1, 2, 'How can I find the area of a triangle?', 'text', NULL, NULL, calculate_difficulty_level('How can I find the area of a triangle?', 1, 2), 'answered'),
(4, 2, 4, 'What is the difference between speed and velocity?', 'text', NULL, NULL, calculate_difficulty_level('What is the difference between speed and velocity?', 2, 4), 'answered'),
(5, 2, 6, 'Explain the function of mitochondria in a cell.', 'text', NULL, NULL, calculate_difficulty_level('Explain the function of mitochondria in a cell.', 2, 6), 'answered'),
(1, 3, 9, 'Why was the Quit India Movement important?', 'text', NULL, NULL, calculate_difficulty_level('Why was the Quit India Movement important?', 3, 9), 'answered'),
(2, 3, 8, 'What were the main causes of World War II?', 'text', NULL, NULL, calculate_difficulty_level('What were the main causes of World War II?', 3, 8), 'answered'),
(3, 1, 3, 'Find the derivative of x^2 + 3x.', 'image', 'Find the derivative of x^2 + 3x.', 'uploads/seed-derivative.png', calculate_difficulty_level('Find the derivative of x^2 + 3x.', 1, 3), 'answered'),
(4, 2, 4, 'What is the difference between speed and velocity?', 'text', NULL, NULL, calculate_difficulty_level('What is the difference between speed and velocity?', 2, 4), 'answered');

INSERT INTO answers (query_id, direct_answer, step_by_step, related_recommendations, confidence_score) VALUES
(1, 'Subtract 5 from both sides to get 2x = 10, then divide by 2. So x = 5.',
'1. Start with 2x + 5 = 15.\n2. Subtract 5 from both sides: 2x = 10.\n3. Divide both sides by 2: x = 5.\n4. Verify by substituting x = 5 back into the equation.',
'Review linear equations, inverse operations, and balancing equations.', 0.95),
(2, 'Subtract 5 from both sides to get 2x = 10, then divide by 2. So x = 5.',
'1. Start with 2x + 5 = 15.\n2. Subtract 5 from both sides: 2x = 10.\n3. Divide both sides by 2: x = 5.\n4. Verify by substituting x = 5 back into the equation.',
'Review linear equations, inverse operations, and balancing equations.', 0.95),
(3, 'Use the formula area = 1/2 x base x height.',
'1. Identify the triangle base and height.\n2. Multiply base by height.\n3. Divide the result by 2.\n4. Write the answer in square units.',
'Review triangle properties, perimeter vs area, and units of measurement.', 0.90),
(4, 'Speed is how fast something moves, while velocity includes both speed and direction.',
'1. Define speed as distance divided by time.\n2. Define velocity as displacement divided by time.\n3. Notice that displacement includes direction.\n4. Therefore velocity needs both magnitude and direction.',
'Review displacement, acceleration, and motion graphs.', 0.92),
(5, 'Mitochondria release energy for the cell through respiration, so they are often called the powerhouse of the cell.',
'1. Cells need energy to perform functions.\n2. Mitochondria break down food molecules during respiration.\n3. This process releases usable energy for the cell.\n4. That is why mitochondria are called the powerhouse of the cell.',
'Review cell organelles, respiration, and ATP.', 0.94),
(6, 'The Quit India Movement intensified the demand for British withdrawal and unified large sections of Indians in mass protest.',
'1. The movement began in 1942.\n2. It demanded an immediate end to British rule.\n3. It triggered protests, arrests, and mass participation.\n4. It strengthened the momentum toward independence.',
'Review Gandhi, Civil Disobedience, and major milestones of the freedom struggle.', 0.89),
(7, 'The main causes included the Treaty of Versailles, expansionist policies of Germany, appeasement, and the invasion of Poland.',
'1. The Treaty of Versailles created resentment in Germany.\n2. Hitler pursued aggressive territorial expansion.\n3. European powers followed appeasement for too long.\n4. Germany invaded Poland in 1939, triggering the war.',
'Review World War I consequences, Hitler rise, and the policy of appeasement.', 0.91),
(8, 'The derivative of x^2 + 3x is 2x + 3.',
'1. Differentiate x^2 to get 2x.\n2. Differentiate 3x to get 3.\n3. Add the derivatives: 2x + 3.\n4. This gives the rate of change of the expression.',
'Review power rule, slopes, and polynomial differentiation.', 0.93),
(9, 'Speed is how fast something moves, while velocity includes both speed and direction.',
'1. Define speed as distance divided by time.\n2. Define velocity as displacement divided by time.\n3. Notice that displacement includes direction.\n4. Therefore velocity needs both magnitude and direction.',
'Review displacement, acceleration, and motion graphs.', 0.92);
