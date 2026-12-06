-- 7. Інспекція
-- Таблиці: Inspections, RepairCases, Returns.
-- Що реалізувати:
-- Перевірити, що інспектор має роль inspector.
-- Створити запис перевірки.
-- Зберегти результат passed та коментар.
-- Два варіанти:
-- Якщо перевірку пройдено — статус ремонту ready.
-- Якщо не пройдено — зберегти причину, повернути статус ремонту до being repaired і передати його на повторний ремонт.
-- Результат: зафіксований результат інспекції та відповідний стан ремонту.


BEGIN;

DO $$
DECLARE
    -- Inspection par
    v_repair_id INTEGER := 6;
    v_inspector_id INTEGER := 4;
    v_passed BOOLEAN := TRUE;
    v_inspection_comment TEXT := 'Test inspection';

    v_repair_status VARCHAR;
    v_inspection_id INTEGER;
    v_return_id INTEGER;


BEGIN

    -- 1. Check if repair case exists
        SELECT repair_status
    INTO v_repair_status
    FROM RepairCases
    WHERE repair_id = v_repair_id
    FOR UPDATE;

    IF NOT FOUND THEN
        RAISE EXCEPTION 'Repair case with ID % does not exist.', v_repair_id;
    END IF;


    
    -- 2. Check repair 
    IF v_repair_status <> 'being repaired' THEN
       RAISE EXCEPTION 'Repair case with ID % is not ready for inspection. Current status: %',
        v_repair_id, v_repair_status;
    END IF; 


    -- 3. Check if employee exists and has inspector role
    IF NOT EXISTS (
    SELECT 1
    FROM Employee
    WHERE employee_id = v_inspector_id
    AND employee_role = 'inspector'
    )THEN
        RAISE EXCEPTION 'Employee with ID % is not an inspector.', v_inspector_id;
    END IF;

    IF NOT EXISTS (
        SELECT 1
        FROM WorkOrderLines
        WHERE repair_id = v_repair_id
            
    )OR EXISTS(
        SELECT 1
        FROM WorkOrderLines
        WHERE repair_id = v_repair_id
        AND work_status <> 'finished'
    ) 
     THEN
        RAISE EXCEPTION 'Repair case with ID % has no finished work.',
            v_repair_id;
    END IF;
    
    -- Check that new work was completed after the last inspection
    IF (
        SELECT MAX(inspection_date)
        FROM Inspections
        WHERE repair_id = v_repair_id
    ) >= (
        SELECT MAX(completed_at)
        FROM WorkOrderLines
        WHERE repair_id = v_repair_id
    ) THEN

        RAISE EXCEPTION
            'New completed work is required before another inspection.';
    END IF;






    IF NOT v_passed
        AND NULLIF(TRIM(v_inspection_comment), '') IS NULL THEN
         RAISE EXCEPTION
        'Inspection failure reason must be provided.';
    END IF;


    -- 4. Insert inspection record into Inspections
        INSERT INTO Inspections(
        repair_id,
        inspector_id,
        employee_role,
        inspection_date,
        passed,
        inspection_notes
    )
    VALUES (
        v_repair_id,
        v_inspector_id,
        'inspector',
        CURRENT_TIMESTAMP,
        v_passed,
        v_inspection_comment
    )
    RETURNING inspection_id INTO v_inspection_id;

    -- 5. Update RepairCases status
    -- If passed -> ready
    -- If failed -> being repaired

   IF v_passed THEN
    UPDATE RepairCases
    SET repair_status = 'ready'
    WHERE repair_id = v_repair_id;

    ELSE
        UPDATE RepairCases
        SET repair_status = 'being repaired'
        WHERE repair_id = v_repair_id;

    END IF; 


    -- 6. Returns
    IF v_passed THEN
    IF EXISTS (
        SELECT 1
        FROM Returns
        WHERE repair_id = v_repair_id
    )  THEN
        RAISE EXCEPTION 'Return record already exists for repair ID %.',
            v_repair_id;
    END IF;

    INSERT INTO Returns(
        repair_id,
        received_by_customer,
        customer_feedback,
        returned_at
    )
    VALUES (
        v_repair_id,
        FALSE,
        NULL,
        NULL
    )
    RETURNING return_id INTO v_return_id;
    END IF;


    -- 7. Show results
SELECT repair_status
INTO v_repair_status
FROM RepairCases
WHERE repair_id = v_repair_id;

RAISE NOTICE 'Inspection recorded successfully.';
RAISE NOTICE 'Inspection ID: %, Repair ID: %, Passed: %',
    v_inspection_id, v_repair_id, v_passed;

RAISE NOTICE 'Repair status: %', v_repair_status;

IF v_passed THEN
    RAISE NOTICE 'Return record created. Return ID: %', v_return_id;
ELSE
    RAISE NOTICE 'Inspection failed. Repair sent for rework.';
END IF;

END;
$$;

COMMIT;

















