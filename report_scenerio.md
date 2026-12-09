# 5. Сценарії виконання процесу та транзакції
 
## 5.1. Методика демонстрації
 
Кожен етап процесу реалізований окремим SQL-скриптом (01–09) як одна транзакція: `BEGIN`, блок `DO` з перевірками та змінами, `COMMIT`. Якщо перевірка не проходить, `RAISE EXCEPTION` перериває блок, і жодна зміна не зберігається. Кожен сценарій запускається на свіжій базі (`schema.sql` + `data.sql`), тож новий ремонт отримує `repair_id = 6`. Сценарії запускає скрипт запуску в PostgreSQL 18; після кожного кроку він виводить стан ремонту №6 (статус, склад деталі 1, роботи, рядки `PartUsage` з позначкою `is_consumed`, інспекції, погодження, повернення). Це зведення таких запитів:
 
```sql
SELECT repair_id, repair_status FROM RepairCases WHERE repair_id = 6;
SELECT * FROM WorkOrderLines WHERE repair_id = 6 ORDER BY work_line_id;
SELECT part_id, quantity_available, quantity_reserved FROM Inventory WHERE part_id = 1;
SELECT * FROM Inspections WHERE repair_id = 6;
SELECT * FROM Returns WHERE repair_id = 6;
```
 
Доказами є повідомлення `NOTICE` скриптів і результати цих запитів. Перед запуском у копіях скриптів підставлено значення сценарію (`TRUE` у 09, `FALSE` для відмови у 03 і для провальної інспекції у 07); логіку скриптів не змінено. Нижче наведено фактичний вивід запусків; повністю він лежить у `results_pg18/scenario_*.txt`. Пристрій з `device_id = 1` (MacBook Air, куплений 2025-12-21, гарантія 24 місяці) перебуває на гарантії, тому гарантійні правила працюють у всіх сценаріях.
 
## 5.2. Сценарій A: успішний ремонт
 
| Крок | Дія | Очікуваний результат |
|---|---|---|
| 01 Intake | Приймання пристрою 1, працівник 4 | Створено ремонт №6, статус `received`, пріоритет `high` |
| 02 Diagnostic | Діагноз від техніка 1 | Гарантія діє (до 2027-12-21), діагноз збережено, статус `under review` |
| 03 Approval | Клієнт погоджується (`TRUE`) | Вартість примусово `0.00` (гарантійний ремонт безкоштовний), статус `approved`, створено рядок роботи зі статусом `waiting` |
| 04 Reserve | Резерв деталі 1, кількість 1 | `quantity_reserved` для деталі 1 зростає з 0 до 1, створено запис `PartUsage` з `is_consumed = FALSE` |
| 05 Start | Технік 1 починає роботу | Рядок роботи `started`, `started_at` заповнено, статус ремонту `being repaired` |
| 06 Finish | Завершення, використано 1 деталь | Робота `finished`, `completed_at` заповнено, `quantity_available` 8→7, `quantity_reserved` 1→0, у `PartUsage` `is_consumed = TRUE` |
| 07 Inspection | Інспектор 4, `passed = TRUE` | Запис інспекції, статус `ready`, створено `Returns` (`received_by_customer = FALSE`) |
| 09 Return | Клієнт забирає пристрій | `received_by_customer = TRUE`, заповнено `returned_at` і відгук |
 
**Фактичний вивід (`results_pg18/scenario_A_success.txt`):**
 
```text
>>> 01_InTake
NOTICE:  New repair case created with ID: 6
state: status=received | part 1: available=8, reserved=0
        work_lines: - | part_usage: -
        inspections: - | approval: -
        return: -
>>> 02_Diagnostic
NOTICE:  Diagnosis created. ID: 6
NOTICE:  Repair case ID 6 updated to status: under review
NOTICE:  Warranty active: t
state: status=under review | part 1: available=8, reserved=0
        work_lines: - | part_usage: -
        inspections: - | approval: -
        return: -
>>> 03_Approval
NOTICE:  Customer approval recorded. Approval ID: 5
NOTICE:  Repair case ID 6 updated to status: approved
state: status=approved | part 1: available=8, reserved=0
        work_lines: 8:waiting | part_usage: -
        inspections: - | approval: approved=true, cost=0.00
        return: -
>>> 04_Reserve
NOTICE:  Part reserved successfully. Usage ID: 5, Reserved Quantity: 1
NOTICE:  Repair ID: 6, Part ID: 1, New Reserved Quantity: 1
state: status=approved | part 1: available=8, reserved=1
        work_lines: 8:waiting | part_usage: #5(part 1, qty 1, consumed=false)
        inspections: - | approval: approved=true, cost=0.00
        return: -
>>> 05_Start
NOTICE:  Repair work started successfully. Work Line ID: 8, Repair ID: 6, Technician ID: 1
state: status=being repaired | part 1: available=8, reserved=1
        work_lines: 8:started | part_usage: #5(part 1, qty 1, consumed=false)
        inspections: - | approval: approved=true, cost=0.00
        return: -
>>> 06_Finish
NOTICE:  Repair work finished successfully. Work Line ID: 8, Repair ID: 6
state: status=being repaired | part 1: available=7, reserved=0
        work_lines: 8:finished | part_usage: #5(part 1, qty 1, consumed=true)
        inspections: - | approval: approved=true, cost=0.00
        return: -
>>> 07_Inspection
NOTICE:  Inspection recorded successfully.
NOTICE:  Inspection ID: 5, Repair ID: 6, Passed: t
NOTICE:  Repair status: ready
NOTICE:  Return record created. Return ID: 4
state: status=ready | part 1: available=7, reserved=0
        work_lines: 8:finished | part_usage: #5(part 1, qty 1, consumed=true)
        inspections: #5:passed | approval: approved=true, cost=0.00
        return: received=false
>>> 09_Return (клієнт забирає)
NOTICE:  Device successfully returned to customer.
NOTICE:  Repair ID: 6, Return ID: 4
state: status=ready | part 1: available=7, reserved=0
        work_lines: 8:finished | part_usage: #5(part 1, qty 1, consumed=true)
        inspections: #5:passed | approval: approved=true, cost=0.00
        return: received=true
```
 
Результат: повний ланцюжок виконано, і в кожній таблиці є слід відповідного етапу. Резерв і фактичне використання розділені: резервування відбувається в кроці 04, списання зі складу в кроці 06.
 
## 5.3. Сценарій B: невдала інспекція та повторний ремонт
 
Кроки 01–06 збігаються зі сценарієм A.
 
| Крок | Дія | Очікуваний результат |
|---|---|---|
| 07 Inspection | `passed = FALSE`, причину вказано | Запис інспекції з `passed = FALSE`, статус лишається `being repaired`, запис у `Returns` не створюється |
| 08 Rework | Новий рядок роботи для техніка 1 | Новий рядок `waiting` з описом «Rework required. Inspection issue: …», історія першої роботи не змінена |
| 05 Start | Початок повторної роботи | Новий рядок `started` |
| 06 Finish | Завершення повторної роботи (робота №9) | Новий рядок `finished`; склад не змінюється, бо деталь, списану в першій роботі, вдруге не списано |
| 07 Inspection | `passed = TRUE` | Статус `ready`, створено `Returns` |
| 09 Return | Клієнт забирає пристрій | `received_by_customer = TRUE` |
 
**Фактичний вивід (`results_pg18/scenario_B_rework.txt`):**
 
```text
>>> 01_InTake
NOTICE:  New repair case created with ID: 6
state: status=received | part 1: available=8, reserved=0
        work_lines: - | part_usage: -
        inspections: - | approval: -
        return: -
>>> 02_Diagnostic
NOTICE:  Diagnosis created. ID: 6
NOTICE:  Repair case ID 6 updated to status: under review
NOTICE:  Warranty active: t
state: status=under review | part 1: available=8, reserved=0
        work_lines: - | part_usage: -
        inspections: - | approval: -
        return: -
>>> 03_Approval
NOTICE:  Customer approval recorded. Approval ID: 5
NOTICE:  Repair case ID 6 updated to status: approved
state: status=approved | part 1: available=8, reserved=0
        work_lines: 8:waiting | part_usage: -
        inspections: - | approval: approved=true, cost=0.00
        return: -
>>> 04_Reserve
NOTICE:  Part reserved successfully. Usage ID: 5, Reserved Quantity: 1
NOTICE:  Repair ID: 6, Part ID: 1, New Reserved Quantity: 1
state: status=approved | part 1: available=8, reserved=1
        work_lines: 8:waiting | part_usage: #5(part 1, qty 1, consumed=false)
        inspections: - | approval: approved=true, cost=0.00
        return: -
>>> 05_Start
NOTICE:  Repair work started successfully. Work Line ID: 8, Repair ID: 6, Technician ID: 1
state: status=being repaired | part 1: available=8, reserved=1
        work_lines: 8:started | part_usage: #5(part 1, qty 1, consumed=false)
        inspections: - | approval: approved=true, cost=0.00
        return: -
>>> 06_Finish
NOTICE:  Repair work finished successfully. Work Line ID: 8, Repair ID: 6
state: status=being repaired | part 1: available=7, reserved=0
        work_lines: 8:finished | part_usage: #5(part 1, qty 1, consumed=true)
        inspections: - | approval: approved=true, cost=0.00
        return: -
>>> 07_Inspection (FAILED)
NOTICE:  Inspection recorded successfully.
NOTICE:  Inspection ID: 5, Repair ID: 6, Passed: f
NOTICE:  Repair status: being repaired
NOTICE:  Inspection failed. Repair sent for rework.
state: status=being repaired | part 1: available=7, reserved=0
        work_lines: 8:finished | part_usage: #5(part 1, qty 1, consumed=true)
        inspections: #5:failed | approval: approved=true, cost=0.00
        return: -
>>> 08_Rework
NOTICE:  Rework task created successfully.
NOTICE:  Repair ID: 6, Work Line ID: 9, Technician ID: 1
NOTICE:  Work status: waiting.
NOTICE:  Rework description: Rework required. Inspection issue: Fan still noisy
state: status=being repaired | part 1: available=7, reserved=0
        work_lines: 8:finished, 9:waiting | part_usage: #5(part 1, qty 1, consumed=true)
        inspections: #5:failed | approval: approved=true, cost=0.00
        return: -
>>> 05_Start
NOTICE:  Repair work started successfully. Work Line ID: 9, Repair ID: 6, Technician ID: 1
state: status=being repaired | part 1: available=7, reserved=0
        work_lines: 8:finished, 9:started | part_usage: #5(part 1, qty 1, consumed=true)
        inspections: #5:failed | approval: approved=true, cost=0.00
        return: -
>>> 06_Finish
NOTICE:  Repair work finished successfully. Work Line ID: 9, Repair ID: 6
state: status=being repaired | part 1: available=7, reserved=0
        work_lines: 8:finished, 9:finished | part_usage: #5(part 1, qty 1, consumed=true)
        inspections: #5:failed | approval: approved=true, cost=0.00
        return: -
>>> 07_Inspection
NOTICE:  Inspection recorded successfully.
NOTICE:  Inspection ID: 6, Repair ID: 6, Passed: t
NOTICE:  Repair status: ready
NOTICE:  Return record created. Return ID: 4
state: status=ready | part 1: available=7, reserved=0
        work_lines: 8:finished, 9:finished | part_usage: #5(part 1, qty 1, consumed=true)
        inspections: #5:failed, #6:passed | approval: approved=true, cost=0.00
        return: received=false
>>> 09_Return (клієнт забирає)
NOTICE:  Device successfully returned to customer.
NOTICE:  Repair ID: 6, Return ID: 4
state: status=ready | part 1: available=7, reserved=0
        work_lines: 8:finished, 9:finished | part_usage: #5(part 1, qty 1, consumed=true)
        inspections: #5:failed, #6:passed | approval: approved=true, cost=0.00
        return: received=true
```
 
Результат: перша спроба залишається в історії, а повторна фіксується окремим рядком. Скрипт 07 не дозволяє нову інспекцію, доки не завершено нову роботу після попередньої.
 
## 5.4. Сценарій C: відмова клієнта
 
| Крок | Дія | Очікуваний результат |
|---|---|---|
| 01 Intake | Приймання | Ремонт №6, `received` |
| 02 Diagnostic | Діагностика | `under review` |
| 03 Approval | `v_approved_by_customer = FALSE` | Статус `declined`, створено `Returns` (`received_by_customer = FALSE`), рядок роботи не створюється, резервування не запускається |
| 09 Return | Фіксація отримання | `received_by_customer = TRUE`, `returned_at` заповнено |
 
**Фактичний вивід (`results_pg18/scenario_C_declined.txt`):**
 
```text
>>> 01_InTake
NOTICE:  New repair case created with ID: 6
state: status=received | part 1: available=8, reserved=0
        work_lines: - | part_usage: -
        inspections: - | approval: -
        return: -
>>> 02_Diagnostic
NOTICE:  Diagnosis created. ID: 6
NOTICE:  Repair case ID 6 updated to status: under review
NOTICE:  Warranty active: t
state: status=under review | part 1: available=8, reserved=0
        work_lines: - | part_usage: -
        inspections: - | approval: -
        return: -
>>> 03_Approval (FALSE — відмова)
NOTICE:  Customer approval recorded. Approval ID: 5
NOTICE:  Repair case ID 6 updated to status: declined
NOTICE:  Return record created. Return ID: 4
state: status=declined | part 1: available=8, reserved=0
        work_lines: - | part_usage: -
        inspections: - | approval: approved=false, cost=0.00
        return: received=false
>>> 04_Reserve
ERROR:  Cannot reserve parts for repair with status declined.
state: status=declined | part 1: available=8, reserved=0
        work_lines: - | part_usage: -
        inspections: - | approval: approved=false, cost=0.00
        return: received=false
>>> 09_Return (клієнт забирає)
NOTICE:  Device successfully returned to customer.
NOTICE:  Repair ID: 6, Return ID: 4
state: status=declined | part 1: available=8, reserved=0
        work_lines: - | part_usage: -
        inspections: - | approval: approved=false, cost=0.00
        return: received=true
```
 
Спроба кроку 04 для відхиленого ремонту завершується помилкою «Cannot reserve parts for repair with status declined», транзакцію відкочено, таблиці лишаються без змін.
 
## 5.5. Транзакція та відкат
 
**Чому одна транзакція.** Резервування (скрипт 04) складається з двох змін: збільшення `Inventory.quantity_reserved` і додавання запису в `PartUsage`. Якщо збережеться лише одна, склад і облік використання розійдуться: деталь «зарезервована», але ні за яким ремонтом, або навпаки. Тому обидві зміни мають пройти разом або не пройти зовсім.
 
**Успішний коміт.** Сценарій A, крок 04 (стан до і після: розділ 5.2).
 
**Відкат 1: порушено бізнес-правило.** Для ремонту 6 у статусі `approved` запускаємо 04 з `v_part_id := 3` (на складі 5 шт., усі 5 зарезервовано, вільних 0). Скрипт зупиняється з помилкою «Not enough available quantity to reserve. Available: 0, Requested: 1», транзакція завершується `ROLLBACK`.
 
| | `Inventory` (деталь 3): available / reserved | `PartUsage` для ремонту 6 |
|---|---|---|
| До | 5 / 5 | 0 рядків |
| Після | 5 / 5 | 0 рядків |
 
**Фактичний вивід (`results_pg18/rollback_demo.txt`):**
 
```text
BEFORE: Inventory, part 3: available=5, reserved=5 | PartUsage rows for repair 6: 0
BEGIN
ERROR:  Not enough available quantity to reserve. Available: 0, Requested: 1
ROLLBACK
AFTER:  Inventory, part 3: available=5, reserved=5 | PartUsage rows for repair 6: 0
```
 
**Відкат 2: помилка після першої зміни.**
 
```sql
BEGIN;
UPDATE Inventory SET quantity_reserved = quantity_reserved + 1 WHERE part_id = 1;
SELECT part_id, quantity_reserved FROM Inventory WHERE part_id = 1; -- всередині транзакції вже +1
INSERT INTO PartUsage (repair_id, part_id, quantity) VALUES (6, 1, 0); -- порушує CHECK (quantity > 0)
ROLLBACK;
SELECT part_id, quantity_reserved FROM Inventory WHERE part_id = 1;
```
 
Перший `UPDATE` виконується успішно, а `INSERT` порушує обмеження `partusage_quantity_check`. Після `ROLLBACK` значення `quantity_reserved` повертається до початкового: 0 → 1 → 0. Рядок, що порушив обмеження, мав quantity = 0.
 
**Фактичний вивід (`results_pg18/rollback_demo.txt`):**
 
```text
BEFORE: part 1 quantity_reserved = 0
BEGIN
UPDATE 1
inside the transaction (after UPDATE): quantity_reserved = 1
ERROR:  new row for relation "partusage" violates check constraint "partusage_quantity_check"
DETAIL:  Failing row contains (5, 6, 1, 0, f).
ROLLBACK
AFTER:  part 1 quantity_reserved = 0 | PartUsage rows for repair 6: 0
```
 
Висновок: невдала операція не залишає часткових змін. Відтворюваний SQL-файл із тим самим принципом (транзакція з помилкою → `ROLLBACK`, успішна → `COMMIT`, стан до і після) — `03_transaction_demo.sql`, вивід — `results_pg18/transaction_demo.txt`.
 
## 5.6. Конкурентний доступ
 
Підготовка: `UPDATE Inventory SET quantity_reserved = quantity_available - 1 WHERE part_id = 1;`, тобто лишається 1 вільна одиниця. Є два погоджені ремонти (T1 резервує для ремонту 6, T2 для ремонту 7). Нижче — схема послідовності дій двох сесій; її також виконано у двох одночасних сесіях (`results_pg18/concurrency_T1.txt`, `concurrency_T2.txt`): T2 чекала близько двох секунд, доки T1 зробить `COMMIT`, потім побачила 0 вільних деталей і відкотилася, фінальний стан — available = 1, reserved = 1.
 
| Час | T1 | T2 |
|---|---|---|
| 1 | `BEGIN`, `SELECT … FROM Inventory WHERE part_id = 1 FOR UPDATE`: отримує блокування, вільно 1 | |
| 2 | | `BEGIN`, той самий `SELECT … FOR UPDATE`: **чекає** |
| 3 | Перевірка 1 ≤ 1 пройдена, `UPDATE Inventory`, `INSERT INTO PartUsage`, `COMMIT` | |
| 4 | | Блокування знято, читає актуальні значення: вільно 0, помилка «Not enough available quantity», відкат |
 
Результат: деталь резервується лише за одним ремонтом. Захищений інваріант: не можна зарезервувати більше, ніж є на складі. Механізм: блокування рядка `FOR UPDATE` у скрипті 04. Додатково діє обмеження `CHECK (quantity_reserved <= quantity_available)` у таблиці `Inventory` як остання лінія захисту.
 
## 5.7. Спостереження та обмеження
 
- Скрипт 09 фіксує повернення у `Returns`, але статус `RepairCases` після повернення не змінює.
- Виправлено (09.12): раніше повторний запуск 06 після доопрацювання знову проходив по всіх записах `PartUsage` ремонту і вдруге зменшував склад і резерв (7 / 1 → 6 / 0). Тепер у `PartUsage` є позначка `is_consumed`: 06 обробляє лише активні резерви й позначає їх як списані, тож у сценарії B після повторного завершення склад лишається 7 / 0.
- Фактичну кількість у 06 задано за `part_id` (а не за `usage_id`), а робота знаходиться автоматично, тому сценарії проходять на чистій базі без ручної заміни ідентифікаторів. Якщо зарезервована деталь не знадобилася, резерв знімається, а рядок `PartUsage` видаляється.
 