-- 9. Почта студентов группы ИТД-21, отсортированные по фамилии
SELECT s.email, s.students_group_number
FROM Students s
WHERE s.students_group_number = 'ИТД-21'
ORDER BY s.last_name;

-- 19. Номера студенческих студентов с двойками
SELECT DISTINCT s.student_id
FROM Students s
JOIN field_comprehensions g ON s.student_id = g.student_id
WHERE g.mark = 2;

-- 29. Студенты с >5 оценок >4, отсортированные по количеству оценок
SELECT s.student_id, COUNT(*) as good_grades_count
FROM Students s
JOIN field_comprehensions g ON s.student_id = g.student_id
WHERE g.mark > 4
GROUP BY s.student_id
HAVING COUNT(*) > 5
ORDER BY good_grades_count DESC;

-- 39. Количество каждой оценки по студенческим билетам 820000-840000
SELECT s.student_id, g.mark, COUNT(*) as grade_count
FROM Students s
JOIN field_comprehensions g ON s.student_id = g.student_id
WHERE (s.student_id BETWEEN 820000 AND 840000) and g.mark is not NULL
GROUP BY s.student_id, g.mark
ORDER BY s.student_id, g.mark;

-- 49. Студенты ИБ с отчеством на «нович» или «ловна»
SELECT s.*
FROM ( 
	SELECT students_group_number 
	FROM Students_groups
	WHERE students_group_number LIKE 'ИБ-%'
) AS ib_groups
JOIN Students s ON s.students_group_number = ib_groups.students_group_number
WHERE s.patronymic LIKE '%нович' OR s.patronymic LIKE '%ловна';

-- 59. Количество групп 4-го курса
SELECT COUNT(*) 
FROM Students_groups
WHERE students_group_number LIKE '%-4%';

-- 69. Оценки по техническим дисциплинам (≥10 студентов)
SELECT mark, COUNT(DISTINCT student_id) as students_count
FROM (
	SELECT * 
	FROM fields
	WHERE structural_unit_id <= 9 -- Предположим, что структура
	-- организована так, что все технические специальности 
	-- идут до 9 ID подразделения
) as f
JOIN field_comprehensions g ON g.field = f.field_id
GROUP BY mark
HAVING COUNT(DISTINCT student_id) >= 10;

-- 79. Самый младший студент без отчества с фамилией из 6 символов
SELECT *, 
       EXTRACT(YEAR FROM AGE(CURRENT_DATE, birthday)) as age
FROM Students
WHERE (
	patronymic IS NULL
	OR LOWER(TRIM(patronymic)) = 'null'  -- на случай разного регистра/пробелов
  	OR patronymic = ''
) 
AND LENGTH(last_name) = 6
ORDER BY birthday DESC
LIMIT 1;

-- My 1. Топ-5 студентов с лучшей успеваемостью
SELECT 
    s.first_name,
    s.last_name,
    sg.students_group_number,
    ROUND(AVG(g.mark), 2) as avg_grade,
    COUNT(g.mark) as grades_count
FROM Students s
JOIN Students_groups sg ON s.students_group_number = sg.students_group_number
JOIN field_comprehensions g ON s.student_id = g.student_id
GROUP BY s.student_id, s.first_name, s.last_name, sg.students_group_number
HAVING COUNT(g.mark) >= 5
ORDER BY avg_grade DESC
LIMIT 5;

-- My 2. Группы с количеством студентов и средней успеваемостью
SELECT 
    s.students_group_number,
    f.field_name,
    COUNT(s.student_id) as students_count,
    COALESCE(ROUND(AVG(g.mark), 2), 0) as group_avg_grade
FROM Students s 
LEFT JOIN field_comprehensions g ON s.student_id = g.student_id
LEFT JOIN Fields f ON g.field = f.field_id
GROUP BY s.students_group_number, f.field_name
HAVING COUNT(s.student_id) > 0
ORDER BY f.field_name DESC, group_avg_grade DESC;

-- My 3. Преподаватели с количеством проводимых дисциплин
SELECT 
    p.first_name,
    p.last_name,
    p.degree,
	p.salary,
    COUNT(DISTINCT f.field_id) as disciplines_count,
    COUNT(DISTINCT g.student_id) as students_taught
FROM Professors p
JOIN fields f ON p.professor_id = f.professor_id
LEFT JOIN field_comprehensions g ON f.field_id = g.field
GROUP BY p.professor_id, p.first_name, p.last_name, p.degree
ORDER BY disciplines_count DESC;

-- My 4. Статистика оценок по направлениям подготовки
SELECT 
    f.field_name,
    COUNT(g.mark) as total_grades,
    COUNT(DISTINCT g.student_id) as students_with_grades,
    ROUND(AVG(g.mark), 2) as avg_grade,
    COUNT(CASE WHEN g.mark = 5 THEN 1 END) as excellent_count,
    COUNT(CASE WHEN g.mark = 2 THEN 1 END) as fail_count
FROM Fields f
JOIN field_comprehensions g ON f.field_id = g.field
GROUP BY f.field_id, f.field_name
ORDER BY avg_grade DESC;

-- My 5. Студенты, находящиеся в группе риска (средний балл < 3.5)
SELECT 
    s.first_name,
    s.last_name,
    s.students_group_number,
    ROUND(AVG(g.mark), 2) as avg_grade,
    COUNT(CASE WHEN g.mark = 2 THEN 1 END) as fail_count,
    COUNT(g.mark) as total_grades
FROM Students s
JOIN field_comprehensions g ON s.student_id = g.student_id
GROUP BY s.student_id, s.first_name, s.last_name, s.students_group_number
HAVING AVG(g.mark) < 3.5 AND COUNT(g.mark) >= 3
ORDER BY avg_grade ASC;

-- My 6. Распределение студентов по направлениям
SELECT 
    f.field_name,
    COUNT(s.student_id) as students_count,
    COUNT(DISTINCT s.students_group_number) as groups_count,
    ROUND(COUNT(s.student_id) * 1.0 / COUNT(DISTINCT s.students_group_number), 1) as avg_students_per_group
FROM field_comprehensions g
JOIN Fields f ON g.field = f.field_id
LEFT JOIN Students s ON g.student_id = s.student_id
GROUP BY f.field_name
ORDER BY students_count DESC;

-- My 7. Академическая активность по семестрам
SELECT 
    f.semester,
    COUNT(g.mark) as grades_count,
    COUNT(DISTINCT g.student_id) as active_students,
    COUNT(DISTINCT g.field) as active_disciplines,
    ROUND(AVG(g.mark), 2) as semester_avg_grade
FROM field_comprehensions g
JOIN Fields f ON g.field = f.field_id
WHERE f.semester IS NOT NULL
GROUP BY f.semester
ORDER BY semester_avg_grade DESC;

