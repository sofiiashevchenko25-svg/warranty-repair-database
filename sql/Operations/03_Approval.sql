-- 3. Погодження клієнта
-- Таблиці: WorkApprovals, RepairCases, Returns.
-- Що реалізувати:
-- Записати рішення клієнта.
-- Зберегти дату погодження, орієнтовну вартість і коментар.
-- Якщо клієнт погодився — змінити статус ремонту на approved.
-- Якщо відмовився — змінити статус на declined і створити запис у Returns.
-- При відмові не запускати резервування запчастин.
-- Результат: рішення клієнта записане, статус ремонту оновлений.

-- бізнес правило гарантійний ремонт завжди автоматично безкоштовний

BEGIN;

Do $$
DECLARE
    -- рішення клієнта
    v_approved_by_customer BOOLEAN := TRUE; -- TRUE - погодився, FALSE - відмовився
    v_customer_comment TEXT := 'Approved. Test Approval.'; -- коментар клієнта

    -- iнші змінні
    v_repair_id INTEGER := 6; -- Приклад repair_id
    v_estimated_cost NUMERIC := 100.00; -- Приклад орієнтовної вартості
    v_approval_at TIMESTAMP := CURRENT_TIMESTAMP; -- Дата погодження

    v_is_under_warranty BOOLEAN;
    v_technician_id INTEGER;
    v_work_description TEXT;

    v_current_status VARCHAR;
    v_approval_id INTEGER;
    v_return_id INTEGER;

BEGIN
    -- Check if repair case exists
IF NOT EXISTS (SELECT 1 FROM RepairCases WHERE repair_id = v_repair_id) THEN
        RAISE EXCEPTION 'Repair case with ID % does not exist.', v_repair_id;
    END IF;


    -- Check if approval already exists for the repair case 
IF EXISTS (SELECT 1 FROM WorkApprovals WHERE repair_id = v_repair_id) THEN
        RAISE EXCEPTION 'Approval already exists for repair case ID %.', v_repair_id;
    END IF;

    --check diagnosis exists for the repair case
IF NOT EXISTS (SELECT 1 FROM Diagnoses WHERE repair_id = v_repair_id) THEN
        RAISE EXCEPTION 'Diagnosis does not exist for repair case ID %.', v_repair_id;
    END IF;


    --бізнес правило гарантійний ремонт завжди безкоштовний
SELECT rc.repair_status,
        (
            d.warranty_duration IS NOT NULL
            AND d.purchase_date + (d.warranty_duration * INTERVAL '1 month') >= CURRENT_DATE
        
        )
INTO v_current_status, v_is_under_warranty
FROM RepairCases rc
JOIN Devices d ON rc.device_id = d.device_id
WHERE rc.repair_id = v_repair_id
FOR UPDATE OF rc;

IF v_current_status <> 'under review' THEN
    RAISE EXCEPTION
        'Repair case ID % must be under review. Current status: %',
        v_repair_id, v_current_status;
END IF;

IF v_is_under_warranty THEN
    v_estimated_cost := 0.00;
END IF;

--
IF NOT v_approved_by_customer
AND EXISTS (SELECT 1 FROM Returns WHERE repair_id = v_repair_id) THEN
        RAISE EXCEPTION 'Return already exists for repair case ID %.', v_repair_id;
    END IF;


    -- Insert customer approval into WorkApprovals
INSERT INTO WorkApprovals (repair_id, approved_by_customer, approved_at, estimated_cost, customer_comment)
VALUES (v_repair_id, v_approved_by_customer, v_approval_at, v_estimated_cost, v_customer_comment)
RETURNING approval_id INTO v_approval_id;


    --Determine the new repair status based on customer approval

IF v_approved_by_customer THEN -- cus
        UPDATE RepairCases
        SET repair_status = 'approved'
        WHERE repair_id = v_repair_id;

        SELECT technician_id,
                COALESCE(
            NULLIF(recommended_actions, ''),
            diagnosis_description
        )
        INTO v_technician_id, v_work_description
        FROM Diagnoses
        WHERE repair_id = v_repair_id;

        INSERT INTO WorkOrderLines (
        repair_id,
        technician_id,
        employee_role,
        work_description,
        work_status
    )
    VALUES (
        v_repair_id,
        v_technician_id,
        'technician',
        v_work_description,
        'waiting'
    );


    ELSE
        UPDATE RepairCases
        SET repair_status = 'declined'
        WHERE repair_id = v_repair_id;


    --Create a return record for the declined repair case
    INSERT INTO Returns (repair_id, received_by_customer, customer_feedback, returned_at)
    VALUES (v_repair_id, FALSE, v_customer_comment, NULL)
    RETURNING return_id INTO v_return_id;
END IF;

    --Show results
SELECT repair_status
INTO v_current_status
FROM RepairCases
WHERE repair_id = v_repair_id;

RAISE NOTICE 'Customer approval recorded. Approval ID: %', v_approval_id;
RAISE NOTICE 'Repair case ID % updated to status: %', v_repair_id, v_current_status;
IF NOT v_approved_by_customer THEN
    RAISE NOTICE 'Return record created. Return ID: %', v_return_id;
END IF;
    
END;
 $$;
    
    --commit
COMMIT;
















