-- Практична робота №7
-- Виконувати у базі college від імені college_user.
BEGIN;

CREATE SCHEMA IF NOT EXISTS college;

CREATE TABLE college.departments (
    department_id INTEGER GENERATED ALWAYS AS IDENTITY,
    code VARCHAR(10) NOT NULL,
    name TEXT NOT NULL,
    CONSTRAINT pk_departments PRIMARY KEY (department_id),
    CONSTRAINT uq_departments_code UNIQUE (code)
);

CREATE TABLE college.students (
    student_id INTEGER GENERATED ALWAYS AS IDENTITY,
    surname TEXT NOT NULL,
    group_code VARCHAR(10) NOT NULL,
    CONSTRAINT pk_students PRIMARY KEY (student_id)
);

CREATE DOMAIN college.credit_count AS SMALLINT
    CHECK (VALUE BETWEEN 1 AND 30);

CREATE TABLE college.courses (
    course_id INTEGER GENERATED ALWAYS AS IDENTITY,
    department_id INTEGER NOT NULL,
    code VARCHAR(10) NOT NULL,
    name TEXT NOT NULL,
    tuition_fee NUMERIC(10, 2) NOT NULL,
    credits college.credit_count NOT NULL,
    CONSTRAINT pk_courses PRIMARY KEY (course_id),
    CONSTRAINT uq_courses_code UNIQUE (code),
    CONSTRAINT fk_courses_department FOREIGN KEY (department_id)
        REFERENCES college.departments (department_id),
    CONSTRAINT chk_courses_fee CHECK (tuition_fee >= 0),
    CONSTRAINT chk_courses_credits CHECK (credits BETWEEN 1 AND 30)
);

CREATE TABLE college.enrollments (
    student_id INTEGER NOT NULL,
    course_id INTEGER NOT NULL,
    CONSTRAINT pk_enrollments PRIMARY KEY (student_id, course_id),
    CONSTRAINT fk_enrollments_student FOREIGN KEY (student_id)
        REFERENCES college.students (student_id),
    CONSTRAINT fk_enrollments_course FOREIGN KEY (course_id)
        REFERENCES college.courses (course_id)
);

COMMIT;

SELECT table_name FROM information_schema.tables
WHERE table_schema = 'college'
ORDER BY table_name;
