
-- 9. Знаки зодиака
CREATE OR REPLACE FUNCTION get_zodiac_sign(birth_date DATE) RETURNS TEXT AS $$
BEGIN
    RETURN CASE 
        WHEN EXTRACT(MONTH FROM birth_date) = 3 AND EXTRACT(DAY FROM birth_date) >= 21 OR
             EXTRACT(MONTH FROM birth_date) = 4 AND EXTRACT(DAY FROM birth_date) <= 19 THEN 'Овен'
        WHEN EXTRACT(MONTH FROM birth_date) = 4 AND EXTRACT(DAY FROM birth_date) >= 20 OR
             EXTRACT(MONTH FROM birth_date) = 5 AND EXTRACT(DAY FROM birth_date) <= 20 THEN 'Телец'
        -- ... остальные знаки
        ELSE 'Рыбы' END;
END; $$ LANGUAGE plpgsql;

SELECT last_name, first_name, birthday, get_zodiac_sign(birthday) as zodiac
FROM students;

-- 19. Шахматный турнир (упрощенный)
CREATE TEMP TABLE tournament_results AS
WITH players AS (
    SELECT student_id, last_name FROM students ORDER BY RANDOM() LIMIT 10
)
SELECT 
    p1.student_id as player1_id, 
    p1.last_name as player1_name,
    p2.student_id as player2_id, 
    p2.last_name as player2_name,
    CASE WHEN RANDOM() < 0.33 THEN 'win1' 
         WHEN RANDOM() < 0.66 THEN 'win2' 
         ELSE 'draw' END as result
FROM players p1 CROSS JOIN players p2 
WHERE p1.student_id < p2.student_id;

SELECT * FROM tournament_results;

-- 29. Продление студенческих билетов
CREATE OR REPLACE PROCEDURE extend_student_ids(group_number TEXT) AS $$
BEGIN
    UPDATE student_ids 
    SET expiration_date = expiration_date + INTERVAL '1 year'
    WHERE student_id IN (
        SELECT student_id FROM students 
        WHERE students_group_number = group_number
    );
END; $$ LANGUAGE plpgsql;

-- 39. Количество преподавателей в подразделении
CREATE OR REPLACE FUNCTION count_professors_in_unit(unit_id INTEGER) 
RETURNS INTEGER AS $$
DECLARE 
    prof_count INTEGER;
BEGIN
    SELECT COUNT(*) INTO prof_count
    FROM employments 
    WHERE structural_unit_id = unit_id;
    RETURN prof_count;
END; $$ LANGUAGE plpgsql;

-- 49. Преподаватели подразделения
CREATE OR REPLACE FUNCTION get_professors_by_unit(unit_id INTEGER) 
RETURNS TABLE(prof_id INTEGER, last_name TEXT, first_name TEXT) AS $$
BEGIN
    RETURN QUERY
    SELECT p.professor_id, p.last_name, p.first_name
    FROM professors p
    JOIN employments e ON p.professor_id = e.professor_id
    WHERE e.structural_unit_id = unit_id;
END; $$ LANGUAGE plpgsql;

-- 59. Триггер ограничения двоек
CREATE OR REPLACE FUNCTION check_failures_limit() 
RETURNS TRIGGER AS $$
BEGIN
    IF NEW.mark = 2 THEN
        IF (SELECT COUNT(*) FROM field_comprehensions 
            WHERE student_id = NEW.student_id AND mark = 2) >= 4 THEN
            RAISE EXCEPTION 'Студент не может иметь больше 4 двоек';
        END IF;
    END IF;
    RETURN NEW;
END; $$ LANGUAGE plpgsql;

CREATE TRIGGER limit_failures 
BEFORE INSERT OR UPDATE ON field_comprehensions
FOR EACH ROW EXECUTE FUNCTION check_failures_limit();

-- 69. Триггер логирования изменений оценок
CREATE TABLE grade_changes (
    change_id SERIAL PRIMARY KEY,
    student_id INTEGER,
    old_mark INTEGER,
    new_mark INTEGER,
    change_date TIMESTAMP DEFAULT CURRENT_TIMESTAMP
);

CREATE OR REPLACE FUNCTION log_grade_changes() 
RETURNS TRIGGER AS $$
BEGIN
    IF OLD.mark IS DISTINCT FROM NEW.mark THEN
        INSERT INTO grade_changes(student_id, old_mark, new_mark)
        VALUES (NEW.student_id, OLD.mark, NEW.mark);
    END IF;
    RETURN NEW;
END; $$ LANGUAGE plpgsql;

CREATE TRIGGER track_grade_changes 
AFTER UPDATE ON field_comprehensions
FOR EACH ROW EXECUTE FUNCTION log_grade_changes();