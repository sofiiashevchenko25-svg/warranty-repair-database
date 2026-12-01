-- 04_queries.sql — бізнес-запити
-- Запускати після 01_schema.sql і 02_test_data.sql.

-- Запит 1: Які ремонти зараз у черзі?
-- Черга = роботи зі статусом waiting; порядок: high -> medium -> low, далі за часом прийому.
SELECT r.repair_id, d.brand, d.model, r.priority, r.received_at
FROM "RepairCases" r
JOIN "WorkOrderLines" w ON w.repair_id = r.repair_id
JOIN "Devices" d ON d.device_id = r.device_id
WHERE w.work_status = 'waiting'
ORDER BY CASE r.priority WHEN 'high' THEN 1 WHEN 'medium' THEN 2 ELSE 3 END,
         r.received_at;

-- Запит 2: Скільки пристроїв високого пріоритету чекають на полагодження?
-- TODO

-- Запит 3: Які деталі та в якій кількості були використані під час погоджених ремонтів?
-- TODO

-- Запит 4: Скільки робіт виконав кожен технік і скільки з них пройшли інспекцію?
-- TODO
