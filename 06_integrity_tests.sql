-- 06_integrity_tests.sql — тести цілісності
-- Запускати після sql/schema.sql і sql/data.sql.
-- Кожна команда навмисно порушує одне бізнес-правило, і база має її відхилити з помилкою.


-- Тест 1. Серійний номер пристрою унікальний (UNIQUE на Devices.serial_number).
-- Пробуємо додати пристрій із номером, який уже є в базі (MacBook Air клієнта №2).
-- Очікувано: ERROR: duplicate key value violates unique constraint "devices_serial_number_key"
INSERT INTO Devices (customer_id, device_type, brand, model, serial_number, purchase_date, warranty_duration)
VALUES (1, 'phone', 'Apple', 'iPhone 15', 'H9K4M2X7Q1', '2026-01-10', 12);

-- Тест 2. Зарезервовано не більше, ніж є на складі (CHECK у Inventory).
-- Пробуємо зарезервувати на 1 деталь більше, ніж є в наявності.
-- Очікувано: ERROR: new row for relation "inventory" violates check constraint "inventory_check"
UPDATE Inventory SET quantity_reserved = quantity_available + 1 WHERE part_id = 2;

-- Тест 3. Пріоритет має бути з дозволеного списку (CHECK на RepairCases.repair_priority).
-- Пробуємо створити ремонт із пріоритетом 'urgent', якого немає в списку low / medium / high.
-- Очікувано: ERROR: new row for relation "repaircases" violates check constraint "repaircases_repair_priority_check"
INSERT INTO RepairCases (device_id, intake_employee_id, reported_problem, received_at, repair_status, repair_priority)
VALUES (1, 4, 'Test', now(), 'received', 'urgent');

-- Тест 4. Діагноз має посилатися на існуючий ремонт (FOREIGN KEY Diagnoses.repair_id).
-- Пробуємо додати діагноз до ремонту №9999, якого не існує.
-- Очікувано: ERROR: insert or update on table "diagnoses" violates foreign key constraint "diagnoses_repair_id_fkey"
INSERT INTO Diagnoses (repair_id, technician_id, employee_role, diagnosis_description)
VALUES (9999, 1, 'technician', 'Test');

-- Контроль: жодна з команд вище нічого не змінила.
-- Очікувано на тестових даних: devices = 5, reserved_part_2 = 0, repairs = 5, diagnoses = 5
SELECT (SELECT count(*) FROM Devices)                              AS devices,
       (SELECT quantity_reserved FROM Inventory WHERE part_id = 2) AS reserved_part_2,
       (SELECT count(*) FROM RepairCases)                          AS repairs,
       (SELECT count(*) FROM Diagnoses)                            AS diagnoses;
