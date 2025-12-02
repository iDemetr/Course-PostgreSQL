
-- Смотрим ДО фиксации (старые данные)
-- Смотрим ПОСЛЕ фиксации (новые данные)
SELECT * FROM public.field_comprehensions 
WHERE student_id = (SELECT student_id FROM public.students 
                   WHERE last_name = 'Шариков' AND first_name = 'Полиграф')
				   and (field = '56c6b8de-f196-4b7a-b21c-db8f9eca588a' 
				   or field = 'd4937691-f116-4a6c-8995-8c4cb9092c70');
				   
-- ================================================== Моделирование аномалий с уровнями изоляции ==================================================

ROLLBACK;

BEGIN ISOLATION LEVEL READ UNCOMMITTED;
-- Может увидеть незафиксированные данные. (аномалия "грязное чтение")

BEGIN ISOLATION LEVEL READ COMMITTED;
-- Не видит незафиксированные изменения (нет грязного чтения)
-- Но может быть "неповторяющееся чтение"

BEGIN ISOLATION LEVEL Repeatable read;
-- Не видит незафиксированные изменения (нет грязного чтения)
-- Но может быть "фантомное чтение"

BEGIN ISOLATION LEVEL Serializable;
-- Не видит незафиксированные изменения (нет грязного чтения)
-- Нет аномалий