-- Практична робота №15. Складання запитів із внутрішніми та зовнішніми JOIN.
-- PostgreSQL; база college, схема college.
-- Передумова: таблиці та навчальні дані з практичних №8–10 вже існують.

-- 1. Підготовка тестових даних.
-- Зовнішній ключ зберігається; NULL дозволяє курс без підрозділу.
BEGIN;
ALTER TABLE college.courses
    ALTER COLUMN department_id DROP NOT NULL;

INSERT INTO college.departments (code, name)
SELECT 'J15', 'Тестовий підрозділ'
WHERE NOT EXISTS (
    SELECT 1 FROM college.departments WHERE code = 'J15'
);

INSERT INTO college.courses
    (department_id, code, name, tuition_fee, credits)
SELECT NULL, 'J15', 'Незалежний курс', 1000, 3
WHERE NOT EXISTS (
    SELECT 1 FROM college.courses WHERE code = 'J15'
);
COMMIT;

-- 2. INNER JOIN: лише відповідні пари.
SELECT d.name AS department, c.name AS course
FROM college.courses AS c
INNER JOIN college.departments AS d USING (department_id)
ORDER BY d.name;

-- 3. LEFT JOIN: усі підрозділи, включно з підрозділами без курсів.
SELECT d.name AS department, c.name AS course
FROM college.departments AS d
LEFT JOIN college.courses AS c USING (department_id)
ORDER BY d.name;

-- 4. RIGHT JOIN: усі курси, включно з незалежним курсом.
SELECT d.name AS department, c.name AS course
FROM college.departments AS d
RIGHT JOIN college.courses AS c USING (department_id)
ORDER BY d.name;

-- 5. FULL JOIN: рядки обох таблиць, включно з рядками без відповідності.
SELECT d.name AS department, c.name AS course
FROM college.departments AS d
FULL JOIN college.courses AS c USING (department_id)
ORDER BY d.name;

-- 6. Звіт "Студент – курс – оцінка".
SELECT s.surname AS student, c.name AS course, e.grade AS grade
FROM college.enrollments AS e
INNER JOIN college.students AS s USING (student_id)
INNER JOIN college.courses AS c USING (course_id)
ORDER BY s.surname, c.name;

-- 7. USING: спільний department_id виводиться один раз.
SELECT *
FROM college.departments AS d
INNER JOIN college.courses AS c USING (department_id)
ORDER BY department_id;

-- 8. ON: department_id виводиться двічі при SELECT *.
SELECT *
FROM college.departments AS d
INNER JOIN college.courses AS c
    ON d.department_id = c.department_id
ORDER BY d.department_id;
