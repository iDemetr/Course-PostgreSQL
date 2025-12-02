
select student_id, avg(mark) 
from public.field_comprehensions
group by student_id
order by student_id;

do $$
DECLARE 
	stud record;
begin
	for stud in select student_id, avg(mark) as avg_mark
		from public.field_comprehensions
		group by student_id
		order by student_id
	loop
		raise notice 'ФИО: %, Средняя оценка: %', stud.student_id, stud.avg_mark;
   	end loop;
end $$;

-- --------------------------------------------------------------------------------------------------- --

CREATE OR REPLACE FUNCTION calculate_avg_grade_plpgsql(student_id_param INTEGER)
RETURNS NUMERIC AS $$
DECLARE
    total_marks INTEGER := 0;
    marks_count INTEGER := 0;
    mark_record RECORD;
    avg_grade NUMERIC(4,2);
BEGIN
    -- Проходим по всем оценкам студента
    FOR mark_record IN 
        SELECT mark FROM field_comprehensions 
        WHERE student_id = student_id_param AND mark IS NOT NULL
    LOOP
        total_marks := total_marks + mark_record.mark;
        marks_count := marks_count + 1;
    END LOOP;
    
    -- Вычисляем среднее
    IF marks_count > 0 THEN
        avg_grade := ROUND(total_marks::NUMERIC / marks_count, 2);
    ELSE
        avg_grade := NULL;
    END IF;
    
    RETURN avg_grade;
END;
$$ LANGUAGE plpgsql;

-- SQL версия
CREATE OR REPLACE FUNCTION calculate_avg_grade_sql(student_id_param INTEGER)
RETURNS NUMERIC AS $$
    SELECT ROUND(AVG(mark)::NUMERIC, 2)
    FROM field_comprehensions 
    WHERE student_id = student_id_param AND mark IS NOT NULL;
$$ LANGUAGE SQL;

-- --------------------------------------------------------------------------------------------------- --

-- Простое сравнение времени выполнения
DO $$
DECLARE
    start_time TIMESTAMP;
    end_time TIMESTAMP;
    student_count INTEGER;
    avg_grade NUMERIC;
BEGIN
    -- Получаем количество студентов для теста
    SELECT COUNT(DISTINCT student_id) INTO student_count 
    FROM field_comprehensions 
    LIMIT 100;
    
    RAISE NOTICE 'Тестируем на % студентах', student_count;
    
    -- Тест PL/pgSQL подхода
    start_time := clock_timestamp();
    SELECT calculate_avg_grade_plpgsql(student_id) INTO avg_grade
    FROM (SELECT DISTINCT student_id FROM field_comprehensions LIMIT 100) AS students;
    end_time := clock_timestamp();
    RAISE NOTICE 'PL/pgSQL время: %', (end_time - start_time);
    
    -- Тест SQL подхода
    start_time := clock_timestamp();
    SELECT calculate_avg_grade_sql(student_id) INTO avg_grade
    FROM (SELECT DISTINCT student_id FROM field_comprehensions LIMIT 100) AS students;
    end_time := clock_timestamp();
    RAISE NOTICE 'SQL время: %', (end_time - start_time);
END $$;

drop FUNCTION compare_performance();
-- Функция для сравнения производительности
CREATE OR REPLACE FUNCTION compare_performance()
RETURNS TABLE(
    curr_student_id INTEGER,
    plpgsql_time INTERVAL,
    sql_time INTERVAL,
    plpgsql_result NUMERIC,
    sql_result NUMERIC
) AS $$
DECLARE
    start_time TIMESTAMP;
    end_time TIMESTAMP;
    test_student_id INTEGER;
BEGIN
    -- Берем несколько студентов для теста
    FOR test_student_id IN 
        SELECT DISTINCT student_id FROM public.field_comprehensions LIMIT 100
    LOOP
		curr_student_id:= test_student_id;
        -- Тестируем PL/pgSQL
        start_time := clock_timestamp();
        plpgsql_result := calculate_avg_grade_plpgsql(test_student_id);
        end_time := clock_timestamp();
        plpgsql_time := end_time - start_time;
        
        -- Тестируем SQL
        start_time := clock_timestamp();
        sql_result := calculate_avg_grade_sql(test_student_id);
        end_time := clock_timestamp();
        sql_time := end_time - start_time;
        
        -- Возвращаем результаты
        RETURN QUERY SELECT curr_student_id, plpgsql_time, sql_time, plpgsql_result, sql_result;
    END LOOP;
END;
$$ LANGUAGE plpgsql;

-- Запускаем сравнение производительности
SELECT *, plpgsql_time - sql_time as delta FROM compare_performance();