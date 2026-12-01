-- 05_concurrency.sql — конкурентний доступ: два техніки резервують останню деталь
-- Захист: SELECT ... FOR UPDATE. Запуск: два вікна pgAdmin (T1 і T2), по черзі.

-- Підготовка: на складі рівно 1 вільна деталь
UPDATE "Inventory" SET quantity_available = 1, quantity_reserved = 0 WHERE part_id = 1;

-- T1 (вікно 1)
BEGIN;
SELECT quantity_available - quantity_reserved AS free
FROM "Inventory" WHERE part_id = 1
FOR UPDATE;
UPDATE "Inventory"
SET quantity_reserved = quantity_reserved + 1, last_updated = now()
WHERE part_id = 1 AND quantity_available - quantity_reserved >= 1;
COMMIT;

-- T2 (вікно 2, запускати після SELECT у T1)
BEGIN;
SELECT quantity_available - quantity_reserved AS free
FROM "Inventory" WHERE part_id = 1
FOR UPDATE;
UPDATE "Inventory"
SET quantity_reserved = quantity_reserved + 1, last_updated = now()
WHERE part_id = 1 AND quantity_available - quantity_reserved >= 1;
ROLLBACK;

-- Перевірка: reserved = 1, а не 2
SELECT part_id, quantity_available, quantity_reserved FROM "Inventory" WHERE part_id = 1;
