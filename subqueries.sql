-- Практична робота №16. Складання запитів із підзапитами.
-- PostgreSQL, база college, схема college.
-- 1. Скалярний некорельований підзапит: середня вартість курсів.
SELECT name AS course, tuition_fee
FROM college.courses
WHERE tuition_fee > (SELECT AVG(tuition_fee) FROM college.courses);

-- 2. Багаторядковий некорельований підзапит IN:
-- студенти з реєстраціями на курси з понад 4 кредитами.
SELECT s.*
FROM college.students AS s
WHERE s.student_id IN (
    SELECT e.student_id
    FROM college.enrollments AS e
    JOIN college.courses AS c ON e.course_id = c.course_id
    WHERE c.credits > 4
);

-- Підготовка тестових даних для ANY та ALL.
-- Повторний запуск не створює дублікати кодів.
INSERT INTO college.courses (department_id, code, name, tuition_fee, credits)
SELECT d.department_id, v.code, v.name, v.fee, v.credits
FROM college.departments AS d
CROSS JOIN (VALUES
    ('FIZ101', 'Механіка', 2000, 2),
    ('FIZ102', 'Електродинаміка', 3500, 5)
) AS v(code, name, fee, credits)
WHERE d.code = 'FIZ'
AND NOT EXISTS (SELECT 1 FROM college.courses AS c WHERE c.code = v.code);

-- 3.1. Багаторядковий некорельований підзапит ANY:
-- перевищення хоча б одного значення кредитів курсів фізики.
SELECT name, credits
FROM college.courses
WHERE credits > ANY (
    SELECT c.credits
    FROM college.courses AS c
    JOIN college.departments AS d ON c.department_id = d.department_id
    WHERE d.code = 'FIZ'
);

-- 3.2. Багаторядковий некорельований підзапит ALL:
-- перевищення всіх значень кредитів курсів фізики.
SELECT name, credits
FROM college.courses
WHERE credits > ALL (
    SELECT c.credits
    FROM college.courses AS c
    JOIN college.departments AS d ON c.department_id = d.department_id
    WHERE d.code = 'FIZ'
);

-- 4. Корельований підзапит EXISTS: підрозділи з реєстраціями.
SELECT d.department_id, d.name
FROM college.departments AS d
WHERE EXISTS (
    SELECT 1
    FROM college.courses AS c
    JOIN college.enrollments AS e ON c.course_id = e.course_id
    WHERE c.department_id = d.department_id
);

-- 5.1. Багаторядковий некорельований підзапит IN.
SELECT d.department_id, d.name
FROM college.departments AS d
WHERE d.department_id IN (
    SELECT c.department_id
    FROM college.courses AS c
    JOIN college.enrollments AS e ON c.course_id = e.course_id
)
ORDER BY d.department_id;

-- 5.2. Еквівалентний JOIN; DISTINCT усуває дублікати.
SELECT DISTINCT d.department_id, d.name
FROM college.departments AS d
JOIN college.courses AS c ON d.department_id = c.department_id
JOIN college.enrollments AS e ON c.course_id = e.course_id
ORDER BY d.department_id;

-- 6. Багаторядковий некорельований підзапит у FROM:
-- групування реєстрацій за курсами і підсумовування груп.
SELECT COUNT(*) AS courses_with_enrollments,
       SUM(enrollment_count) AS total_enrollments
FROM (
    SELECT course_id, COUNT(*) AS enrollment_count
    FROM college.enrollments
    GROUP BY course_id
) AS course_stats;
