
-- Добавление столбца 
ALTER TABLE structural_units 
ADD COLUMN room_number VARCHAR(4);

-- Установка ограничений
ALTER TABLE structural_units 
ADD CONSTRAINT room_number_complex_check 
CHECK (
    room_number IS NULL OR (
        room_number ~ '^[134][1-3][0-3][0-9]$' AND
        (SUBSTRING(room_number FROM 3 FOR 2))::integer BETWEEN 0 AND 39
    )
);

-- Затем валидируем ограничение
ALTER TABLE structural_units VALIDATE CONSTRAINT room_number_complex_check;

-- Вставляем валидные данные
UPDATE structural_units 
SET room_number = '1315' 
WHERE structural_unit_id = 1;

UPDATE structural_units 
SET room_number = '3210' 
WHERE structural_unit_id = 2;

SELECT full_title, room_number from structural_units WHERE room_number IS NOT NULL;

-- Попытка вставить невалидные данные
UPDATE structural_units 
SET room_number = '2350'  -- Начинается с 2 и XX=50 > 39
WHERE structural_unit_id = 3;

-- Тестируем валидные значения
INSERT INTO structural_units 
(structural_unit_id, full_title, head_of_the_unit, room_number) 
VALUES 
(100, 'Тестовое подразделение', 'Иванов И.И.', '1325');

-- Тестируем невалидные значения
INSERT INTO structural_units 
(structural_unit_id, full_title, head_of_the_unit, room_number) 
VALUES 
(101, 'Тестовое подразделение 2', 'Петров П.П.', '5350');

SELECT full_title, room_number from structural_units WHERE room_number IS NOT NULL;