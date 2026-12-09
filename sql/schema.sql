CREATE TABLE Customers (
    customer_id SERIAL PRIMARY KEY,
    first_name VARCHAR NOT NULL,
    last_name VARCHAR NOT NULL,
    phone VARCHAR UNIQUE,
    email VARCHAR NOT NULL UNIQUE
        CHECK (email ~* '^[A-Z0-9._%+-]+@[A-Z0-9.-]+\.[A-Z]{2,}$'),
    date_reg TIMESTAMP DEFAULT CURRENT_TIMESTAMP
);

CREATE TABLE Devices (
    device_id SERIAL PRIMARY KEY,
    customer_id INTEGER NOT NULL REFERENCES Customers(customer_id),
    device_type VARCHAR NOT NULL
        CHECK (device_type IN ('phone', 'laptop', 'tablet', 'headphones')),
    brand VARCHAR,
    model VARCHAR NOT NULL,
    serial_number VARCHAR NOT NULL UNIQUE,
    purchase_date DATE NOT NULL,
    warranty_duration INTEGER
        CHECK (warranty_duration > 0)
);

CREATE TABLE Employee (
    employee_id SERIAL PRIMARY KEY,
    first_name VARCHAR NOT NULL,
    last_name VARCHAR NOT NULL,
    employee_role VARCHAR NOT NULL
        CHECK (employee_role IN ('inspector', 'technician', 'trainee')),
    email VARCHAR NOT NULL UNIQUE
        CHECK (email ~* '^[A-Z0-9._%+-]+@[A-Z0-9.-]+\.[A-Z]{2,}$'),

    CONSTRAINT employee_id_role_unique
        UNIQUE (employee_id, employee_role)

);

CREATE TABLE RepairCases(
    repair_id SERIAL PRIMARY KEY,
    device_id INTEGER NOT NULL REFERENCES Devices(device_id),
    intake_employee_id INTEGER NOT NULL REFERENCES Employee(employee_id),
    reported_problem TEXT,
    received_at TIMESTAMP NOT NULL,
    repair_status VARCHAR NOT NULL  
        CHECK (repair_status IN ('received', 'under review', 'approved', 'being repaired', 'ready','declined')),
    repair_priority VARCHAR NOT NULL
        CHECK (repair_priority IN ('low', 'medium', 'high'))
);

CREATE TABLE Parts (
    part_id SERIAL PRIMARY KEY,
    part_name VARCHAR NOT NULL,
    manufacturer VARCHAR,
    part_number VARCHAR UNIQUE NOT NULL,
    unit_price NUMERIC NOT NULL
        CHECK (unit_price > 0)
);

CREATE TABLE Inventory(
    part_id INTEGER PRIMARY KEY
        REFERENCES Parts(part_id),
    quantity_available INTEGER NOT NULL
        CHECK (quantity_available >= 0),
    quantity_reserved INTEGER NOT NULL DEFAULT 0
        CHECK (quantity_reserved >= 0
        AND quantity_reserved <= quantity_available),
    last_update TIMESTAMP DEFAULT CURRENT_TIMESTAMP
);

CREATE TABLE PartUsage(
    usage_id SERIAL PRIMARY KEY,
    repair_id INTEGER NOT NULL REFERENCES RepairCases(repair_id),
    part_id INTEGER NOT NULL REFERENCES Parts(part_id),
    quantity INTEGER NOT NULL
        CHECK (quantity > 0),
    is_consumed BOOLEAN NOT NULL DEFAULT FALSE   -- FALSE = резерв, TRUE = списано при завершенні роботи
);

CREATE TABLE Diagnoses (
    diagnosis_id SERIAL PRIMARY KEY,
    repair_id INTEGER NOT NULL UNIQUE REFERENCES RepairCases(repair_id),
    technician_id INTEGER NOT NULL,
    employee_role VARCHAR NOT NULL DEFAULT 'technician'
        CHECK (employee_role = 'technician'),
    diagnosis_description TEXT NOT NULL,
    recommended_actions TEXT,
    diagnosis_at TIMESTAMP NOT NULL DEFAULT CURRENT_TIMESTAMP,

    FOREIGN KEY (technician_id, employee_role)
        REFERENCES Employee(employee_id, employee_role)
);

CREATE TABLE Inspections (
    inspection_id SERIAL PRIMARY KEY,
    repair_id INTEGER NOT NULL REFERENCES RepairCases(repair_id),
    inspector_id INTEGER NOT NULL,
    employee_role VARCHAR NOT NULL DEFAULT 'inspector'
        CHECK (employee_role = 'inspector'),
    inspection_date TIMESTAMP NOT NULL,
    passed BOOLEAN NOT NULL,
    inspection_notes TEXT,

    FOREIGN KEY (inspector_id, employee_role)
        REFERENCES Employee(employee_id, employee_role)
);

CREATE TABLE WorkOrderLines(
    work_line_id SERIAL PRIMARY KEY,
    repair_id INTEGER NOT NULL REFERENCES RepairCases(repair_id),
    technician_id INTEGER NOT NULL,
    employee_role VARCHAR NOT NULL DEFAULT 'technician'
        CHECK (employee_role IN ('technician', 'trainee')),
    work_description TEXT,
    started_at TIMESTAMP,
    completed_at TIMESTAMP,
    work_status VARCHAR NOT NULL
        CHECK (work_status IN ('waiting', 'started', 'finished')),

    CHECK (completed_at IS NULL OR (
        started_at IS NOT NULL
        AND completed_at >= started_at)),
    FOREIGN KEY (technician_id, employee_role)
        REFERENCES Employee(employee_id, employee_role)
);

CREATE TABLE WorkApprovals(
    approval_id SERIAL PRIMARY KEY,
    repair_id INTEGER NOT NULL UNIQUE REFERENCES RepairCases(repair_id),
    approved_by_customer BOOLEAN NOT NULL,
    approved_at TIMESTAMP NOT NULL,
    estimated_cost NUMERIC NOT NULL
        CHECK (estimated_cost >= 0),
    customer_comment TEXT
);

CREATE TABLE Returns(
    return_id SERIAL PRIMARY KEY,
    repair_id INTEGER NOT NULL UNIQUE REFERENCES RepairCases(repair_id),
    received_by_customer BOOLEAN NOT NULL DEFAULT FALSE,
    customer_feedback TEXT,
    returned_at TIMESTAMP,

    CHECK (NOT received_by_customer OR returned_at IS NOT NULL)
);