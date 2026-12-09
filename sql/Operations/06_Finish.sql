-- 6. Завершення ремонту
-- Таблиці: WorkOrderLines, PartUsage, Inventory.
-- Що реалізувати:
-- Зафіксувати час завершення роботи.
-- Записати, що саме зробив технік.
-- Зафіксувати фактично використані деталі.
-- Скоригувати резервування відповідно до фактичного використання.
-- Тут важливо не плутати зарезервовані деталі з фактично використаними: резервування відбувається раніше, а використання підтверджується після виконання роботи.
-- Результат: робота позначена як завершена, використання деталей зафіксоване.

BEGIN;

DO $$
DECLARE
    v_repair_id INTEGER := 6; -- Приклад repair_id
    v_work_line_id INTEGER := NULL; -- NULL = взяти розпочату роботу цього ремонту автоматично
    v_work_description TEXT := 'Test work description'; -- Опис виконаної роботи
    

    v_work_status VARCHAR;
    v_available_quantity INTEGER;
    v_reserved_quantity INTEGER;

    v_usage RECORD; -- для збереження результатів SELECT з PartUsage
    
    --quantity_used
    v_actual_usage JSONB := '{"1": 1}'::JSONB;   -- ключ = part_id, значення = фактично використана кількість
    v_actual_used_quantity INTEGER;
    v_actual_text TEXT; 
    v_usage_summary TEXT := '';


BEGIN
-- Якщо робота не вказана, беремо розпочату роботу цього ремонту
    IF v_work_line_id IS NULL THEN
        SELECT work_line_id INTO v_work_line_id
        FROM WorkOrderLines
        WHERE repair_id = v_repair_id AND work_status = 'started'
        ORDER BY started_at DESC
        LIMIT 1;
    END IF;

--Check if work record exists and has status 'started'
    SELECT work_status
    INTO v_work_status
    FROM WorkOrderLines
    WHERE work_line_id = v_work_line_id AND repair_id = v_repair_id
    FOR UPDATE;

    IF NOT FOUND THEN
        RAISE EXCEPTION 'Work order line with ID % for repair case ID % not found.', v_work_line_id, v_repair_id;
    END IF;

    IF v_work_status <> 'started' THEN
        RAISE EXCEPTION 'Work order line with ID % for repair case ID % is not in started status. Current status: %', v_work_line_id, v_repair_id, v_work_status;
    END IF;

-- Find reserved parts for the repair case


    FOR v_usage IN
        SELECT pu.usage_id, pu.part_id, pu.quantity,p.part_name
        FROM PartUsage pu
        JOIN Parts p 
        ON p.part_id = pu.part_id
        WHERE pu.repair_id = v_repair_id
          AND NOT pu.is_consumed   -- лише активні резерви: уже списані деталі не списуємо вдруге
        ORDER BY pu.part_id, pu.usage_id
        FOR UPDATE OF pu

    LOOP

       -- Get the actual used quantity 
        v_actual_text := v_actual_usage ->> v_usage.part_id::TEXT;
        IF v_actual_text IS NULL OR v_actual_text !~ '^[0-9]+$' THEN
            RAISE EXCEPTION 'Actual used quantity for part_id % is missing or invalid.', v_usage.part_id;
        END IF;

        v_actual_used_quantity := v_actual_text::INTEGER;

        IF v_actual_used_quantity > v_usage.quantity THEN
            RAISE EXCEPTION 'Actual used quantity for usage_id % exceeds reserved quantity.', v_usage.usage_id;
        END IF;

      
         
          -- Get available and reserved quantities from Inventory
        SELECT quantity_available, quantity_reserved
        INTO v_available_quantity, v_reserved_quantity
        FROM Inventory
        WHERE part_id = v_usage.part_id
        FOR UPDATE;


        IF NOT FOUND THEN
            RAISE EXCEPTION 'Part with ID % does not exist in Inventory.', v_usage.part_id;
        END IF;

          IF v_reserved_quantity < v_usage.quantity THEN
            RAISE EXCEPTION 'Reserved quantity for usage_id % is less than the reserved quantity in PartUsage.', v_usage.usage_id;
        END IF;


        -- Update Inventory
        UPDATE Inventory
        SET quantity_reserved = quantity_reserved - v_usage.quantity,
            quantity_available = quantity_available - v_actual_used_quantity,
            last_update = CURRENT_TIMESTAMP
        WHERE part_id = v_usage.part_id;

            -- Save actual parts usage
        v_usage_summary := v_usage_summary ||
            E'\nPart ID ' || v_usage.part_id ||
            ': reserved ' || v_usage.quantity ||
            ', used ' || v_actual_used_quantity;

        -- Save actual parts usage
        IF v_actual_used_quantity = 0 THEN
            -- деталь не знадобилася: резерв знято, рядок резерву видаляємо
            DELETE FROM PartUsage WHERE usage_id = v_usage.usage_id;
        ELSE
            UPDATE PartUsage
            SET quantity = v_actual_used_quantity,
                is_consumed = TRUE
            WHERE usage_id = v_usage.usage_id;
        END IF;
      
    END LOOP;

   UPDATE WorkOrderLines
    SET work_status = 'finished',
        completed_at = CURRENT_TIMESTAMP,
        work_description = v_work_description ||
            CASE
                WHEN v_usage_summary <> ''
                THEN E'\nActual parts usage:' || v_usage_summary
                ELSE E'\nNo parts used.'
            END
    WHERE work_line_id = v_work_line_id;

    RAISE NOTICE 'Repair work finished successfully. Work Line ID: %, Repair ID: %', v_work_line_id, v_repair_id;
END;
$$;

COMMIT;








