-- 04_queries.sql — бізнес-запити
-- Запускати після sql/schema.sql і sql/data.sql.

-- Запит 1: Які ремонти зараз у черзі?
-- Черга = роботи зі статусом waiting; порядок: high -> medium -> low, далі за часом прийому.
SELECT r.repair_id, d.brand, d.model, r.repair_priority, r.received_at
FROM RepairCases r
JOIN WorkOrderLines w ON w.repair_id = r.repair_id
JOIN Devices d ON d.device_id = r.device_id
WHERE w.work_status = 'waiting'
ORDER BY CASE r.repair_priority WHEN 'high' THEN 1 WHEN 'medium' THEN 2 ELSE 3 END,
         r.received_at;

-- Запит 2: Скільки пристроїв високого пріоритету чекають на полагодження?
-- Та сама черга, тільки high; кожен пристрій рахуємо один раз.
SELECT COUNT(DISTINCT r.device_id) AS high_priority_waiting
FROM RepairCases r
JOIN WorkOrderLines w ON w.repair_id = r.repair_id
WHERE w.work_status = 'waiting'
  AND r.repair_priority = 'high';

-- Запит 3: Які деталі та в якій кількості були використані під час погоджених ремонтів?
-- Погоджений = approved_by_customer = true; IN замість JOIN, щоб не задвоїти кількість.
SELECT p.part_name, SUM(pu.quantity) AS total_used
FROM PartUsage pu
JOIN Parts p ON p.part_id = pu.part_id
WHERE pu.repair_id IN (
    SELECT repair_id FROM WorkApprovals WHERE approved_by_customer = true
)
GROUP BY p.part_id, p.part_name
ORDER BY total_used DESC;

-- Запит 4: Скільки робіт виконав кожен технік і скільки з них пройшли інспекцію?
-- Робота пройшла, якщо найближча інспекція ремонту після її завершення має passed = true.
WITH finished AS (
    SELECT w.work_line_id, w.technician_id,
           (SELECT i.passed
            FROM Inspections i
            WHERE i.repair_id = w.repair_id
              AND i.inspection_date >= w.completed_at
            ORDER BY i.inspection_date
            LIMIT 1) AS passed
    FROM WorkOrderLines w
    WHERE w.work_status = 'finished'
)
SELECT e.first_name || ' ' || e.last_name AS technician,
       COUNT(f.work_line_id) AS finished_works,
       COUNT(f.work_line_id) FILTER (WHERE f.passed) AS passed_works
FROM Employee e
LEFT JOIN finished f ON f.technician_id = e.employee_id
WHERE e.employee_role = 'technician'
GROUP BY e.employee_id, e.first_name, e.last_name
ORDER BY technician;
