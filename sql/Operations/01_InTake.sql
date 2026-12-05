-- #1 - Intake
-- Таблиці: RepairCases.
-- Що реалізувати:
-- Додати новий ремонт.
-- Вказати пристрій (device_id), працівника, який прийняв пристрій (intake_employee_id), опис проблеми, дату отримання та пріоритет.
-- Початковий статус — received.
-- Що перевірити:
-- Чи існує пристрій.
-- Чи існує працівник.
-- Чи відповідають значення статусу та пріоритету дозволеним.
-- Результат: новий запис ремонту з отриманим repair_id.



-- BEGIN — починаємо транзакцію.
BEGIN;

-- DECLARE — оголошуємо змінні.

DO $$
DECLARE
    v_device_id INTEGER := 1; -- Приклад device_id
    v_intake_employee_id INTEGER := 4; -- Приклад intake_employee_id
    v_reported_problem TEXT := 'Test problem'; -- Опис проблеми
    v_received_at TIMESTAMP := CURRENT_TIMESTAMP; -- Дата отримання
    v_repair_priority VARCHAR := 'high'; -- Пріоритет ремонту
    v_repair_status VARCHAR := 'received'; -- Початковий статус

    v_repair_id INTEGER; -- Змінна для збереження нового repair_id

BEGIN

-- IF NOT EXISTS — перевіряємо пристрій.
IF NOT EXISTS (SELECT 1 FROM Devices WHERE device_id = v_device_id) THEN
    RAISE EXCEPTION 'Device with ID % does not exist.', v_device_id;
END IF;

-- IF NOT EXISTS — перевіряємо працівника.
IF NOT EXISTS (SELECT 1 FROM Employee WHERE employee_id = v_intake_employee_id) THEN
    RAISE EXCEPTION 'Employee with ID % does not exist.', v_intake_employee_id;
END IF;

-- IF — перевіряємо пріоритет і опис.
IF v_repair_priority IS NULL
OR v_repair_priority NOT IN ('low', 'medium', 'high') THEN
    RAISE EXCEPTION 'Invalid repair priority. Must be one of: low, medium, high.';
END IF;

IF v_repair_status IS NULL
OR v_repair_status NOT IN ('received', 'under review', 'approved', 'being repaired', 'ready', 'declined') THEN
    RAISE EXCEPTION 'Invalid repair status. Must be one of: received, under review, approved, being repaired, ready, declined.';
END IF;

-- INSERT INTO — створюємо ремонт.
INSERT INTO RepairCases
    (device_id, 
    intake_employee_id, 
    reported_problem,
    received_at, 
    repair_status, 
    repair_priority)
VALUES
    (v_device_id, v_intake_employee_id, v_reported_problem, v_received_at, v_repair_status, v_repair_priority)

-- RETURNING — отримуємо ID нового ремонту.
RETURNING repair_id INTO v_repair_id;


-- виводимо повідомлення про створення нового ремонту.
RaISE NOTICE 'New repair case created with ID: %', v_repair_id;

END;
$$;

-- COMMIT — зберігаємо зміни.
COMMIT;
