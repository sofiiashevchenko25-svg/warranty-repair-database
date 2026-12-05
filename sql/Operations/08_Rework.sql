-- 8. Повторний ремонт
-- Таблиці: WorkOrderLines, RepairCases.
-- Що реалізувати:
-- Після невдалої інспекції створити новий рядок WorkOrderLines.
-- Прописати завдання виправити проблеми, зазначені інспектором.
-- Призначити техніка.
-- Передбачити очікування повторного початку роботи.
-- Важливо: це новий рядок роботи, а не перезапис попереднього. Історія першої спроби має залишитися.
-- Результат: нове завдання для повторного ремонту.


BEGIN;

DO $$
DECLARE

    v_repair_id INTEGER := 6;
    v_technician_id INTEGER := 1;

    v_repair_status VARCHAR;
    v_inspection_comment TEXT;
    v_work_description TEXT;
    v_work_line_id INTEGER;
    v_last_inspection_passed BOOLEAN;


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

    IF v_repair_status <> 'being repaired' THEN
        RAISE EXCEPTION 'Repair case with ID % is not in rework status.',
        v_repair_id;
    END IF;

    -- 2. Check if the latest inspection failed

    SELECT passed, inspection_notes
    INTO v_last_inspection_passed, v_inspection_comment
    FROM Inspections
    WHERE repair_id = v_repair_id
    ORDER BY inspection_date DESC, inspection_id DESC
    LIMIT 1;

    IF NOT FOUND THEN
        RAISE EXCEPTION 'No inspection found for repair case ID %.',
            v_repair_id;
    END IF;

    IF v_last_inspection_passed THEN
        RAISE EXCEPTION 'Latest inspection passed. Rework is not required for repair case ID %.',
            v_repair_id;
    END IF;
  
    -- Check if employee exists and has technician role
    IF NOT EXISTS (
        SELECT 1
        FROM Employee
        WHERE employee_id = v_technician_id
        AND employee_role = 'technician'
        )THEN
            RAISE EXCEPTION 'Employee with ID % is not a technician.', v_technician_id;
        END IF;

    -- 5. Check if previous work is finished
        IF NOT EXISTS (
        SELECT 1
        FROM WorkOrderLines
        WHERE repair_id = v_repair_id
        )
        OR EXISTS(
            SELECT 1
        FROM WorkOrderLines
        WHERE repair_id = v_repair_id
        AND work_status <> 'finished'
        )
        THEN
        RAISE EXCEPTION 'Previous work is not finished for repair case ID %.',v_repair_id;
        END IF;

    -- 6. Create a new WorkOrderLines record
    -- Assign technician
    -- Set work_status = waiting
    -- Keep previous work records unchanged

    v_work_description := 'Rework required. Inspection issue: ' 
    || COALESCE(v_inspection_comment, 'No details provided.');

    INSERT INTO WorkOrderLines(
     repair_id,
    technician_id,
    employee_role,
    work_description,
    started_at,
    completed_at,
    work_status
)
VALUES(
    v_repair_id,
    v_technician_id,
    'technician',
    v_work_description,
    NULL,
    NULL,
    'waiting'
)
RETURNING work_line_id INTO v_work_line_id;

-- Show results
RAISE NOTICE 'Rework task created successfully.';
RAISE NOTICE 'Repair ID: %, Work Line ID: %, Technician ID: %',
    v_repair_id, v_work_line_id, v_technician_id;
RAISE NOTICE 'Work status: waiting.';
RAISE NOTICE 'Rework description: %', v_work_description;

END;
$$;

COMMIT;








