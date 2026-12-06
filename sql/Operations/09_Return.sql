-- 9. Повернення пристрою
-- Таблиці: Returns, RepairCases.
-- Що реалізувати:
-- Для готового ремонту створити запис у Returns, якщо його ще немає.
-- Спочатку встановити received_by_customer = false.
-- Коли клієнт забирає пристрій — оновити запис.
-- Встановити received_by_customer = true, записати returned_at і відгук, якщо він є.
-- Для відхиленого ремонту також потрібно забезпечити повернення пристрою, але без виконання ремонту.
-- Результат: у базі є інформація, чи отримав клієнт пристрій назад.



BEGIN;

DO $$
DECLARE
    v_repair_id INTEGER := 6;
    v_customer_received BOOLEAN := FALSE;
    v_customer_feedback TEXT := 'test';

    v_repair_status VARCHAR;
    v_return_id INTEGER;
    v_received_by_customer BOOLEAN;

BEGIN

    SELECT repair_status
    INTO v_repair_status
    FROM RepairCases
    WHERE repair_id = v_repair_id
    FOR UPDATE;

    IF NOT FOUND THEN
    RAISE EXCEPTION 'Repair case with ID % does not exist.', v_repair_id;
    END IF;

     IF v_repair_status NOT IN ('ready', 'declined') THEN
        RAISE EXCEPTION 'Repair case with ID % is not ready for return. Current status: %',
    v_repair_id, v_repair_status;
    END IF;


    IF NOT EXISTS (
        SELECT 1
        FROM Returns
        WHERE repair_id = v_repair_id
    )  THEN
        INSERT INTO Returns(
            repair_id,
            received_by_customer

        )
        VALUES (
            v_repair_id,
            FALSE
        )
        RETURNING return_id INTO v_return_id;
    END IF;

    SELECT return_id, received_by_customer
    INTO v_return_id, v_received_by_customer
    FROM Returns
    WHERE repair_id = v_repair_id
    FOR UPDATE;

    IF NOT FOUND THEN
    RAISE EXCEPTION 'Return record for repair ID % not found.',
        v_repair_id;
    END IF;

    IF v_received_by_customer THEN
    RAISE EXCEPTION 'Device for repair ID % has already been returned to the customer.',
        v_repair_id;
    END IF;

    IF v_customer_received THEN
        UPDATE Returns
        SET received_by_customer = TRUE,
            returned_at = CURRENT_TIMESTAMP,
            customer_feedback = v_customer_feedback
        WHERE repair_id = v_repair_id;
    END IF; 

-- Show results
IF v_customer_received THEN
    RAISE NOTICE 'Device successfully returned to customer.';
ELSE
    RAISE NOTICE 'Device is waiting for customer pickup.';
END IF;

RAISE NOTICE 'Repair ID: %, Return ID: %',
    v_repair_id, v_return_id;

END;
$$;

COMMIT;







