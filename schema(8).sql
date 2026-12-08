-- Практична робота №8. PostgreSQL.
-- Виконати у базі college від імені власника схеми.
-- Схема octo відповідає практичній №4 (одна локальна БД готелю).
-- Наявні навчальні таблиці college з №7 не змінюються.
-- Запускати один раз для порожньої схеми octo.

BEGIN;
CREATE SCHEMA IF NOT EXISTS octo;
CREATE SCHEMA IF NOT EXISTS college;

-- Відтворення навчальної схеми №7 у порожній базі.
-- Якщо №7 вже виконано, наявні об'єкти зберігаються.
CREATE TABLE IF NOT EXISTS college.departments (
    department_id INTEGER GENERATED ALWAYS AS IDENTITY PRIMARY KEY,
    code VARCHAR(10) NOT NULL UNIQUE,
    name TEXT NOT NULL
);
CREATE TABLE IF NOT EXISTS college.students (
    student_id INTEGER GENERATED ALWAYS AS IDENTITY PRIMARY KEY,
    surname TEXT NOT NULL,
    group_code VARCHAR(10) NOT NULL
);
DO $$
BEGIN
    IF to_regtype('college.credit_count') IS NULL THEN
        CREATE DOMAIN college.credit_count AS SMALLINT CHECK (VALUE BETWEEN 1 AND 30);
    END IF;
END;
$$;
CREATE TABLE IF NOT EXISTS college.courses (
    course_id INTEGER GENERATED ALWAYS AS IDENTITY PRIMARY KEY,
    department_id INTEGER NOT NULL REFERENCES college.departments(department_id),
    code VARCHAR(10) NOT NULL UNIQUE,
    name TEXT NOT NULL,
    tuition_fee NUMERIC(10, 2) NOT NULL CHECK (tuition_fee >= 0),
    credits college.credit_count NOT NULL CHECK (credits BETWEEN 1 AND 30)
);
CREATE TABLE IF NOT EXISTS college.enrollments (
    student_id INTEGER NOT NULL REFERENCES college.students(student_id),
    course_id INTEGER NOT NULL REFERENCES college.courses(course_id),
    PRIMARY KEY (student_id, course_id)
);

CREATE TABLE octo.clients (
    client_id CHAR(8) PRIMARY KEY CHECK (client_id ~ '^[0-9]{8}$'),
    full_name VARCHAR(150) NOT NULL CHECK (btrim(full_name) <> '')
);

CREATE TABLE octo.hotels (
    hotel_id CHAR(8) PRIMARY KEY CHECK (hotel_id ~ '^[0-9]{8}$'),
    name VARCHAR(150) NOT NULL CHECK (btrim(name) <> ''),
    address VARCHAR(255) NOT NULL CHECK (btrim(address) <> '')
);

CREATE TABLE octo.rooms (
    room_number INTEGER PRIMARY KEY CHECK (room_number > 0),
    hotel_id CHAR(8) NOT NULL REFERENCES octo.hotels(hotel_id) ON DELETE RESTRICT,
    status VARCHAR(20) NOT NULL DEFAULT 'вільна'
        CHECK (status IN ('вільна', 'зайнята', 'заброньована', 'недоступна'))
);

CREATE TABLE octo.bookings (
    booking_id CHAR(10) PRIMARY KEY CHECK (length(btrim(booking_id)) = 10),
    room_number INTEGER NOT NULL REFERENCES octo.rooms(room_number) ON DELETE RESTRICT,
    check_in TIMESTAMP NOT NULL,
    check_out TIMESTAMP NOT NULL,
    status VARCHAR(20) NOT NULL DEFAULT 'заброньовано'
        CHECK (status IN ('заброньовано', 'заселено', 'завершено', 'скасовано')),
    CONSTRAINT chk_booking_period CHECK (check_out > check_in),
    -- Вбудовані GiST-оператори для діапазонів; не потрібне розширення.
    CONSTRAINT excl_active_booking EXCLUDE USING gist (
        int8range(room_number::bigint, room_number::bigint + 1, '[)') WITH &&,
        tsrange(check_in, check_out, '[)') WITH &&
    ) WHERE (status IN ('заброньовано', 'заселено'))
);

CREATE TABLE octo.booking_participants (
    client_id CHAR(8) NOT NULL REFERENCES octo.clients(client_id) ON DELETE RESTRICT,
    booking_id CHAR(10) NOT NULL REFERENCES octo.bookings(booking_id) ON DELETE CASCADE,
    PRIMARY KEY (client_id, booking_id)
);

-- У навчальному варіанті clients розміщено в тій самій БД,
-- тому логічний міжбазовий FK із №4 замінено фізичним FK.
-- В оригінальній розподіленій архітектурі його перевіряє застосунок.

CREATE FUNCTION octo.check_booking_participants()
RETURNS trigger LANGUAGE plpgsql AS $$
DECLARE
    target_id CHAR(10);
BEGIN
    IF TG_TABLE_NAME = 'bookings' THEN
        target_id := NEW.booking_id;
    ELSE
        target_id := OLD.booking_id;
    END IF;

    -- Якщо саме бронювання видалене, учасники більше не потрібні.
    IF EXISTS (SELECT 1 FROM octo.bookings WHERE booking_id = target_id)
       AND NOT EXISTS (
           SELECT 1 FROM octo.booking_participants WHERE booking_id = target_id
       ) THEN
        RAISE EXCEPTION 'Бронювання % має містити хоча б одного учасника', target_id
            USING ERRCODE = '23514';
    END IF;
    RETURN NULL;
END;
$$;

CREATE CONSTRAINT TRIGGER booking_requires_participant
AFTER INSERT OR UPDATE ON octo.bookings
DEFERRABLE INITIALLY DEFERRED
FOR EACH ROW EXECUTE FUNCTION octo.check_booking_participants();

CREATE CONSTRAINT TRIGGER participant_change_check
AFTER DELETE OR UPDATE ON octo.booking_participants
DEFERRABLE INITIALLY DEFERRED
FOR EACH ROW EXECUTE FUNCTION octo.check_booking_participants();

-- TRUNCATE не запускає рядкові тригери; забороняємо окреме очищення учасників.
CREATE FUNCTION octo.prevent_participants_truncate()
RETURNS trigger LANGUAGE plpgsql AS $$
BEGIN
    RAISE EXCEPTION 'Очищення учасників через TRUNCATE заборонене';
END;
$$;

CREATE TRIGGER prevent_participants_truncate
BEFORE TRUNCATE ON octo.booking_participants
FOR EACH STATEMENT EXECUTE FUNCTION octo.prevent_participants_truncate();

COMMIT;

SELECT table_name FROM information_schema.tables
WHERE table_schema = 'octo' ORDER BY table_name;
