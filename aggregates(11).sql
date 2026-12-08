-- Практична робота №11. Агрегація, групування та операції над множинами.
-- Слободянюк Артем, ІПЗ-41. PostgreSQL, база college.
-- Виконуйте запити окремо. Підготовчий блок додає поле та тестову оцінку.
-- Інші запити лише читають дані.

-- 1.1. Кількість курсів у кожному підрозділі, включно з порожніми.
SELECT d.code, d.name AS department, COUNT(c.course_id) AS course_count
FROM college.departments AS d
LEFT JOIN college.courses AS c ON c.department_id = d.department_id
GROUP BY d.department_id, d.code, d.name
ORDER BY d.code;

-- 1.2. Середня кількість кредитів усіх курсів.
SELECT ROUND(AVG(credits), 2) AS average_credits
FROM college.courses;

-- 1.3. Підготовка поля оцінок (у вихідній таблиці його не було).
ALTER TABLE college.enrollments
ADD COLUMN IF NOT EXISTS grade INTEGER CHECK (grade BETWEEN 0 AND 100);

-- Тестова оцінка за завершений курс, якщо її ще не встановлено.
UPDATE college.enrollments
SET grade = 95
WHERE student_id = 101 AND course_id = 1
  AND status = 'completed' AND grade IS NULL;

-- Найменша та найбільша оцінки (NULL ігноруються).
SELECT MIN(grade) AS min_grade, MAX(grade) AS max_grade
FROM college.enrollments;

-- 1.4. Кількість реєстрацій на курс; залишаємо групи від двох записів.
SELECT course_id, COUNT(*) AS enrollments
FROM college.enrollments
GROUP BY course_id
HAVING COUNT(*) >= 2
ORDER BY enrollments DESC, course_id;

-- 2. WHERE: відбір окремих реєстрацій до групування.
SELECT course_id, COUNT(*) AS enrollments
FROM college.enrollments
WHERE status = 'enrolled'
GROUP BY course_id
ORDER BY course_id;

-- HAVING: відбір груп після обчислення COUNT.
SELECT course_id, COUNT(*) AS enrollments
FROM college.enrollments
GROUP BY course_id
HAVING COUNT(*) >= 2
ORDER BY course_id;

-- Еквівалент HAVING через зовнішній WHERE: агрегування в підзапиті.
SELECT course_id, enrollments
FROM (
    SELECT course_id, COUNT(*) AS enrollments
    FROM college.enrollments
    GROUP BY course_id
) AS grouped
WHERE enrollments >= 2
ORDER BY course_id;

-- 3. Операції над множинами.
-- A: коди курсів із 4 або більше кредитами.
-- B: коди курсів, які мають хоча б одну реєстрацію.
-- UNION
WITH a AS (
    SELECT code FROM college.courses WHERE credits >= 4
), b AS (
    SELECT DISTINCT c.code
    FROM college.courses AS c
    JOIN college.enrollments AS e ON e.course_id = c.course_id
)
SELECT code FROM a
UNION
SELECT code FROM b;

-- UNION ALL
WITH a AS (
    SELECT code FROM college.courses WHERE credits >= 4
), b AS (
    SELECT DISTINCT c.code
    FROM college.courses AS c
    JOIN college.enrollments AS e ON e.course_id = c.course_id
)
SELECT code FROM a
UNION ALL
SELECT code FROM b;

-- INTERSECT
WITH a AS (
    SELECT code FROM college.courses WHERE credits >= 4
), b AS (
    SELECT DISTINCT c.code
    FROM college.courses AS c
    JOIN college.enrollments AS e ON e.course_id = c.course_id
)
SELECT code FROM a
INTERSECT
SELECT code FROM b;

-- EXCEPT
WITH a AS (
    SELECT code FROM college.courses WHERE credits >= 4
), b AS (
    SELECT DISTINCT c.code
    FROM college.courses AS c
    JOIN college.enrollments AS e ON e.course_id = c.course_id
)
SELECT code FROM a
EXCEPT
SELECT code FROM b;

-- Зведена таблиця: елементи та потужність кожного результату.
WITH a AS (
    SELECT code FROM college.courses WHERE credits >= 4
), b AS (
    SELECT DISTINCT c.code
    FROM college.courses AS c
    JOIN college.enrollments AS e ON e.course_id = c.course_id
), u AS (
    SELECT code FROM a UNION SELECT code FROM b
), ua AS (
    SELECT code FROM a UNION ALL SELECT code FROM b
), i AS (
    SELECT code FROM a INTERSECT SELECT code FROM b
), x AS (
    SELECT code FROM a EXCEPT SELECT code FROM b
)
SELECT 'A' AS operation, ARRAY_AGG(code ORDER BY code) AS codes, COUNT(*) AS cardinality FROM a
UNION ALL
SELECT 'B', ARRAY_AGG(code ORDER BY code), COUNT(*) FROM b
UNION ALL
SELECT 'UNION', ARRAY_AGG(code ORDER BY code), COUNT(*) FROM u
UNION ALL
SELECT 'UNION ALL', ARRAY_AGG(code ORDER BY code), COUNT(*) FROM ua
UNION ALL
SELECT 'INTERSECT', ARRAY_AGG(code ORDER BY code), COUNT(*) FROM i
UNION ALL
SELECT 'EXCEPT', ARRAY_AGG(code ORDER BY code), COUNT(*) FROM x;

-- 4. Топ курсів за кількістю різних студентів (включно з нульовою).
SELECT c.code, c.name AS course_name,
       COUNT(DISTINCT e.student_id) AS student_count
FROM college.courses AS c
LEFT JOIN college.enrollments AS e ON e.course_id = c.course_id
GROUP BY c.course_id, c.code, c.name
ORDER BY student_count DESC, c.code;
