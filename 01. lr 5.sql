-- Задание 1.
-- Сначала посмотрим, что будем обновлять
WITH update_data AS (
    SELECT 
        p.professor_id,
		p.salary,
		(AVG(f.zet) / 6),
        ROUND(CAST(((AVG(f.zet) / 6) * p.salary) as numeric),2)::money AS new_salary
    FROM professors p
    JOIN field_professors fp ON p.professor_id = fp.professor_id
    JOIN fields f ON fp.field_id = f.field_id
    GROUP BY p.professor_id, p.salary
)
SELECT * FROM update_data;

-- Затем обновляем
UPDATE professors 
SET salary = update_data.new_salary
FROM (
    SELECT 
        p.professor_id,
        ROUND(((AVG(f.zet) / 6) * p.salary)::numeric,2)::money AS new_salary
    FROM professors p
    JOIN field_professors fp ON p.professor_id = fp.professor_id
    JOIN fields f ON fp.field_id = f.field_id
    GROUP BY p.professor_id, p.salary
) AS update_data
WHERE professors.professor_id = update_data.professor_id;

SELECT professor_id, salary FROM professors;

-- Задание 2.
-- Только просмотр без обновления
SELECT 
    structural_unit_id,
    full_title,
	room_number,
    (ARRAY['29', '25', '14', '33', '87'])[FLOOR(RANDOM() * 5 + 1)] || 
    LPAD(LENGTH(REGEXP_REPLACE(full_title, '[^А-Яа-яA-Za-z]', '', 'g'))::TEXT, 2, '0') AS proposed_room_number
FROM structural_units;

-- Удаляем старые функции если есть
DROP FUNCTION IF EXISTS get_random_code();
DROP FUNCTION IF EXISTS count_letters(text);

-- Шаг 1: Создаем функцию для подсчета букв
CREATE OR REPLACE FUNCTION count_letters(text) RETURNS INTEGER AS '
    SELECT LENGTH(REGEXP_REPLACE($1, ''[^А-Яа-яA-Za-z]'', '''', ''g''));
' LANGUAGE SQL;

-- Шаг 2: Создаем функцию для случайного кода из перечня
CREATE OR REPLACE FUNCTION get_random_code() RETURNS CHAR(2) AS '
    SELECT (ARRAY[''29'', ''25'', ''14'', ''33'', ''87''])[FLOOR(RANDOM() * 5 + 1)];
' LANGUAGE SQL;

-- Смотрим что генерируется
SELECT 
    full_title,
    get_random_code() as random_code,
    count_letters(full_title) as letter_count,
    LPAD(count_letters(full_title)::TEXT, 2, '0') as padded_count,
    get_random_code() || LPAD(count_letters(full_title)::TEXT, 2, '0') as generated_room,
    LENGTH(get_random_code() || LPAD(count_letters(full_title)::TEXT, 2, '0')) as total_length
FROM structural_units;

-- Удаляем старое ограничение
ALTER TABLE structural_units DROP CONSTRAINT room_number_complex_check;

-- Шаг 3: Вычисляем данные и обновляем данные
UPDATE structural_units 
SET 
	-- Случайный код из допустимых значений 
	room_number = get_random_code() || 
	-- Количество букв в названии (две цифры)
	LPAD(count_letters(full_title)::TEXT, 2, '0');

-- Проверка результата
SELECT 
    structural_unit_id, full_title, 
    LPAD(count_letters(full_title)::TEXT, 2, '0') AS count_char,
    room_number
FROM structural_units
ORDER BY structural_unit_id;

-- Создаем новое ограничение под наш формат AAXX
ALTER TABLE structural_units 
ADD CONSTRAINT room_number_new_check 
CHECK (
    room_number IS NULL OR 
    (
        room_number ~ '^(29|25|14|33|87)[0-9]{2}$' AND
        SUBSTRING(room_number FROM 3 FOR 2)::integer BETWEEN 0 AND 99
    )
);