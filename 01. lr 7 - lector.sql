-- ================================================== INIT ==================================================
-- Если была ошибка - сначала откатываем
ROLLBACK;

-- Удаляем временную таблицу если существует
DROP TABLE IF EXISTS STUDENT_INFO;
DROP TABLE IF EXISTS vars;

-- Шаг 1: Начинаем транзакцию
BEGIN;

-- Шаг 2: Находим ID студента и дисциплин
SELECT
	STUDENT_ID INTO TEMP STUDENT_INFO
FROM
	PUBLIC.STUDENTS
WHERE
	LAST_NAME = 'Шариков'
	AND FIRST_NAME = 'Полиграф'
	AND STUDENTS_GROUP_NUMBER = 'ИВТ-42';

CREATE TEMP TABLE vars AS 
    SELECT 
        '56c6b8de-f196-4b7a-b21c-db8f9eca588a'::uuid as OS_FIELD,
        'd4937691-f116-4a6c-8995-8c4cb9092c70'::uuid as DB_FIELD;

-- Шаг 3: Изменяем оценку по Операционным системам и Базам данных
UPDATE PUBLIC.FIELD_COMPREHENSIONS
SET
	MARK = 2
WHERE
	STUDENT_ID = (
		SELECT
			STUDENT_ID
		FROM
			STUDENT_INFO
	)
	AND (FIELD = (SELECT OS_FIELD FROM vars) or FIELD = (SELECT DB_FIELD FROM vars));

-- Проверяем в окне преподавателя
SELECT
	*
FROM
	PUBLIC.FIELD_COMPREHENSIONS
WHERE
	STUDENT_ID = (
		SELECT
			STUDENT_ID
		FROM
			STUDENT_INFO
	)
	AND (FIELD = (SELECT OS_FIELD FROM vars) or FIELD = (SELECT DB_FIELD FROM vars));

-- Шаг 4: Фиксируем изменения
COMMIT;

-- ================================================== Моделирование аномалий с уровнями изоляции ==================================================

-- Если была ошибка - сначала откатываем
ROLLBACK;

BEGIN ISOLATION LEVEL READ UNCOMMITTED;
UPDATE field_comprehensions SET mark = 4 
WHERE student_id = (SELECT student_id FROM student_info)
AND (FIELD = (SELECT OS_FIELD FROM vars) or FIELD = (SELECT DB_FIELD FROM vars));
-- НЕ COMMIT

BEGIN ISOLATION LEVEL READ COMMITTED;
UPDATE field_comprehensions SET mark = 3
WHERE student_id = (SELECT student_id FROM student_info)
AND (FIELD = (SELECT OS_FIELD FROM vars) or FIELD = (SELECT DB_FIELD FROM vars));
-- НЕ COMMIT

BEGIN ISOLATION LEVEL Repeatable read;
UPDATE field_comprehensions SET mark = 2
WHERE student_id = (SELECT student_id FROM student_info)
AND (FIELD = (SELECT OS_FIELD FROM vars) or FIELD = (SELECT DB_FIELD FROM vars));
-- НЕ COMMIT

BEGIN ISOLATION LEVEL Serializable;
UPDATE field_comprehensions SET mark = 5
WHERE student_id = (SELECT student_id FROM student_info)
AND (FIELD = (SELECT OS_FIELD FROM vars) or FIELD = (SELECT DB_FIELD FROM vars));
-- НЕ COMMIT

COMMIT;