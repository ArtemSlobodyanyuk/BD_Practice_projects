-- Практична робота №9. SQL DML
-- Виконувати у базі college, у схемі college.
-- Розраховано на одноразове виконання з вільними тестовими ключами.
-- У pgAdmin виконуйте пронумеровані блоки послідовно.

-- 0. Підготовка: поле, якого не було у практичній №7.
ALTER TABLE college.enrollments
ADD COLUMN IF NOT EXISTS status TEXT NOT NULL DEFAULT 'enrolled'
CHECK (status IN ('enrolled', 'completed'));

-- 1. Наповнення таблиць.
BEGIN;

INSERT INTO college.departments (code, name) VALUES
    ('IT', 'Інформаційні технології'),
    ('FIZ', 'Фізика');

INSERT INTO college.courses (department_id, code, name, tuition_fee, credits)
SELECT department_id, 'DB', 'Бази даних', 1200.00, 4
FROM college.departments WHERE code = 'IT'
UNION ALL
SELECT department_id, 'WEB', 'Вебтехнології', 900.00, 3
FROM college.departments WHERE code = 'IT';

INSERT INTO college.students (student_id, surname, group_code)
OVERRIDING SYSTEM VALUE
VALUES
    (101, 'Шевченко', '121'),
    (102, 'Коваленко', '122'),
    (103, 'Бондаренко', '121')
RETURNING student_id, surname, group_code;

INSERT INTO college.enrollments (student_id, course_id, status)
SELECT v.student_id, c.course_id, 'enrolled'
FROM (VALUES (101, 'DB'), (101, 'WEB'), (102, 'DB'), (103, 'WEB'))
    AS v(student_id, course_code)
JOIN college.courses AS c ON c.code = v.course_code;

COMMIT;

-- 2. SELECT до UPDATE.
SELECT e.student_id, c.code AS course_code, e.status
FROM college.enrollments AS e
JOIN college.courses AS c ON c.course_id = e.course_id
WHERE e.student_id IN (101, 102, 103)
ORDER BY e.student_id, c.code;

-- 3. UPDATE лише однієї реєстрації.
UPDATE college.enrollments
SET status = 'completed'
WHERE student_id = 101
  AND course_id = (SELECT course_id FROM college.courses WHERE code = 'DB')
RETURNING student_id, course_id, status;

-- 4. SELECT після UPDATE та перед DELETE.
SELECT e.student_id, c.code AS course_code, e.status
FROM college.enrollments AS e
JOIN college.courses AS c ON c.course_id = e.course_id
WHERE e.student_id IN (101, 102, 103)
ORDER BY e.student_id, c.code;

-- 5. DELETE лише однієї реєстрації.
-- Студент і курс залишаються у своїх таблицях.
DELETE FROM college.enrollments
WHERE student_id = 103
  AND course_id = (SELECT course_id FROM college.courses WHERE code = 'WEB')
RETURNING student_id, course_id, status;

-- 6. SELECT після DELETE.
SELECT e.student_id, c.code AS course_code, e.status
FROM college.enrollments AS e
JOIN college.courses AS c ON c.course_id = e.course_id
WHERE e.student_id IN (101, 102, 103)
ORDER BY e.student_id, c.code;

-- 7. П'ять базових SELECT.
-- 7.1. Підрозділи за кодом.
SELECT code AS department_code, name AS department_name
FROM college.departments
ORDER BY code;

-- 7.2. Студенти за прізвищем.
SELECT student_id AS student_number, surname AS last_name,
       group_code AS student_group
FROM college.students
ORDER BY surname;

-- 7.3. Курси та навчальні години (30 годин на кредит).
SELECT name AS course_name, credits, credits * 30 AS study_hours
FROM college.courses
ORDER BY credits DESC, name;

-- 7.4. Ціна одного кредиту.
SELECT name AS course_name, tuition_fee,
       ROUND(tuition_fee / credits, 2) AS fee_per_credit
FROM college.courses
ORDER BY fee_per_credit DESC, name;

-- 7.5. Завершені реєстрації з назвами курсів.
SELECT s.surname AS student_name, c.name AS course_name,
       e.status AS enrollment_status
FROM college.enrollments AS e
JOIN college.students AS s ON s.student_id = e.student_id
JOIN college.courses AS c ON c.course_id = e.course_id
WHERE e.status = 'completed'
ORDER BY s.surname, c.name;
