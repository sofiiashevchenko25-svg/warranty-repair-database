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
    custumer_id INTEGER NOT NULL REFERENCES Customers(customer_id),
    device_type VARCHAR NOT NULL,
    brand VARCHAR,
    model VARCHAR NOT NULL,
    serial_number VARCHAR NOT NULL UNIQUE,
    purchase_date DATE NOT NULL
        CHECK (purchase_date <= CURRENT_DATE),
    warranty_duration INTEGER
        CHECK (warranty_duration > 0)
);

CREATE TABLE Employee(
    employee_id SERIAL PRIMARY KEY,
    first_name VARCHAR NOT NULL,
    last_name VARCHAR NOT NULL,
    employee_role VARCHAR NOT NULL
        CHECK (employee_role in ('inspector', 'technician', 'trainee')),
    email VARCHAR NOT NULL UNIQUE
        CHECK (email ~* '^[A-Z0-9._%+-]+@[A-Z0-9.-]+\.[A-Z]{2,}$')
);

CREATE TABLE RepairCases(
    repair_id SERIAL PRIMARY KEY,
    device_id INTEGER NOT NULL REFERENCES Devices(device_id),
    intake_employee_id INTEGER REFERENCES Employee(employee_id),
    reported_problem TEXT,
    received_at TIMESTAMP NOT NULL
        CHECK(received_at <= CURRENT_TIMESTAMP),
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
        CHECK (quantity > 0)
);