-- 4. Резервування запчастин
-- Таблиці: Inventory, PartUsage.
-- Це одна з найважливіших операцій, бо тут потрібно врахувати конкурентний доступ.
-- Що реалізувати:
-- Почати транзакцію.
-- Заблокувати потрібний запис Inventory.
-- Перевірити, чи достатньо деталей.
-- Якщо деталей вистачає — зарезервувати потрібну кількість.
-- Зберегти зв'язок між ремонтом і деталями в PartUsage.
-- Оновити last_update.
-- Завершити транзакцію.
-- Якщо деталей недостатньо — не можна залишати часткове резервування.
-- Особливо важливо: два користувачі не повинні одночасно зарезервувати одну й ту саму останню деталь. Для цього використовується блокування рядка, наприклад SELECT ... FOR UPDATE.
-- Результат: деталі зарезервовані за конкретним ремонтом або операція не виконана.

BEGIN;

-- Declare — оголошуємо змінні.
DO $$
DECLARE
-- reserve part for repair_id
    v_repair_id INTEGER := 6; -- Приклад repair_id
    v_part_id INTEGER := 1; -- Приклад part_id
    v_quantity_to_reserve INTEGER := 1; -- Кількість для резервування

-- Variables
    v_available_quantity INTEGER;
    v_reserved_quantity INTEGER;
    v_free_quantity INTEGER;
    v_repair_status VARCHAR;
    V_usage_id INTEGER; -- змінна для виведення usage_id після вставки в PartUsage

BEGIN


SELECT repair_status
INTO v_repair_status
FROM RepairCases 
WHERE repair_id = v_repair_id
FOR UPDATE;

IF NOT FOUND THEN
    RAISE EXCEPTION 'Repair case ID % does not exist.', v_repair_id;
END IF;


IF v_repair_status NOT IN ('approved', 'being repaired') THEN
    RAISE EXCEPTION
        'Cannot reserve parts for repair with status %.',
        v_repair_status;
END IF;


--Check approval exists for the repair case
IF NOT EXISTS (SELECT 1 FROM WorkApprovals WHERE repair_id = v_repair_id AND approved_by_customer = TRUE) THEN
        RAISE EXCEPTION 'Approval does not exist for repair case ID %.', v_repair_id;
    END IF;

-- Check if the part is already reserved for this repair case.
IF EXISTS (
    SELECT 1
    FROM PartUsage
    WHERE repair_id = v_repair_id
      AND part_id = v_part_id
      AND NOT is_consumed   -- активний резерв; уже списані деталі не заважають новому резерву
) THEN
    RAISE EXCEPTION
        'Part ID % is already reserved for repair case ID %.',
        v_part_id, v_repair_id;
END IF;
--Block the Inventory record 

SELECT quantity_available, quantity_reserved
INTO v_available_quantity, v_reserved_quantity
FROM Inventory
WHERE part_id = v_part_id
FOR UPDATE;

-- Check if the part exists in Inventory
IF NOT FOUND THEN
    RAISE EXCEPTION 'Part with ID % does not exist in Inventory.', v_part_id;
END IF;

-- Calculate free quantity
v_free_quantity := v_available_quantity - v_reserved_quantity;

--check if there is enough available quantity to reserve
--update Inventory to reserve the parts

IF v_quantity_to_reserve <= 0 THEN
    RAISE EXCEPTION 'Quantity to reserve must be greater than zero.';
END IF;

IF v_quantity_to_reserve > v_free_quantity THEN
    RAISE EXCEPTION 'Not enough available quantity to reserve. Available: %, Requested: %', v_free_quantity, v_quantity_to_reserve;
END IF;


UPDATE Inventory
SET quantity_reserved = quantity_reserved + v_quantity_to_reserve,
    last_update = CURRENT_TIMESTAMP
WHERE part_id = v_part_id;


--Insert into PartUsage to link the repair and the part
INSERT INTO PartUsage (repair_id, part_id, quantity)
VALUES (v_repair_id, v_part_id, v_quantity_to_reserve)
RETURNING usage_id INTO V_usage_id;

-- Show results

RAISE NOTICE 'Part reserved successfully. Usage ID: %, Reserved Quantity: %', V_usage_id, v_quantity_to_reserve;
RAISE NOTICE 'Repair ID: %, Part ID: %, New Reserved Quantity: %', v_repair_id, v_part_id, v_reserved_quantity + v_quantity_to_reserve;

--Commit

END;
$$;

COMMIT;







