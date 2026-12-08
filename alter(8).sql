-- Практична робота №8. PostgreSQL.
-- Виконати у базі college після практичної №7 або schema.sql.
-- Виконуйте блоки окремо для отримання скріншотів.
-- Блок ALTER використовує тимчасову копію courses, не змінюючи оригінал.

BEGIN;
CREATE TEMP TABLE ddl_courses (LIKE college.courses INCLUDING DEFAULTS);
ALTER TABLE pg_temp.ddl_courses ADD COLUMN description TEXT;
ALTER TABLE pg_temp.ddl_courses ALTER COLUMN description SET DEFAULT 'опис відсутній';

SELECT column_name, column_default FROM information_schema.columns
WHERE table_schema LIKE 'pg_temp_%' AND table_name = 'ddl_courses'
  AND column_name = 'description';

ALTER TABLE pg_temp.ddl_courses DROP COLUMN description;
SELECT column_name FROM information_schema.columns
WHERE table_schema LIKE 'pg_temp_%' AND table_name = 'ddl_courses'
ORDER BY ordinal_position;
DROP TABLE pg_temp.ddl_courses;
COMMIT;

-- TRUNCATE видаляє всі рядки, але залишає структуру.
CREATE TEMP TABLE ddl_demo (id INTEGER PRIMARY KEY, name TEXT NOT NULL);
INSERT INTO pg_temp.ddl_demo VALUES (1, 'Перший'), (2, 'Другий'), (3, 'Третій');
SELECT * FROM pg_temp.ddl_demo ORDER BY id;

TRUNCATE TABLE pg_temp.ddl_demo;
SELECT COUNT(*) AS row_count FROM pg_temp.ddl_demo; -- 0
SELECT column_name, data_type FROM information_schema.columns
WHERE table_schema LIKE 'pg_temp_%' AND table_name = 'ddl_demo'
ORDER BY ordinal_position;

-- DROP видаляє саму таблицю разом із її структурою.
DROP TABLE pg_temp.ddl_demo;
SELECT to_regclass('pg_temp.ddl_demo') AS remaining_table; -- NULL

-- Демонстрація залежності FK на тестових таблицях; робочі дані не змінюються.
CREATE TEMP TABLE ddl_parent (id INTEGER PRIMARY KEY);
CREATE TEMP TABLE ddl_child (
    id INTEGER PRIMARY KEY,
    parent_id INTEGER NOT NULL REFERENCES pg_temp.ddl_parent(id)
);

-- Очікувана помилка 2BP01 перехоплюється, щоб скрипт не переривався.
DO $$
BEGIN
    DROP TABLE pg_temp.ddl_parent RESTRICT;
    RAISE EXCEPTION 'Очікувана помилка залежності не виникла';
EXCEPTION
    WHEN dependent_objects_still_exist THEN
        RAISE NOTICE 'SQLSTATE %: %', SQLSTATE, SQLERRM;
END;
$$;

-- Для справжнього повідомлення ERROR у pgAdmin виконайте окремо:
-- DROP TABLE pg_temp.ddl_parent RESTRICT;
-- Потім виконайте ROLLBACK, якщо транзакція перервана.
-- Видаляти спочатку дочірню таблицю.
DROP TABLE pg_temp.ddl_child;
DROP TABLE pg_temp.ddl_parent;
