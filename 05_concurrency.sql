-- 05_concurrency.sql — конкурентний доступ: два техніки резервують останню деталь
-- Захист: SELECT ... FOR UPDATE.
-- Як запускати: два вікна (дві сесії) T1 і T2. Кроки виконувати СТРОГО по черзі.

-- Крок 0 (будь-яке вікно): на складі рівно 1 вільна деталь
UPDATE Inventory SET quantity_available = 1, quantity_reserved = 0 WHERE part_id = 1;

-- Крок 1 (вікно T1): блокуємо рядок деталі; COMMIT поки НЕ робимо. Бачимо free = 1.
BEGIN;
SELECT quantity_available - quantity_reserved AS free
FROM Inventory WHERE part_id = 1
FOR UPDATE;

-- Крок 2 (вікно T2): та сама спроба — запит ЧЕКАЄ, бо рядок заблокувала T1
BEGIN;
SELECT quantity_available - quantity_reserved AS free
FROM Inventory WHERE part_id = 1
FOR UPDATE;

-- Крок 3 (вікно T1): резервуємо деталь і завершуємо — блокування знімається
UPDATE Inventory
SET quantity_reserved = quantity_reserved + 1, last_update = now()
WHERE part_id = 1 AND quantity_available - quantity_reserved >= 1;
COMMIT;

-- Крок 4 (вікно T2): запит із кроку 2 завершується і показує free = 0.
-- Спроба резерву змінює 0 рядків, тому відкочуємося.
UPDATE Inventory
SET quantity_reserved = quantity_reserved + 1, last_update = now()
WHERE part_id = 1 AND quantity_available - quantity_reserved >= 1;
ROLLBACK;

-- Крок 5 (будь-яке вікно): перевірка — reserved = 1, а не 2
SELECT part_id, quantity_available, quantity_reserved FROM Inventory WHERE part_id = 1;
