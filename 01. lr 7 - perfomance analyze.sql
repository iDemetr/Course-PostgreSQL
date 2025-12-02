-- ================================================== INIT ==================================================
CREATE TABLE ATTENDANCE (
	ATTENDANCE_ID SERIAL PRIMARY KEY,
	GENERATED_CODE VARCHAR(64),
	PERSON_ID INTEGER,
	ENTER_TIME TIMESTAMP,
	EXIT_TIME TIMESTAMP,
	FOREIGN KEY (PERSON_ID) REFERENCES STUDENT_IDS (STUDENT_ID)
);

DO $$
DECLARE 
	enter_time timestamp(0);
	exit_time timestamp(0);
	person_id integer; 
	enter_id VARCHAR(64);
BEGIN
	FOR i IN 1..1000000 LOOP
-- Генерируем случайную дату в указанном диапазоне
	enter_time := to_timestamp(random() * 
		(
			extract(epoch from '2023-12-31'::date) - 
			extract(epoch from '2023-01-01'::date)
		)
		+ extract(epoch from '2023-01-01'::date)
	);

-- Генерируем случайный интервал времени, который пробыл в вузе студент (не более 10 часов)

	exit_time := enter_time + (floor(random() * 36000 + 1)*'1 SECOND'::interval);
	
	person_id := (
		SELECT student_id FROM students
		ORDER BY random()
		LIMIT 1
	);

	enter_id := md5(random()::text);

    INSERT INTO attendance(generated_code, person_id, enter_time,exit_time) 
	VALUES(enter_id, person_id, enter_time, exit_time);

	END LOOP;	
END
$$;

-- ================================================== INDEX ==================================================
-- 1. БЕЗ ИНДЕКСА
DO $$ 
BEGIN
    RAISE NOTICE '=== БЕЗ ИНДЕКСА ===';
END $$;

-- Добавление
DO $$
DECLARE
    start_time TIMESTAMP;
    end_time TIMESTAMP;
    existing_student_id INTEGER;
BEGIN
    -- Берем любой существующий student_id из student_ids
    SELECT student_id INTO existing_student_id FROM student_ids LIMIT 1;
    
    start_time := clock_timestamp();
    INSERT INTO attendance (generated_code, person_id, enter_time, exit_time) 
    VALUES ('CODE_' || MD5(RANDOM()::TEXT), existing_student_id, NOW(), NOW() + INTERVAL '2 hours');
    end_time := clock_timestamp();
    RAISE NOTICE 'Вставка: %', (end_time - start_time);
END $$;

-- Чтение с сортировкой
DO $$
DECLARE
    start_time TIMESTAMP;
    end_time TIMESTAMP;
BEGIN
    start_time := clock_timestamp();
    PERFORM * FROM attendance ORDER BY generated_code;
    end_time := clock_timestamp();
    RAISE NOTICE 'Сортировка: %', (end_time - start_time);
END $$;

-- 2. СОЗДАЕМ ИНДЕКС
CREATE INDEX IF NOT EXISTS IDX_ATTENDANCE_GENERATED_CODE ON ATTENDANCE (GENERATED_CODE);

DO $$ 
BEGIN
    RAISE NOTICE '=== С ИНДЕКСОМ ===';
END $$;

-- Добавление с индексом
DO $$
DECLARE
    start_time TIMESTAMP;
    end_time TIMESTAMP;
    existing_student_id INTEGER;
BEGIN
    -- Берем другой существующий student_id
    SELECT student_id INTO existing_student_id FROM student_ids OFFSET 1 LIMIT 1;
    
    start_time := clock_timestamp();
    INSERT INTO attendance (generated_code, person_id, enter_time, exit_time) 
    VALUES ('CODE_' || MD5(RANDOM()::TEXT), existing_student_id, NOW(), NOW() + INTERVAL '1 hour');
    end_time := clock_timestamp();
    RAISE NOTICE 'Вставка: %', (end_time - start_time);
END $$;

-- Чтение с сортировкой с индексом
DO $$
DECLARE
    start_time TIMESTAMP;
    end_time TIMESTAMP;
BEGIN
    start_time := clock_timestamp();
    PERFORM * FROM attendance ORDER BY generated_code;
    end_time := clock_timestamp();
    RAISE NOTICE 'Сортировка: %', (end_time - start_time);
END $$;

-- ================================================== INIT ==================================================
-- 1. ТЕСТИРУЕМ БЕЗ ИНДЕКСА
DO $$ 
BEGIN
    RAISE NOTICE '=== БЕЗ ИНДЕКСА НА person_id ===';
END $$;

-- Запрос 1: Все строки таблицы
DO $$
DECLARE
    start_time TIMESTAMP;
    end_time TIMESTAMP;
BEGIN
    start_time := clock_timestamp();
    PERFORM * FROM attendance;
    end_time := clock_timestamp();
    RAISE NOTICE 'Все строки: %', (end_time - start_time);
END $$;

-- Запрос 2: Записи конкретного студента
DO $$
DECLARE
    start_time TIMESTAMP;
    end_time TIMESTAMP;
    test_student_id INTEGER;
BEGIN
    -- Берем случайного студента из таблицы
    SELECT person_id INTO test_student_id FROM attendance LIMIT 1;
    
    start_time := clock_timestamp();
    PERFORM * FROM attendance WHERE person_id = test_student_id;
    end_time := clock_timestamp();
    RAISE NOTICE 'По студенту %: %', test_student_id, (end_time - start_time);
END $$;

-- 2. СОЗДАЕМ ИНДЕКС
CREATE INDEX IF NOT EXISTS IDX_ATTENDANCE_PERSON_ID ON ATTENDANCE (PERSON_ID);

DO $$ 
BEGIN
    RAISE NOTICE '=== С ИНДЕКСОМ НА person_id ===';
END $$;

-- Запрос 1: Все строки таблицы (с индексом)
DO $$
DECLARE
    start_time TIMESTAMP;
    end_time TIMESTAMP;
BEGIN
    start_time := clock_timestamp();
    PERFORM * FROM attendance;
    end_time := clock_timestamp();
    RAISE NOTICE 'Все строки: %', (end_time - start_time);
END $$;

-- Запрос 2: Записи конкретного студента (с индексом)
DO $$
DECLARE
    start_time TIMESTAMP;
    end_time TIMESTAMP;
    test_student_id INTEGER;
BEGIN
    SELECT person_id INTO test_student_id FROM attendance LIMIT 1;
    
    start_time := clock_timestamp();
    PERFORM * FROM attendance WHERE person_id = test_student_id;
    end_time := clock_timestamp();
    RAISE NOTICE 'По студенту %: %', test_student_id, (end_time - start_time);
END $$;

-- Смотрим разницу в планах выполнения
EXPLAIN
ANALYZE
SELECT
	*
FROM
	ATTENDANCE
WHERE
	PERSON_ID = 123;

-- Без индекса
EXPLAIN
ANALYZE
SELECT
	*
FROM
	ATTENDANCE
WHERE
	PERSON_ID = 123;

-- С индексом
-- Посмотрим какие индексы есть
SELECT
	INDEXNAME,
	INDEXDEF
FROM
	PG_INDEXES
WHERE
	TABLENAME = 'attendance';

-- ================================================== INIT ==================================================

-- Запрос для поиска строк, где generated_code заканчивается на 'a'
SELECT
	*
FROM
	ATTENDANCE
WHERE
	GENERATED_CODE LIKE 'a%'
ORDER BY
	GENERATED_CODE;

-- Смотрим план запроса
EXPLAIN
ANALYZE
SELECT
	*
FROM
	ATTENDANCE
WHERE
	GENERATED_CODE LIKE 'a%'
ORDER BY
	GENERATED_CODE;