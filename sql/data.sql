INSERT INTO Customers
    (first_name, last_name, phone, email, date_reg)
VALUES
    ('Anna', 'Koval', '+380501234567',
     'anna.koval@example.com', '2026-12-01 10:15'),
    ('Maksym', 'Shevchenko', '+380501234568',
     'maksym@example.com', DEFAULT),
    ('Iryna', 'Melnyk', NULL,'iryna@example.com', DEFAULT),
    ('Maria', 'Shevchuk-Karpenko', NULL, 'maria@example.com', '2026-11-11 14:30');


INSERT INTO Devices
    (customer_id, device_type, brand, model, serial_number, purchase_date, warranty_duration)
VALUES
    (2, 'laptop', 'Apple', 'Apple MacBook Air', 'H9K4M2X7Q1', '2025-12-21', 24),
    (4, 'phone', 'Samsung', 'Samsung Galaxy S26 Ultra', 'R58X304K92P', '2025-12-21', 6),
    (3, 'headphones', 'Apple', 'AirPods Pro 3 (MTJV3UA/A)', 'G2R9T5Y8J4', '2024-05-16', 12),
    (3, 'tablet', 'Apple', 'iPad Pro 11 M5 (MVV83UA/A)', 'C4V8N1Q6W3', '2026-06-18', NULL),
    (1, 'laptop', NULL, 'Acer Nitro', 'R52X408B73K', '2026-12-02', NULL);

INSERT INTO Employee
    (first_name, last_name, employee_role, email)
VALUES
    ('Mykola', 'Dotsenko', 'technician', 'mykola@example.com'),
    ('Lecya', 'Us', 'technician', 'lecya@example.com'),
    ('Oksana', 'Homenko', 'technician', 'oksana@example.com'),
    ('Kyrylo', 'Voichenko', 'inspector','kyrylo@example.com'),
    ('Ada', 'Lisova', 'inspector', 'ada@example.com'),
    ('Taras', 'Markevych', 'trainee', 'taras@example.com');


INSERT INTO RepairCases
    (device_id, intake_employee_id, reported_problem,
     received_at, repair_status, repair_priority)
VALUES
    (1, 4, 'Laptop overheats and shuts down during intensive tasks', 
    '2026-11-28 09:30', 'being repaired', 'high'),
    (2, 5, 'Phone battery drains unusually fast', '2026-11-29 11:15', 'declined', 'medium'),
    (3, 4, 'Left earbud produces distorted sound', '2026-11-30 14:20', 'under review', 'medium'),
    (4, 1, 'Tablet screen occasionally stops responding', '2026-12-01 10:00', 'received', 'low'),
    (5, 5, 'Laptop does not turn on', '2026-12-02 08:45', 'approved', 'high');

INSERT INTO Parts
    (part_name, manufacturer, part_number, unit_price)
VALUES
    ('MacBook Air Cooling Fan', 'Apple', 'APL-FAN-001', 45.00),
    ('Laptop Battery', 'Samsung', 'SAM-BAT-002', 65.00),
    ('AirPods Pro Speaker Module', 'Apple', 'APL-SPK-003', 35.00),
    ('iPad Pro Touchscreen', 'Apple', 'APL-SCR-004', 180.00),
    ('Laptop Power Supply', 'Acer', 'ACR-PSU-005', 55.00);

INSERT INTO Inventory
    (part_id, quantity_available, quantity_reserved, last_update)
VALUES
    (1, 8, 1, '2026-12-02 09:00'),
    (2, 12, DEFAULT, DEFAULT),
    (3, 5, 5, '2026-12-02 09:00'),
    (4, 0, DEFAULT, DEFAULT),
    (5, 10, 2, DEFAULT);



INSERT INTO Diagnoses
    (repair_id, technician_id, employee_role,
     diagnosis_description, recommended_actions, diagnosis_at)
VALUES
    (1, 1, 'technician', 'Cooling system is clogged with dust. Fan operates intermittently.',
     'Clean cooling system and replace cooling fan.', '2026-11-28 11:00'),
    (2, 2, 'technician', 'Battery health is significantly degraded.',
     'Replace battery and perform battery calibration.', '2026-11-29 13:30'),
    (3, 3, 'technician','Left earbud speaker module has internal damage.',
     NULL, DEFAULT),
    (4, 1, 'technician', 'Touchscreen controller may be malfunctioning.',
     'Perform additional hardware diagnostics.', DEFAULT),
    (5, 2, 'technician', 'Power supply circuit appears to be damaged.',
     'Inspect and replace damaged power supply components.','2026-12-02 10:15');

INSERT INTO WorkApprovals
    (repair_id, approved_by_customer, approved_at,
     estimated_cost, customer_comment)
VALUES
    (1, TRUE, '2026-11-28 12:00', 85.00, 'Approved. Please proceed with the repair.'),
    (2, FALSE, '2026-11-29 15:00', 65.00, 'Customer declined the proposed repair.'),
    (5, TRUE, '2026-12-02 11:00', 0.00, NULL);

INSERT INTO WorkOrderLines
    (repair_id, technician_id, employee_role,
     work_description, started_at, completed_at, work_status)
VALUES
    (1, 1, 'technician', 'Initial inspection and cooling system cleaning.',
     '2026-11-28 13:00', '2026-11-28 14:30', 'finished'),
    (1, 2, 'technician',  'Replacement of cooling fan.',
     '2026-11-29 09:00', NULL, 'started'),
    (1, 6, 'trainee', 'Assisted with device disassembly and component cleaning.',
     '2026-11-29 09:15', '2026-11-29 10:00', 'finished'),
    (5, 3, 'technician','Initial inspection of the power supply circuit.',
     DEFAULT, NULL, 'started'),
    (3, 1, 'technician', 'Preliminary examination of the audio module.',
     '2026-12-01 15:00', '2026-12-01 15:45', 'finished'),
    (3, 3, 'technician','Replace the damaged speaker module',NULL, NULL, 'waiting'),
    (4, 6, 'trainee','Prepare the device for touchscreen repair', NULL, NULL, 'waiting');

INSERT INTO PartUsage
    (repair_id, part_id, quantity)
VALUES
    (1, 1, 1),
    (2, 2, 1),
    (3, 3, 2),
    (5, 5, 1);

INSERT INTO Inspections
    (repair_id, inspector_id, employee_role,
     inspection_date, passed, inspection_notes)
VALUES
    (1, 4, 'inspector','2026-11-30 14:00', TRUE, 'All replaced components are functioning correctly.'),
    (1, 5, 'inspector','2026-12-01 10:30', TRUE, NULL),
    (3, 4, 'inspector', '2026-12-01 12:00', FALSE, 'Audio quality does not meet the required standards.'),
    (5, 5, 'inspector','2026-12-02 12:00', TRUE, 'Power supply repair passed the final inspection.');

INSERT INTO Returns
    (repair_id, received_by_customer, customer_feedback, returned_at)
VALUES
    (1, TRUE, 'Device works perfectly. Thank you!', '2026-12-02 15:30'),
    (2, TRUE, 'Repair was declined. Device returned without repair.', '2026-11-30 11:00'),
    (3, FALSE, NULL, NULL),
    (5, FALSE, NULL, NULL);