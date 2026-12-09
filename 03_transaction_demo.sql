-- 03_transaction_demo.sql — демонстрація COMMIT і ROLLBACK
-- Резервування деталі складається з двох змін, які мають пройти разом:
-- запис у PartUsage і збільшення quantity_reserved в Inventory (як у Operations/04_Reserve.sql).
-- Запускати після sql/schema.sql і sql/data.sql (через psql або виділеними блоками в pgAdmin).

-- Крок 1. Стан ДО
SELECT part_id, quantity_available, quantity_reserved FROM Inventory WHERE part_id = 1;
SELECT count(*) AS partusage_rows_repair_3 FROM PartUsage WHERE repair_id = 3;

-- Крок 2. Транзакція з помилкою: друга зміна порушує CHECK (резерв більший за наявність)
BEGIN;
INSERT INTO PartUsage (repair_id, part_id, quantity) VALUES (3, 1, 100);
UPDATE Inventory SET quantity_reserved = quantity_reserved + 100, last_update = now()
WHERE part_id = 1;      -- ПОМИЛКА: violates check constraint "inventory_check"
COMMIT;                 -- транзакцію перервано, тому PostgreSQL виконує ROLLBACK

-- Крок 3. Стан ПІСЛЯ ROLLBACK: не змінилося нічого, навіть перший INSERT
SELECT part_id, quantity_available, quantity_reserved FROM Inventory WHERE part_id = 1;
SELECT count(*) AS partusage_rows_repair_3 FROM PartUsage WHERE repair_id = 3;

-- Крок 4. Успішна транзакція: резервуємо 1 деталь
BEGIN;
INSERT INTO PartUsage (repair_id, part_id, quantity) VALUES (3, 1, 1);
UPDATE Inventory SET quantity_reserved = quantity_reserved + 1, last_update = now()
WHERE part_id = 1;
COMMIT;

-- Крок 5. Стан ПІСЛЯ COMMIT: обидві зміни збережено
SELECT part_id, quantity_available, quantity_reserved FROM Inventory WHERE part_id = 1;
SELECT count(*) AS partusage_rows_repair_3 FROM PartUsage WHERE repair_id = 3;
