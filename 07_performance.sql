-- 07_performance.sql — аналіз продуктивності

-- 1. Генерація даних
SELECT setseed(0.42);

INSERT INTO Customers (first_name, last_name, phone, email, date_reg)
SELECT 'Client' || g, 'Test' || g, NULL,
       'client' || g || '@example.com',
       timestamp '2023-12-01' + (g % 1000) * interval '1 day'
FROM generate_series(1, 20000) g;

INSERT INTO Devices (customer_id, device_type, brand, model, serial_number, purchase_date, warranty_duration)
SELECT c.ids[1 + (g % array_length(c.ids, 1))],
       (ARRAY['phone', 'laptop', 'tablet', 'headphones'])[1 + g % 4],
       (ARRAY['Apple', 'Samsung', 'Lenovo', 'Xiaomi', 'Acer'])[1 + g % 5],
       'Model ' || (g % 300),
       'GEN' || lpad(g::text, 8, '0'),
       date '2023-01-01' + (g % 1000),
       CASE WHEN g % 5 = 0 THEN NULL ELSE 12 END
FROM generate_series(1, 30000) g,
     (SELECT array_agg(customer_id) AS ids FROM Customers) c;

INSERT INTO RepairCases (device_id, intake_employee_id, reported_problem, received_at, repair_status, repair_priority)
SELECT d.ids[1 + floor(random() * array_length(d.ids, 1))::int],
       e.ids[1 + floor(random() * array_length(e.ids, 1))::int],
       'generated load',
       timestamp '2023-12-01' + random() * interval '1095 days',
       CASE WHEN s < 0.95 THEN 'ready' WHEN s < 0.97 THEN 'being repaired' ELSE 'approved' END,
       CASE WHEN p < 0.20 THEN 'high' WHEN p < 0.70 THEN 'medium' ELSE 'low' END
FROM (SELECT g, random() AS s, random() AS p FROM generate_series(1, 60000) g) x,
     (SELECT array_agg(device_id) AS ids FROM Devices) d,
     (SELECT array_agg(employee_id) AS ids FROM Employee) e;

INSERT INTO WorkOrderLines (repair_id, technician_id, employee_role, work_description, started_at, completed_at, work_status)
SELECT r.repair_id,
       t.ids[1 + (r.repair_id % array_length(t.ids, 1))],
       'technician',
       'generated work',
       CASE WHEN r.repair_status = 'approved' THEN NULL ELSE r.received_at + interval '1 hour' END,
       CASE WHEN r.repair_status = 'ready' THEN r.received_at + interval '3 hours' END,
       CASE r.repair_status WHEN 'ready' THEN 'finished' WHEN 'being repaired' THEN 'started' ELSE 'waiting' END
FROM RepairCases r,
     (SELECT array_agg(employee_id) AS ids FROM Employee WHERE employee_role = 'technician') t
WHERE r.reported_problem = 'generated load';

ANALYZE;

-- Кількість рядків
SELECT 'RepairCases' AS table_name, count(*) FROM RepairCases
UNION ALL SELECT 'WorkOrderLines', count(*) FROM WorkOrderLines
UNION ALL SELECT 'WorkOrderLines waiting', count(*) FROM WorkOrderLines WHERE work_status = 'waiting'
UNION ALL SELECT 'Devices', count(*) FROM Devices;

-- 2. Запит A: історія ремонтів пристрою (device_id = 1000)
DROP INDEX IF EXISTS idx_repaircases_device;
-- A1. До індексу
EXPLAIN (ANALYZE, BUFFERS)
SELECT r.repair_id, r.received_at, r.repair_status, r.repair_priority
FROM RepairCases r
WHERE r.device_id = 1000
ORDER BY r.received_at;

CREATE INDEX idx_repaircases_device ON RepairCases (device_id, received_at);
ANALYZE RepairCases;

-- A2. Після індексу
EXPLAIN (ANALYZE, BUFFERS)
SELECT r.repair_id, r.received_at, r.repair_status, r.repair_priority
FROM RepairCases r
WHERE r.device_id = 1000
ORDER BY r.received_at;

-- 3. Запит B: черга ремонтів
DROP INDEX IF EXISTS idx_wol_waiting;

-- B1. До індексу
EXPLAIN (ANALYZE, BUFFERS)
SELECT r.repair_id, d.brand, d.model, r.repair_priority, r.received_at
FROM RepairCases r
JOIN Devices d ON d.device_id = r.device_id
WHERE r.repair_status IN ('approved', 'being repaired')
  AND EXISTS (SELECT 1 FROM WorkOrderLines w
              WHERE w.repair_id = r.repair_id AND w.work_status = 'waiting')
ORDER BY CASE r.repair_priority WHEN 'high' THEN 1 WHEN 'medium' THEN 2 ELSE 3 END,
         r.received_at;

CREATE INDEX idx_wol_waiting ON WorkOrderLines (repair_id) WHERE work_status = 'waiting';
ANALYZE WorkOrderLines;

-- B2. Після індексу
EXPLAIN (ANALYZE, BUFFERS)
SELECT r.repair_id, d.brand, d.model, r.repair_priority, r.received_at
FROM RepairCases r
JOIN Devices d ON d.device_id = r.device_id
WHERE r.repair_status IN ('approved', 'being repaired')
  AND EXISTS (SELECT 1 FROM WorkOrderLines w
              WHERE w.repair_id = r.repair_id AND w.work_status = 'waiting')
ORDER BY CASE r.repair_priority WHEN 'high' THEN 1 WHEN 'medium' THEN 2 ELSE 3 END,
         r.received_at;

-- Перевірка: кількість рядків у черзі
SELECT count(*) AS queue_rows
FROM RepairCases r
WHERE r.repair_status IN ('approved', 'being repaired')
  AND EXISTS (SELECT 1 FROM WorkOrderLines w
              WHERE w.repair_id = r.repair_id AND w.work_status = 'waiting');

-- 4. Розмір таблиць та індексів
SELECT relname AS name, pg_size_pretty(pg_relation_size(oid)) AS size
FROM pg_class
WHERE relname IN ('repaircases', 'workorderlines', 'idx_repaircases_device', 'idx_wol_waiting')
ORDER BY relname;
