-- Практична робота №12
-- Нормалізація реляційних таблиць до 3НФ і BCNF
-- Слободянюк Артем, ІПЗ-41
-- PostgreSQL: виконувати у базі college.
-- Скрипт розраховано на перший запуск у новій схемі.
-- Для скріншотів виконувати блоки послідовно.

-- 1. Початкове відношення (1НФ)
CREATE SCHEMA IF NOT EXISTS normalization_lab12;

CREATE TABLE normalization_lab12.enrollments_raw (
    student_id INTEGER,
    student_name VARCHAR(100),
    course_id INTEGER,
    course_name VARCHAR(100),
    credits INTEGER,
    department_id INTEGER,
    department_name VARCHAR(100),
    grade INTEGER,
    PRIMARY KEY (student_id, course_id)
);

INSERT INTO normalization_lab12.enrollments_raw
VALUES
    (1, 'Артем', 101, 'Бази даних', 4, 1, 'Інформатика', 95),
    (2, 'Олена', 101, 'Бази даних', 4, 1, 'Інформатика', 88),
    (1, 'Артем', 102, 'Програмування', 5, 1, 'Інформатика', 90),
    (3, 'Іван', 102, 'Програмування', 5, 1, 'Інформатика', 85);

SELECT * FROM normalization_lab12.enrollments_raw;

-- 2. Створення нормалізованої схеми (3НФ і BCNF)
-- Функціональні залежності:
-- student_id -> student_name
-- course_id -> course_name, credits, department_id
-- department_id -> department_name
-- (student_id, course_id) -> grade

CREATE TABLE normalization_lab12.departments (
    department_id INTEGER PRIMARY KEY,
    department_name VARCHAR(100) NOT NULL
);

CREATE TABLE normalization_lab12.students (
    student_id INTEGER PRIMARY KEY,
    student_name VARCHAR(100) NOT NULL
);

CREATE TABLE normalization_lab12.courses (
    course_id INTEGER PRIMARY KEY,
    course_name VARCHAR(100) NOT NULL,
    credits INTEGER NOT NULL CHECK (credits > 0),
    department_id INTEGER NOT NULL
        REFERENCES normalization_lab12.departments(department_id)
);

CREATE TABLE normalization_lab12.enrollments (
    student_id INTEGER
        REFERENCES normalization_lab12.students(student_id),
    course_id INTEGER
        REFERENCES normalization_lab12.courses(course_id),
    grade INTEGER CHECK (grade BETWEEN 0 AND 100),
    PRIMARY KEY (student_id, course_id)
);

-- 3. Перенесення даних
INSERT INTO normalization_lab12.departments
SELECT DISTINCT department_id, department_name
FROM normalization_lab12.enrollments_raw;

INSERT INTO normalization_lab12.students
SELECT DISTINCT student_id, student_name
FROM normalization_lab12.enrollments_raw;

INSERT INTO normalization_lab12.courses
SELECT DISTINCT course_id, course_name, credits, department_id
FROM normalization_lab12.enrollments_raw;

INSERT INTO normalization_lab12.enrollments
SELECT student_id, course_id, grade
FROM normalization_lab12.enrollments_raw;

-- 4. Перевірка безвтратності декомпозиції
SELECT
    s.student_id,
    s.student_name,
    c.course_id,
    c.course_name,
    c.credits,
    d.department_id,
    d.department_name,
    e.grade
FROM normalization_lab12.enrollments e
JOIN normalization_lab12.students s
    ON e.student_id = s.student_id
JOIN normalization_lab12.courses c
    ON e.course_id = c.course_id
JOIN normalization_lab12.departments d
    ON c.department_id = d.department_id
ORDER BY s.student_id, c.course_id;

-- 5. Демонстрація аномалії оновлення до нормалізації
UPDATE normalization_lab12.enrollments_raw
SET department_name = 'Комп''ютерні науки'
WHERE student_id = 1 AND course_id = 101;

SELECT * FROM normalization_lab12.enrollments_raw;

-- 6. Усунення аномалії після нормалізації
UPDATE normalization_lab12.departments
SET department_name = 'Комп''ютерні науки'
WHERE department_id = 1;

SELECT
    s.student_name,
    c.course_name,
    d.department_name,
    e.grade
FROM normalization_lab12.enrollments e
JOIN normalization_lab12.students s
    ON e.student_id = s.student_id
JOIN normalization_lab12.courses c
    ON e.course_id = c.course_id
JOIN normalization_lab12.departments d
    ON c.department_id = d.department_id;
