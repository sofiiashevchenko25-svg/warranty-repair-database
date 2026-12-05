-- 5. Початок ремонту
-- Таблиці: WorkOrderLines, RepairCases.
-- Що реалізувати:
-- Перевірити, що ремонт погоджений.
-- Перевірити черговість робіт за пріоритетом і датою отримання.
-- Переконатися, що технік не починає роботу нижчого пріоритету, поки має очікувану роботу вищого пріоритету.
-- Створити запис роботи або оновити відповідний запис.
-- Зафіксувати час початку.
-- Змінити статус ремонту на being repaired.
-- Результат: робота почалася, час зафіксований, статус ремонту оновлений.

BEGIN;

DO $$
DECLARE
    v_repair_id INTEGER := 6; -- Приклад repair_id
    v_technician_id INTEGER := 1; -- Приклад technician_id
    v_work_description TEXT := 'Test work description'; -- Опис роботи

    v_repair_priority VARCHAR;
    v_recieved_at TIMESTAMP;
    v_repair_status VARCHAR;

    v_work_line_id INTEGER;
BEGIN

   
    --Get repair status for the repair case
    SELECT repair_status, received_at, repair_priority
    INTO v_repair_status, v_recieved_at, v_repair_priority
    FROM RepairCases
    WHERE repair_id = v_repair_id
    FOR UPDATE;

    IF NOT FOUND THEN
        RAISE EXCEPTION 'Repair case with ID % not found.', v_repair_id;
    END IF;

-- Check if repair case is approved
    IF v_repair_status <> 'approved' THEN
        RAISE EXCEPTION 'Repair case with ID % is not approved. Current status: %', v_repair_id, v_repair_status;
    END IF;

--check if employee is a technician
    IF NOT EXISTS (SELECT 1 FROM Employee WHERE employee_id = v_technician_id AND employee_role = 'technician') THEN
        RAISE EXCEPTION 'Employee with ID % is not a technician.', v_technician_id;
    END IF;

--Check technician work queue for higher priority or earlier received work

IF EXISTS (SELECT 1 
            FROM WorkOrderLines wol
            JOIN RepairCases rc 
            ON wol.repair_id = rc.repair_id
            WHERE wol.technician_id = v_technician_id
            AND wol.work_status = 'waiting'
            AND wol.repair_id <> v_repair_id -- to exclude the current repair case
            AND(
                (v_repair_priority = 'medium' AND rc.repair_priority = 'high') -- if current repair is medium, check if technician has any waiting high priority work
                OR
                (v_repair_priority = 'low' AND rc.repair_priority IN ('high', 'medium')) -- if current repair is low, check if technician has any waiting high or medium priority work   
                OR
                (rc.repair_priority = v_repair_priority AND rc.received_at < v_recieved_at) --if current repair has same priority, check if technician has any waiting work with same priority but received earlier
            ) 
            ) THEN RAISE EXCEPTION 'Technician with ID % has pending work of higher priority or earlier received work. Cannot start this repair case.', v_technician_id;
            END IF;

--Find existing waiting work
SELECT work_line_id
INTO v_work_line_id
FROM WorkOrderLines
WHERE repair_id = v_repair_id
AND technician_id = v_technician_id
AND work_status = 'waiting'
FOR UPDATE;

IF FOUND THEN
    -- Update existing work order line to in progress
    UPDATE WorkOrderLines
    SET work_status = 'started',
        started_at = CURRENT_TIMESTAMP
    WHERE work_line_id = v_work_line_id;
ELSE
    -- Insert new work order line
    INSERT INTO WorkOrderLines (
        repair_id, 
        technician_id, 
        employee_role,
        work_description, 
        started_at, 
        work_status)
    VALUES (
        v_repair_id, 
        v_technician_id, 
        'technician',
        v_work_description, 
        CURRENT_TIMESTAMP, 
        'started')
    
    RETURNING work_line_id INTO v_work_line_id;
END IF;

-- Update repair case status to being repaired
UPDATE RepairCases
SET repair_status = 'being repaired'
WHERE repair_id = v_repair_id;

--Show results
RAISE NOTICE 'Repair work started successfully. Work Line ID: %, Repair ID: %, Technician ID: %', v_work_line_id, v_repair_id, v_technician_id;

END;
$$;

COMMIT;
 













