-- Практична робота №10. Реалізація цілісності даних.
-- База college, схема college. Виконувати один раз на відсутніх тестових таблицях.
-- Для повторного виконання не видаляйте існуючі таблиці без перевірки.
-- DO перехоплює навмисні помилки і виводить їх у Messages, щоб не перервати скрипт.

-- 1. Створення тестових таблиць.
CREATE TABLE college.test_departments (
    department_id INTEGER PRIMARY KEY,
    name VARCHAR(100) NOT NULL UNIQUE
);
CREATE TABLE college.test_courses (
    course_id INTEGER PRIMARY KEY,
    department_id INTEGER NOT NULL,
    code VARCHAR(20) UNIQUE,
    name VARCHAR(100) NOT NULL,
    credits INTEGER NOT NULL DEFAULT 3,
    CONSTRAINT chk_credits CHECK (credits BETWEEN 1 AND 10),
    CONSTRAINT fk_department FOREIGN KEY (department_id)
        REFERENCES college.test_departments(department_id)
        ON DELETE RESTRICT
);
CREATE TABLE college.test_course_materials (
    material_id INTEGER PRIMARY KEY,
    course_id INTEGER NOT NULL,
    title VARCHAR(100) NOT NULL,
    CONSTRAINT fk_course FOREIGN KEY (course_id)
        REFERENCES college.test_courses(course_id)
        ON DELETE CASCADE
);

-- 2. Заповнення таблиць.
INSERT INTO college.test_departments VALUES
    (1, 'Інформаційні технології'), (2, 'Економіка');
INSERT INTO college.test_courses VALUES
    (1, 1, 'DB01', 'Бази даних', 5),
    (2, 1, 'PR01', 'Програмування', 6),
    (3, 2, 'EC01', 'Економіка', 4);
INSERT INTO college.test_course_materials VALUES
    (1, 1, 'Лекція №1'),
    (2, 1, 'Практична робота №1'),
    (3, 2, 'Лекція з програмування');
SELECT * FROM college.test_courses;

-- 3. Перевірка ON DELETE RESTRICT.
-- RESTRICT: очікується SQLSTATE 23001 або 23503.
DO $$
BEGIN
    DELETE FROM college.test_departments WHERE department_id = 1;
    RAISE EXCEPTION 'Неочікуваний успіх: тестову зміну відкотено';
EXCEPTION WHEN OTHERS THEN
    RAISE NOTICE 'RESTRICT: SQLSTATE %, %', SQLSTATE, SQLERRM;
END $$;

-- Перевірка, що підрозділ та його курси залишилися.
SELECT * FROM college.test_departments WHERE department_id = 1;
SELECT * FROM college.test_courses WHERE department_id = 1;

-- 4. Перевірка ON DELETE CASCADE.
SELECT * FROM college.test_course_materials WHERE course_id = 1;

-- 4.1. Каскадне видалення.
DELETE FROM college.test_courses WHERE course_id = 1;
SELECT * FROM college.test_course_materials;

-- 5. Перевірка обмежень.
-- PRIMARY KEY: очікується SQLSTATE 23505.
DO $$
BEGIN
    INSERT INTO college.test_departments VALUES (1, 'Новий підрозділ');
    RAISE EXCEPTION 'Неочікуваний успіх: тестову зміну відкотено';
EXCEPTION WHEN OTHERS THEN
    RAISE NOTICE 'PRIMARY KEY: SQLSTATE %, %', SQLSTATE, SQLERRM;
END $$;

-- FOREIGN KEY: очікується SQLSTATE 23503.
DO $$
BEGIN
    INSERT INTO college.test_courses VALUES (10, 999, 'TS01', 'Тестовий курс', 3);
    RAISE EXCEPTION 'Неочікуваний успіх: тестову зміну відкотено';
EXCEPTION WHEN OTHERS THEN
    RAISE NOTICE 'FOREIGN KEY: SQLSTATE %, %', SQLSTATE, SQLERRM;
END $$;

-- UNIQUE: очікується SQLSTATE 23505.
DO $$
BEGIN
    INSERT INTO college.test_courses VALUES (10, 1, 'PR01', 'Новий курс', 3);
    RAISE EXCEPTION 'Неочікуваний успіх: тестову зміну відкотено';
EXCEPTION WHEN OTHERS THEN
    RAISE NOTICE 'UNIQUE: SQLSTATE %, %', SQLSTATE, SQLERRM;
END $$;

-- NOT NULL: очікується SQLSTATE 23502.
DO $$
BEGIN
    INSERT INTO college.test_courses VALUES (10, 1, 'TS02', NULL, 3);
    RAISE EXCEPTION 'Неочікуваний успіх: тестову зміну відкотено';
EXCEPTION WHEN OTHERS THEN
    RAISE NOTICE 'NOT NULL: SQLSTATE %, %', SQLSTATE, SQLERRM;
END $$;

-- CHECK: очікується SQLSTATE 23514.
DO $$
BEGIN
    INSERT INTO college.test_courses VALUES (10, 1, 'TS03', 'Тестовий курс', 15);
    RAISE EXCEPTION 'Неочікуваний успіх: тестову зміну відкотено';
EXCEPTION WHEN OTHERS THEN
    RAISE NOTICE 'CHECK: SQLSTATE %, %', SQLSTATE, SQLERRM;
END $$;

-- 6. UNIQUE та NULL.
INSERT INTO college.test_courses VALUES
    (20, 1, NULL, 'Курс А', 3),
    (21, 1, NULL, 'Курс Б', 4),
    (22, 1, NULL, 'Курс В', 5);
SELECT * FROM college.test_courses WHERE code IS NULL;
SELECT COUNT(*) AS null_count FROM college.test_courses WHERE code IS NULL;

-- 7. CHECK та DEFAULT.
INSERT INTO college.test_courses VALUES
    (30, 1, 'MIN01', 'Мінімальне значення', 1),
    (31, 1, 'MAX01', 'Максимальне значення', 10),
    (32, 1, 'DEF01', 'Значення за замовчуванням', DEFAULT);
SELECT * FROM college.test_courses WHERE course_id IN (30, 31, 32);

-- DEFAULT не є обмеженням: явний NULL порушує NOT NULL, а не DEFAULT.
-- Очікувані значення кредитів для курсів 30, 31, 32: 1, 10, 3.
