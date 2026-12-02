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