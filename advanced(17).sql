-- Практична робота №17. Складні багатотабличні запити
-- PostgreSQL, база college, схема college.
-- Передумова: таблиці departments, courses, students, enrollments існують.

-- 1. Кількість курсів і реєстрацій за підрозділами.
SELECT d.name AS department,
       COUNT(DISTINCT c.course_id) AS courses,
       COUNT(e.student_id) AS enrollments
FROM college.departments AS d
LEFT JOIN college.courses AS c USING (department_id)
LEFT JOIN college.enrollments AS e USING (course_id)
GROUP BY d.name
ORDER BY enrollments DESC;

-- 2. Середній бал студентів із щонайменше однією оцінкою.
SELECT s.student_id,
       ROUND(AVG(e.grade), 2) AS average_grade,
       COUNT(e.grade) AS grades_count
FROM college.students AS s
JOIN college.enrollments AS e USING (student_id)
GROUP BY s.student_id
HAVING COUNT(e.grade) >= 1
ORDER BY average_grade DESC;

-- 3. Курси без реєстрацій: LEFT JOIN + NULL.
SELECT c.course_id,
       c.name
FROM college.courses AS c
LEFT JOIN college.enrollments AS e USING (course_id)
WHERE e.course_id IS NULL
ORDER BY c.course_id;

-- 4. Курси без реєстрацій: NOT EXISTS.
SELECT c.course_id,
       c.name
FROM college.courses AS c
WHERE NOT EXISTS (
    SELECT 1
    FROM college.enrollments AS e
    WHERE e.course_id = c.course_id
)
ORDER BY c.course_id;

-- Підготовка до запиту 5 (виконано під час практичної).
-- Повторний запуск не додає тестових викладачів до непорожньої таблиці.
BEGIN;
CREATE TABLE IF NOT EXISTS college.teachers (
    teacher_id INTEGER GENERATED ALWAYS AS IDENTITY PRIMARY KEY,
    name TEXT NOT NULL
);
ALTER TABLE college.courses
ADD COLUMN IF NOT EXISTS teacher_id INTEGER
REFERENCES college.teachers(teacher_id);
INSERT INTO college.teachers (name)
SELECT v.name
FROM (VALUES ('Іваненко Олександр'), ('Петренко Олена'),
             ('Коваленко Андрій')) AS v(name)
WHERE NOT EXISTS (SELECT 1 FROM college.teachers);
WITH ranked_teachers AS (
    SELECT teacher_id,
           ROW_NUMBER() OVER (ORDER BY teacher_id) - 1 AS rn
    FROM college.teachers
)
UPDATE college.courses AS c
SET teacher_id = t.teacher_id
FROM ranked_teachers AS t
WHERE MOD(c.course_id,
          (SELECT COUNT(*) FROM college.teachers)) = t.rn
  AND c.teacher_id IS NULL;
COMMIT;

-- 5. Викладачі з найбільшою кількістю курсів.
SELECT t.teacher_id,
       t.name AS teacher_name,
       COUNT(c.course_id) AS courses_count
FROM college.teachers AS t
JOIN college.courses AS c USING (teacher_id)
GROUP BY t.teacher_id, t.name
HAVING COUNT(c.course_id) = (
    SELECT MAX(course_count)
    FROM (
        SELECT COUNT(*) AS course_count
        FROM college.courses
        WHERE teacher_id IS NOT NULL
        GROUP BY teacher_id
    ) AS counts
);

-- 6. Студенти з оцінками, вищими за середню по курсу.
SELECT s.student_id,
       c.name AS course_name,
       e.grade,
       (
           SELECT ROUND(AVG(e2.grade), 2)
           FROM college.enrollments AS e2
           WHERE e2.course_id = e.course_id
       ) AS course_average
FROM college.students AS s
JOIN college.enrollments AS e USING (student_id)
JOIN college.courses AS c USING (course_id)
WHERE e.grade > (
    SELECT AVG(e2.grade)
    FROM college.enrollments AS e2
    WHERE e2.course_id = e.course_id
)
ORDER BY s.student_id, c.course_id;

-- 7. Перетин кодів курсів перших двох підрозділів.
SELECT code
FROM college.courses
WHERE department_id = (
    SELECT department_id
    FROM college.departments
    ORDER BY department_id
    LIMIT 1
)
INTERSECT
SELECT code
FROM college.courses
WHERE department_id = (
    SELECT department_id
    FROM college.departments
    ORDER BY department_id
    LIMIT 1 OFFSET 1
);
