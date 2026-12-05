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
    v_inspection_comment TEXT := 'Test inspection'

    v_repair_status VARCHAR;
    v_inspection_id INTEGER;
    v_return_id INTEGER;


BEGIN

    -- 1. Check if repair case exists
        SELECT repair_status,
    INTO v_repair_status
    FROM RepairCases
    WHERE repair_id = v_repair_id
    FOR UPDATE;

    IF NOT FOUND THEN
        RAISE EXCEPTION 'Repair case with ID % does not exist.', v_repair_id;
    END IF;


    
    -- 2. Check repair 
    IF v_repair_status <> 'being repaired'


    -- 3. Check if employee exists and has inspector role
    IF NOT EXISTS (
    SELECT 1
    FROM Employee
    WHERE employee_id = v_inspection_id
    AND employee_role = 'inspector'
    )THEN
        RAISE EXCEPTION 'Employee with ID % is not an inspector.', v_inspector_id;
    END IF;

    -- 4. Insert inspection record into Inspections


    -- 5. Update RepairCases status
    -- If passed -> ready
    -- If failed -> being repaired


    -- 6. Handle Returns if required


    -- 7. Show results


END;
$$;

COMMIT;

















