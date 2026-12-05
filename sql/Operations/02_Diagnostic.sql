-- 2. Діагностика та визначення гарантії
-- Таблиці: Diagnoses, RepairCases, Devices.
-- Що реалізувати:
-- Знайти пристрій за ремонтом.
-- Визначити гарантійний термін за датою покупки та тривалістю гарантії.
-- Додати діагноз: технік, опис проблеми, рекомендовані дії.
-- Оновити статус ремонту відповідно до правил гарантії.
-- Що перевірити:
-- Чи існує ремонт.
-- Чи працівник має роль technician.
-- Чи не порушується правило одного діагнозу на ремонт.
-- Результат: збережений діагноз і відповідний статус ремонту.

--BEGIN — починаємо транзакцію.
BEGIN;

--DECLARE — оголошуємо змінні.
DO $$ 
DECLARE
    -- Змінні для входу
    v_repair_id INTEGER := 6; -- Приклад repair_id
    v_technician_id INTEGER := 1; -- Приклад technician_id
    v_diagnosis_description TEXT := ' test diagnosis'; -- Опис проблеми
    v_recommended_actions TEXT := ' test recommended actions'; -- Рекомендовані дії

    -- Змінні для обчислень
    v_warranty_expiration_date DATE;
    v_is_under_warranty BOOLEAN;

    -- Змінні з бази даних
    v_device_id INTEGER;
    v_purchase_date DATE;
    v_warranty_duration INTEGER;

    -- Змінна для збереження нового diagnosis_id
    v_diagnosis_id INTEGER;

BEGIN  
-- Check — перевіряємо існування ремонту.
IF NOT EXISTS (SELECT 1 FROM RepairCases WHERE repair_id = v_repair_id) THEN
    RAISE EXCEPTION 'Repair case with ID % does not exist.', v_repair_id;
END IF;

--Find the device info and warranty details for the repair case.
SELECT  d.device_id, 
        d.purchase_date, 
        d.warranty_duration
-- записуєм значення в змінні
INTO    v_device_id, 
        v_purchase_date,
        v_warranty_duration
FROM RepairCases rc
JOIN Devices d 
ON rc.device_id = d.device_id
WHERE rc.repair_id = v_repair_id;

IF NOT FOUND THEN
    RAISE EXCEPTION 'Device for repair case ID % not found.', v_repair_id;
END IF;
--Check if employee is a technician.

IF NOT EXISTS (SELECT 1 FROM Employee WHERE employee_id = v_technician_id AND employee_role = 'technician') THEN
    RAISE EXCEPTION 'Employee with ID % is not a technician.', v_technician_id;
END IF;

--Check if a diagnosis already exists for the repair case.
IF EXISTS (SELECT 1 FROM Diagnoses WHERE repair_id = v_repair_id) THEN
    RAISE EXCEPTION 'A diagnosis already exists for repair case ID %.', v_repair_id;
END IF;

--Calculate warranty expiration date and determine if the repair is under warranty.
IF v_purchase_date IS NOT NULL 
    AND v_warranty_duration IS NOT NULL 
THEN
    -- Calculate warranty expiration date
    v_warranty_expiration_date := (v_purchase_date + make_interval(months => v_warranty_duration))::DATE;

    -- перевіряємо, чи ремонт знаходиться на гарантії
    IF CURRENT_DATE <= v_warranty_expiration_date 
    THEN v_is_under_warranty := TRUE;

    ELSE
        v_is_under_warranty := FALSE;
    END IF;

-- Якщо дата покупки або тривалість гарантії відсутні, вважаємо, що гарантія не діє.
Else
    v_warranty_expiration_date := NULL;
    v_is_under_warranty := FALSE; 
END IF;

--Determine the new repair status based on warranty and diagnosis.
IF v_is_under_warranty THEN
    UPDATE RepairCases
    SET repair_status = 'approved'-- гарантія діє, статус ремонту змінюється на "approved"
    WHERE repair_id = v_repair_id;
ELSE
    UPDATE RepairCases
    SET repair_status = 'under review' -- гарантія не діє, статус ремонту змінюється на "under review", тобто ремонт потребує додаткової верифікації у клієнта.
    WHERE repair_id = v_repair_id;
END IF;

---Insert the diagnosis into the Diagnoses table.
INSERT INTO Diagnoses
    (repair_id, 
    technician_id, 
    employee_role, 
    diagnosis_description, 
    recommended_actions, 
    diagnosis_at)
VALUES
    (v_repair_id, 
    v_technician_id, 
    'technician', 
    v_diagnosis_description, 
    v_recommended_actions, 
    CURRENT_TIMESTAMP)   

RETURNING diagnosis_id INTO v_diagnosis_id;


--Show results: the new diagnosis and updated repair status.
RAISE NOTICE 'Diagnosis created. ID: %', v_diagnosis_id;
RAISE NOTICE 'Repair case ID % updated to status: %', v_repair_id, 
    (SELECT repair_status FROM RepairCases WHERE repair_id = v_repair_id);
RAISE NOTICE 'Warranty active: %', v_is_under_warranty;

END; 
$$;

--commit 
COMMIT;



