-- 9. 
SELECT 
    p.last_name AS Фамилия,
    p.first_name AS Имя, 
    p.patronymic AS Отчество,
    f.field_name AS Дисциплина
FROM professors p
JOIN fields f ON p.professor_id = f.professor_id
ORDER BY p.last_name, p.first_name;

-- 19.
SELECT 
    s.last_name AS Фамилия,
    s.first_name AS Имя,
    s.patronymic AS Отчество,
    g.mark AS Оценка
FROM students s
JOIN field_comprehensions g ON s.student_id = g.student_id
JOIN fields f ON g.field = f.field_id
WHERE f.field_name LIKE 'Философия' 
  AND g.mark < 4
  AND g.mark IS NOT NULL
ORDER BY s.last_name, s.first_name;

--29.
SELECT 
    s.last_name AS Фамилия,
    s.first_name AS Имя,
    si.student_id AS "Ст. билет",
    g.mark AS Оценка,
    COUNT(*) AS "Количество оценок"
FROM students s
JOIN student_ids si ON s.student_id = si.student_id
JOIN field_comprehensions g ON s.student_id = g.student_id
WHERE si.student_id BETWEEN 820000 AND 850000
  AND g.mark IS NOT NULL
GROUP BY s.last_name, s.first_name, si.student_id, g.mark
ORDER BY si.student_id;

-- 39.
SELECT 
    u.full_title AS "Подразделение",
    sg.students_group_number AS Группа,
    COUNT(s.student_id) AS "Количество студентов"
FROM structural_units u
FULL JOIN students_groups sg ON u.structural_unit_id = sg.structural_unit_id
LEFT JOIN students s ON sg.students_group_number = s.students_group_number
WHERE sg.students_group_number ~ '[ВБ].*1$'
GROUP BY u.full_title, sg.students_group_number
ORDER BY sg.students_group_number;

-- 49.
SELECT 
    u.head_of_the_unit AS Руководитель,
    u.phone_number AS Телефон,
    s.last_name AS "Фамилия студента",
    s.first_name AS "Имя студента",
    s.email AS Email
FROM structural_units u
FULL JOIN students s ON true
ORDER BY u.head_of_the_unit, s.last_name;

-- 59.
SELECT 
    last_name AS Фамилия,
    first_name AS Имя,
    patronymic AS Отчество,
    salary AS Оклад,
    current_position AS Должность
FROM professors
EXCEPT
SELECT 
    last_name,
    first_name, 
    patronymic,
    salary,
    current_position
FROM professors p
JOIN employments e ON p.professor_id = e.professor_id
JOIN structural_units u ON e.structural_unit_id = u.structural_unit_id
WHERE u.abbreviated_title = 'МПСУ'
ORDER BY Оклад DESC;

-- 69.
-- Девушки (окончания фамилии/отчества)
SELECT 
    last_name AS Фамилия,
    first_name AS Имя,
    patronymic AS Отчество,
    'Девушка' AS Пол
FROM students
WHERE last_name LIKE '%ая' 
   OR last_name LIKE '%ва'
   OR patronymic LIKE '%вна'
   OR patronymic LIKE '%чна'

UNION ALL

-- Юноши (все остальные)
SELECT 
    last_name AS Фамилия,
    first_name AS Имя,
    patronymic AS Отчество,
    'Юноша' AS Пол
FROM students
WHERE (last_name NOT LIKE '%ая' AND last_name NOT LIKE '%ва')
   AND (patronymic NOT LIKE '%вна' AND patronymic NOT LIKE '%чна')
ORDER BY Пол, Фамилия;

-- 79.
SELECT 
    'Средний оклад: ' AS Информация,
    '' AS Фамилия,
    '' AS Имя,
    ROUND(AVG(salary::numeric), 2) AS Оклад
FROM professors

UNION ALL

SELECT 
    '' AS Информация,
    last_name AS Фамилия,
    first_name AS Имя,
    salary::numeric AS Оклад
FROM professors
WHERE salary::numeric < (SELECT AVG(salary::numeric) FROM professors)
ORDER BY Оклад DESC;

-- 89.
WITH group_avg AS (
    SELECT AVG(g.mark) as avg_mark
    FROM students s
    JOIN students_groups sg ON s.students_group_number = sg.students_group_number
    JOIN field_comprehensions g ON s.student_id = g.student_id
    WHERE sg.students_group_number = 'ИТД-21'
      AND g.mark IS NOT NULL
)
SELECT 
    s.last_name AS Фамилия,
    s.first_name AS Имя,
    ROUND(AVG(g.mark), 2) AS "Средний балл"
FROM students s
JOIN field_comprehensions g ON s.student_id = g.student_id
WHERE g.mark IS NOT NULL
GROUP BY s.student_id, s.last_name, s.first_name
HAVING AVG(g.mark) > (SELECT avg_mark FROM group_avg)
ORDER BY "Средний балл" DESC;

-- My 1. INNER JOIN: Студенты с их оценками по направлениям
SELECT 
    s.last_name AS Фамилия,
    s.first_name AS Имя,
    s.students_group_number AS Группа,
    f.field_name AS Направление,
    g.mark AS Оценка
FROM students s
INNER JOIN field_comprehensions g ON s.student_id = g.student_id
INNER JOIN fields f ON g.field = f.field_id
WHERE g.mark IS NOT NULL
ORDER BY s.last_name, s.first_name, f.field_name;

-- My 2. RIGHT JOIN: Все структурные подразделения и их группы
SELECT 
    u.full_title AS Подразделение,
    u.abbreviated_title AS Аббревиатура,
    sg.students_group_number AS Группа,
    sg.enrolment_status AS "Форма обучения"
FROM students_groups sg
RIGHT JOIN structural_units u ON sg.structural_unit_id = u.structural_unit_id
ORDER BY 
    u.full_title,
    sg.students_group_number NULLS FIRST;
	
-- My 3. UNION: Общий список всех людей в университете (студенты + преподаватели)
SELECT 
    last_name AS Фамилия,
    first_name AS Имя,
    patronymic AS Отчество,
    'Студент' AS Статус,
    students_group_number AS "Группа\Отдел"
FROM students

UNION ALL

SELECT 
    last_name AS Фамилия,
    first_name AS Имя,
    patronymic AS Отчество,
    'Преподаватель' AS Статус,
    current_position AS "Группа\Отдел"
FROM professors

ORDER BY Статус, Фамилия, Имя;
