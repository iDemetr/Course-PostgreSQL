BEGIN TRANSACTION;

-- 1. Создание промежуточной таблицы, для реализации N:N связей дисциплин и преподвателей
CREATE TABLE field_professors (
    field_id uuid NOT NULL REFERENCES fields(field_id) ON DELETE CASCADE,
    professor_id integer NOT NULL REFERENCES professors(professor_id) ON DELETE CASCADE,
    is_main_lecturer boolean DEFAULT false,  -- основной преподаватель?
    PRIMARY KEY (field_id, professor_id)
);

-- 2. Мигрируем данные
INSERT INTO field_professors (field_id, professor_id, is_main_lecturer)
SELECT field_id, professor_id, true 
FROM fields 
WHERE professor_id IS NOT NULL;

-- 3. Проверяем (если что-то не так - откатываем)
DO $$
BEGIN
    IF (SELECT COUNT(*) FROM fields WHERE professor_id IS NOT NULL) 
       <> (SELECT COUNT(*) FROM field_professors) THEN
        RAISE EXCEPTION 'Миграция не удалась: разное количество записей';
    END IF;
END $$;

-- 4. Удаляем старый столбец
-- Сначала убираем ограничение внешнего ключа
ALTER TABLE fields DROP CONSTRAINT IF EXISTS fields_professor_id_fkey;
-- Затем удаляем столбец
ALTER TABLE fields DROP COLUMN professor_id;

COMMIT;