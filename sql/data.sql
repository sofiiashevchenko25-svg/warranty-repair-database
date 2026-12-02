INSERT INTO Customers
    (first_name, last_name, phone, email, date_reg)
VALUES
    ('Anna', 'Koval', '+380501234567',
     'anna.koval@example.com', '2026-12-01 10:15'),
    ('Maksym', 'Shevchenko', '+380501234568',
     'maksym@example.com'),
    ('Iryna', 'Melnyk', NULL,'iryna@example.com'),
    ('Maria', 'Shevchuk-Karpenko', NULL, 'maria@example.com', '2026-11-11 14:30');


INSERT INTO Devices
    (customer_id, device_type, brand, model, serial_number, purchase_date, warranty_duration)
VALUES
    (2, 'laptop', 'Apple', 'Apple MacBook Air', 'H9K4M2X7Q1', '2025-12-21', 24),
    (4, 'phone', 'Samsung', 'Samsung Galaxy S26 Ultra', 'R58X304K92P', '2025-12-21', 6),
    (3, 'headphones', 'Apple', 'AirPods Pro 3 (MTJV3UA/A)', 'G2R9T5Y8J4', '2024-05-16', 12),
    (3, 'laptop', 'Apple', 'iPad Pro 11 M5 (MVV83UA/A)', 'C4V8N1Q6W3', '2026-06-18', NULL),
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
    ()
VALUES
    ();
