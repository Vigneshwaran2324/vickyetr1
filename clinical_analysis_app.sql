-- 1. Create and Select Database Schema

CREATE DATABASE app_clinical;  
USE app_clinical;


DROP TABLE IF EXISTS departments;
CREATE TABLE IF NOT EXISTS departments (
    department_id INT AUTO_INCREMENT PRIMARY KEY,
    department_name VARCHAR(100) NOT NULL,
    department_type VARCHAR(50),
    is_active TINYINT(1) DEFAULT 1
);

DROP TABLE IF EXISTS staff;
CREATE TABLE IF NOT EXISTS staff (
    staff_id INT AUTO_INCREMENT PRIMARY KEY,
    staff_code VARCHAR(20) UNIQUE NOT NULL,
    full_name VARCHAR(100) NOT NULL,
    role VARCHAR(50),
    designation VARCHAR(50),
    department_id INT,
    phone VARCHAR(20),
    email VARCHAR(100),
    license_number VARCHAR(50),
    status VARCHAR(20),
    date_joined DATE,
    username VARCHAR(50),
    FOREIGN KEY (department_id) REFERENCES departments(department_id) ON DELETE SET NULL
);

DROP TABLE IF EXISTS patients;
CREATE TABLE IF NOT EXISTS patients (
    patient_id INT AUTO_INCREMENT PRIMARY KEY,
    patient_code VARCHAR(20) UNIQUE NOT NULL,
    full_name VARCHAR(100) NOT NULL,
    date_of_birth DATE,
    gender VARCHAR(10),
    phone VARCHAR(20),
    email VARCHAR(100),
    national_id VARCHAR(50),
    address TEXT,
    city VARCHAR(50),
    blood_group VARCHAR(5),
    weight_kg DECIMAL(5,2),
    height_cm DECIMAL(5,2),
    registration_date DATETIME DEFAULT CURRENT_TIMESTAMP
);

DROP TABLE IF EXISTS rooms;
CREATE TABLE IF NOT EXISTS rooms (
    room_id INT AUTO_INCREMENT PRIMARY KEY,
    room_number VARCHAR(10) NOT NULL,
    bed_number VARCHAR(10),
    room_type VARCHAR(50),
    department_id INT,
    daily_charge DECIMAL(10,2),
    status VARCHAR(20),
    FOREIGN KEY (department_id) REFERENCES departments(department_id) ON DELETE SET NULL
);

DROP TABLE IF EXISTS procedures;
CREATE TABLE IF NOT EXISTS procedures (
    procedure_id INT AUTO_INCREMENT PRIMARY KEY,
    procedure_name VARCHAR(100) NOT NULL,
    department_id INT,
    price DECIMAL(10,2),
    duration_minutes INT,
    status VARCHAR(20),
    FOREIGN KEY (department_id) REFERENCES departments(department_id) ON DELETE SET NULL
);

DROP TABLE IF EXISTS lab_tests;
CREATE TABLE IF NOT EXISTS lab_tests (
    test_id INT AUTO_INCREMENT PRIMARY KEY,
    test_name VARCHAR(100) NOT NULL,
    test_type VARCHAR(50),
    department_id INT,
    price DECIMAL(10,2),
    status VARCHAR(20),
    FOREIGN KEY (department_id) REFERENCES departments(department_id) ON DELETE SET NULL
);

DROP TABLE IF EXISTS medicines;
CREATE TABLE IF NOT EXISTS medicines (
    medicine_id INT AUTO_INCREMENT PRIMARY KEY,
    medicine_name VARCHAR(100) NOT NULL,
    generic_name VARCHAR(100),
    category VARCHAR(50),
    unit VARCHAR(20),
    price DECIMAL(10,2),
    quantity INT DEFAULT 0,
    expiry_date DATE,
    reorder_level INT DEFAULT 0,
    status VARCHAR(20)
);

-- -----------------------------------------------------
-- 3. Encounters (OPD & IPD)
-- -----------------------------------------------------

DROP TABLE IF EXISTS appointments;
CREATE TABLE IF NOT EXISTS appointments (
    appointment_id INT AUTO_INCREMENT PRIMARY KEY,
    patient_id INT NOT NULL,
    doctor_id INT NOT NULL,
    department_id INT,
    appointment_date DATE,
    appointment_time TIME,
    appointment_type VARCHAR(50),
    consultation_type VARCHAR(50),
    patient_type VARCHAR(20),
    severity VARCHAR(20),
    reason_for_visit TEXT,
    diagnosis_notes TEXT,
    status VARCHAR(20),
    created_at DATETIME DEFAULT CURRENT_TIMESTAMP,
    FOREIGN KEY (patient_id) REFERENCES patients(patient_id) ON DELETE CASCADE,
    FOREIGN KEY (doctor_id) REFERENCES staff(staff_id),
    FOREIGN KEY (department_id) REFERENCES departments(department_id)
);

DROP TABLE IF EXISTS admissions;
CREATE TABLE IF NOT EXISTS admissions (
    admission_id INT AUTO_INCREMENT PRIMARY KEY,
    patient_id INT NOT NULL,
    doctor_id INT NOT NULL,
    room_id INT,
    appointment_id INT NULL,
    admit_date DATETIME,
    discharge_date DATETIME,
    discharge_summary TEXT,
    status VARCHAR(20),
    FOREIGN KEY (patient_id) REFERENCES patients(patient_id) ON DELETE CASCADE,
    FOREIGN KEY (doctor_id) REFERENCES staff(staff_id),
    FOREIGN KEY (room_id) REFERENCES rooms(room_id),
    FOREIGN KEY (appointment_id) REFERENCES appointments(appointment_id) ON DELETE SET NULL
);


DROP TABLE IF EXISTS vitals;
CREATE TABLE IF NOT EXISTS vitals (
    vital_id INT AUTO_INCREMENT PRIMARY KEY,
    patient_id INT NOT NULL,
    appointment_id INT NULL,
    admission_id INT NULL,
    blood_pressure VARCHAR(20),
    temperature DECIMAL(4,1),
    pulse INT,
    spo2 DECIMAL(5,2),
    weight_kg DECIMAL(5,2),
    recorded_by INT,
    recorded_at DATETIME DEFAULT CURRENT_TIMESTAMP,
    FOREIGN KEY (patient_id) REFERENCES patients(patient_id) ON DELETE CASCADE,
    FOREIGN KEY (appointment_id) REFERENCES appointments(appointment_id) ON DELETE CASCADE,
    FOREIGN KEY (admission_id) REFERENCES admissions(admission_id) ON DELETE CASCADE,
    FOREIGN KEY (recorded_by) REFERENCES staff(staff_id),
    CONSTRAINT chk_vitals_xor CHECK (
        (appointment_id IS NOT NULL AND admission_id IS NULL) OR 
        (appointment_id IS NULL AND admission_id IS NOT NULL)
    )
);

DROP TABLE IF EXISTS patients_procedure;
CREATE TABLE IF NOT EXISTS patients_procedure (
    patient_procedure_id INT PRIMARY KEY,
    patient_id INT NOT NULL,
    appointment_id INT NULL,
    admission_id INT NULL,
    procedure_id INT NOT NULL,
    performed_by INT,
    performed_at DATETIME,
    notes TEXT,
    status VARCHAR(20),
    FOREIGN KEY (patient_id) REFERENCES patients(patient_id),
    FOREIGN KEY (appointment_id) REFERENCES appointments(appointment_id),
    FOREIGN KEY (admission_id) REFERENCES admissions(admission_id),
    FOREIGN KEY (procedure_id) REFERENCES procedures(procedure_id),
    FOREIGN KEY (performed_by) REFERENCES staff(staff_id),
    CONSTRAINT chk_proc_xor CHECK (
        (appointment_id IS NOT NULL AND admission_id IS NULL) OR 
        (appointment_id IS NULL AND admission_id IS NOT NULL)
    )
);

DROP TABLE IF EXISTS lab_orders;
CREATE TABLE IF NOT EXISTS lab_orders (
    order_id INT PRIMARY KEY,
    patient_id INT NOT NULL,
    doctor_id INT NOT NULL,
    appointment_id INT NULL,
    admission_id INT NULL,
    order_date DATETIME,
    status VARCHAR(20),
    FOREIGN KEY (patient_id) REFERENCES patients(patient_id),
    FOREIGN KEY (doctor_id) REFERENCES staff(staff_id),
    FOREIGN KEY (appointment_id) REFERENCES appointments(appointment_id),
    FOREIGN KEY (admission_id) REFERENCES admissions(admission_id),
    CONSTRAINT chk_lab_xor CHECK (
        (appointment_id IS NOT NULL AND admission_id IS NULL) OR 
        (appointment_id IS NULL AND admission_id IS NOT NULL)
    )
);

DROP TABLE IF EXISTS lab_order_items;
CREATE TABLE IF NOT EXISTS lab_order_items (
    item_id INT PRIMARY KEY,
    order_id INT NOT NULL,
    test_id INT NOT NULL,
    result_value TEXT,
    technician_id INT,
    status VARCHAR(20),
    completed_at DATETIME,
    FOREIGN KEY (order_id) REFERENCES lab_orders(order_id),
    FOREIGN KEY (test_id) REFERENCES lab_tests(test_id),
    FOREIGN KEY (technician_id) REFERENCES staff(staff_id)
);

DROP TABLE IF EXISTS prescriptions;
CREATE TABLE IF NOT EXISTS prescriptions (
    prescription_id INT PRIMARY KEY,
    patient_id INT NOT NULL,
    doctor_id INT NOT NULL,
    appointment_id INT NULL,
    admission_id INT NULL,
    created_at DATETIME,
    FOREIGN KEY (patient_id) REFERENCES patients(patient_id),
    FOREIGN KEY (doctor_id) REFERENCES staff(staff_id),
    FOREIGN KEY (appointment_id) REFERENCES appointments(appointment_id),
    FOREIGN KEY (admission_id) REFERENCES admissions(admission_id),
    CONSTRAINT chk_rx_xor CHECK (
        (appointment_id IS NOT NULL AND admission_id IS NULL) OR 
        (appointment_id IS NULL AND admission_id IS NOT NULL)
    )
);

DROP TABLE IF EXISTS prescription_items;
CREATE TABLE IF NOT EXISTS prescription_items (
    item_id INT PRIMARY KEY,
    prescription_id INT NOT NULL,
    medicine_id INT NOT NULL,
    dosage VARCHAR(50),
    frequency VARCHAR(50),
    duration VARCHAR(50),
    quantity INT,
    FOREIGN KEY (prescription_id) REFERENCES prescriptions(prescription_id),
    FOREIGN KEY (medicine_id) REFERENCES medicines(medicine_id)
);


DROP TABLE IF EXISTS invoices;
CREATE TABLE IF NOT EXISTS invoices (
    invoice_id INT PRIMARY KEY,
    invoice_number VARCHAR(50) UNIQUE NOT NULL,
    patient_id INT NOT NULL,
    appointment_id INT NULL,
    admission_id INT NULL,
    generated_by INT,
    invoice_date DATETIME,
    sub_total DECIMAL(10,2),
    tax DECIMAL(10,2),
    discount DECIMAL(10,2),
    total_amount DECIMAL(10,2),
    payment_mode VARCHAR(20),
    payment_status VARCHAR(20),
    created_at DATETIME,
    FOREIGN KEY (patient_id) REFERENCES patients(patient_id),
    FOREIGN KEY (appointment_id) REFERENCES appointments(appointment_id),
    FOREIGN KEY (admission_id) REFERENCES admissions(admission_id),
    FOREIGN KEY (generated_by) REFERENCES staff(staff_id),
    CONSTRAINT chk_inv_xor CHECK (
        (appointment_id IS NOT NULL AND admission_id IS NULL) OR 
        (appointment_id IS NULL AND admission_id IS NOT NULL)
    )
);

DROP TABLE IF EXISTS invoice_items;
CREATE TABLE IF NOT EXISTS invoice_items (
    item_id INT PRIMARY KEY,
    invoice_id INT NOT NULL,
    item_type VARCHAR(50),
    description TEXT,
    quantity INT,
    unit_price DECIMAL(10,2),
    total_price DECIMAL(10,2),
    FOREIGN KEY (invoice_id) REFERENCES invoices(invoice_id)
);


-- Data Population Clean Order

SET FOREIGN_KEY_CHECKS = 0;

TRUNCATE TABLE vitals;
TRUNCATE TABLE admissions;
TRUNCATE TABLE appointments;
TRUNCATE TABLE medicines;
TRUNCATE TABLE lab_tests;
TRUNCATE TABLE procedures;
TRUNCATE TABLE rooms;
TRUNCATE TABLE patients;
TRUNCATE TABLE staff;
TRUNCATE TABLE departments;


USE app_clinical;

SET FOREIGN_KEY_CHECKS = 0;

-- Data migration from stging database to app database
INSERT INTO app_clinical.departments SELECT * FROM stg_clinical.departments;
INSERT INTO app_clinical.staff SELECT * FROM stg_clinical.staff;
INSERT INTO app_clinical.patients SELECT * FROM stg_clinical.patients;
INSERT INTO app_clinical.rooms SELECT * FROM stg_clinical.rooms;
INSERT INTO app_clinical.appointments SELECT * FROM stg_clinical.appointments;
INSERT INTO app_clinical.admissions SELECT * FROM stg_clinical.admissions;
INSERT IGNORE INTO app_clinical.vitals SELECT * FROM stg_clinical.vitals;

USE app_clinical;

SET FOREIGN_KEY_CHECKS = 0;

-- data migration all the tables
INSERT IGNORE INTO app_clinical.prescriptions SELECT * FROM stg_clinical.prescriptions;
INSERT IGNORE INTO app_clinical.invoice_items SELECT * FROM stg_clinical.invoice_items;
INSERT IGNORE INTO app_clinical.invoices SELECT * FROM stg_clinical.invoices;
INSERT IGNORE INTO app_clinical.lab_order_items SELECT * FROM stg_clinical.lab_order_items;
INSERT IGNORE INTO app_clinical.lab_orders SELECT * FROM stg_clinical.lab_orders;
INSERT IGNORE INTO app_clinical.medicines SELECT * FROM stg_clinical.medicines;
INSERT IGNORE INTO app_clinical.patients_procedure SELECT * FROM stg_clinical.patients_procedure;
INSERT IGNORE INTO app_clinical.prescription_items SELECT * FROM stg_clinical.prescription_items;
INSERT IGNORE INTO app_clinical.lab_tests SELECT * FROM stg_clinical.lab_tests;
INSERT IGNORE INTO app_clinical.procedures SELECT * FROM stg_clinical.procedures;

SET FOREIGN_KEY_CHECKS = 1;

SELECT * FROM patients LIMIT 5;
SELECT * FROM admissions LIMIT 5;
USE app_clinical;




-- segregating IPD and OPD patients
SELECT  
    COALESCE(d.department_name, 'Total') AS department_name,
    
    -- 1. Separates and counts ONLY Outpatients (OPD)
    COUNT(DISTINCT CASE WHEN TRIM(UPPER(a.patient_type)) LIKE '%OPD%' THEN a.appointment_id END) AS total_opd_patients,
    
    -- 2. Separates and counts ONLY Inpatients (IPD)
    COUNT(DISTINCT CASE WHEN TRIM(UPPER(a.patient_type)) LIKE '%IPD%' THEN a.appointment_id END) AS total_ipd_patients,
    
    -- 3. Calculates Revenue across all patient types
    COALESCE(SUM(inv.total_amount), 0) AS total_revenue_generated
FROM departments d
LEFT JOIN appointments a ON d.department_id = a.department_id
LEFT JOIN admissions adm ON a.appointment_id = adm.appointment_id
LEFT JOIN invoices inv ON a.appointment_id = inv.appointment_id
GROUP BY d.department_id, d.department_name
ORDER BY total_revenue_generated DESC;


SELECT * FROM patients;


USE app_clinical;
-- index for patient type status
CREATE INDEX idx_appointments_patient_type_status 
ON appointments (patient_type, status, appointment_date);

-- index for doctor department
CREATE INDEX idx_appointments_doc_dept 
ON appointments (doctor_id, department_id);

-- index for admission date status
CREATE INDEX idx_admissions_dates_status 
ON admissions (admit_date, discharge_date, status);

-- Fast verification index for Rooms mapping inside IPD
CREATE INDEX idx_admissions_room_patient 
ON admissions (room_id, patient_id);


-- index for medicine expiry
CREATE INDEX idx_medicines_stock_expiry 
ON medicines (category, expiry_date, quantity, reorder_level);


-- Optimization for Hospital Rooms Inventory Status
-- Emergency check, bed allocations, room type analytics speed aaga work aagum.
CREATE INDEX idx_rooms_type_status 
ON rooms (room_type, status, daily_charge);

CREATE INDEX idx_invoices_date_amounts 
ON invoices (invoice_date, total_amount, payment_status);



CREATE INDEX idx_lab_orders_date_status 
ON lab_orders (order_date, status);

-- Target execution index for Laboratory Item Results checking
CREATE INDEX idx_lab_order_items_results 
ON lab_order_items (test_id, status);

-- Optimization for Prescription Tracking
CREATE INDEX idx_prescriptions_lookup 
ON prescriptions (patient_id, doctor_id, created_at);



CREATE INDEX idx_patients_proc_perf 
ON patients_procedure (procedure_id, performed_at);

-- Patients Vitals monitoring performance index
CREATE INDEX idx_vitals_patient_tracking 
ON vitals (patient_id, recorded_at);




-- Seperating Tables According to Master, Transaction, Lookup 
SELECT 'patients' AS table_name, 'Master' AS table_type, COUNT(*) AS total_records FROM patients
UNION ALL SELECT 'staff', 'Master', COUNT(*) FROM staff
UNION ALL SELECT 'departments', 'Lookup', COUNT(*) FROM departments
UNION ALL SELECT 'rooms', 'Lookup', COUNT(*) FROM rooms
UNION ALL SELECT 'procedures', 'Lookup', COUNT(*) FROM procedures
UNION ALL SELECT 'lab_tests', 'Lookup', COUNT(*) FROM lab_tests
UNION ALL SELECT 'medicines', 'Lookup', COUNT(*) FROM medicines
UNION ALL SELECT 'appointments', 'Transaction', COUNT(*) FROM appointments
UNION ALL SELECT 'admissions', 'Transaction', COUNT(*) FROM admissions
UNION ALL SELECT 'vitals', 'Transaction', COUNT(*) FROM vitals
UNION ALL SELECT 'patients_procedure', 'Transaction', COUNT(*) FROM patients_procedure
UNION ALL SELECT 'lab_orders', 'Transaction', COUNT(*) FROM lab_orders
UNION ALL SELECT 'lab_order_items', 'Transaction', COUNT(*) FROM lab_order_items
UNION ALL SELECT 'prescriptions', 'Transaction', COUNT(*) FROM prescriptions
UNION ALL SELECT 'prescription_items', 'Transaction', COUNT(*) FROM prescription_items
UNION ALL SELECT 'invoices', 'Transaction', COUNT(*) FROM invoices
UNION ALL SELECT 'invoice_items', 'Transaction', COUNT(*) FROM invoice_items
ORDER BY table_type, table_name;


-- Primary Key and Foreign Key
USE app_clinical;

-- Query to verify Primary Keys in all tables
SELECT 
    TABLE_NAME, 
    CONSTRAINT_NAME, 
    CONSTRAINT_TYPE 
FROM INFORMATION_SCHEMA.TABLE_CONSTRAINTS 
WHERE TABLE_SCHEMA = 'app_clinical' 
  AND CONSTRAINT_TYPE = 'PRIMARY KEY'
ORDER BY TABLE_NAME;


USE app_clinical;

-- Query to list precise Primary Key columns per table
SELECT 
    TABLE_NAME, 
    COLUMN_NAME, 
    ORDINAL_POSITION
FROM INFORMATION_SCHEMA.KEY_COLUMN_USAGE
WHERE TABLE_SCHEMA = 'app_clinical' 
  AND CONSTRAINT_NAME = 'PRIMARY'
ORDER BY TABLE_NAME, ORDINAL_POSITION;

USE app_clinical;

-- Query to verify Foreign Key constraints and referenced tables
SELECT 
    TABLE_NAME AS child_table,
    COLUMN_NAME AS child_column,
    CONSTRAINT_NAME AS fk_name,
    REFERENCED_TABLE_NAME AS parent_table,
    REFERENCED_COLUMN_NAME AS parent_column
FROM INFORMATION_SCHEMA.KEY_COLUMN_USAGE
WHERE TABLE_SCHEMA = 'app_clinical' 
  AND REFERENCED_TABLE_NAME IS NOT NULL
ORDER BY child_table;

USE app_clinical;

-- Query to inspect Foreign Key referral rules
SELECT 
    CONSTRAINT_NAME,
    TABLE_NAME AS child_table,
    REFERENCED_TABLE_NAME AS parent_table,
    DELETE_RULE,
    UPDATE_RULE
FROM INFORMATION_SCHEMA.REFERENTIAL_CONSTRAINTS
WHERE CONSTRAINT_SCHEMA = 'app_clinical'
ORDER BY child_table;


USE app_clinical;

SELECT 
    TABLE_NAME AS child_table,
    COLUMN_NAME AS child_fk_column,
    CONSTRAINT_NAME AS fk_name,
    REFERENCED_TABLE_NAME AS parent_table,
    REFERENCED_COLUMN_NAME AS parent_pk_column
FROM INFORMATION_SCHEMA.KEY_COLUMN_USAGE
WHERE TABLE_SCHEMA = 'app_clinical' 
  AND REFERENCED_TABLE_NAME IS NOT NULL;

  
  
USE app_clinical;

-- Dynamic record count validation between raw and clean data layers
SELECT 
    'patients' AS table_name,
    (SELECT COUNT(*) FROM stg_clinical.patients) AS staging_count,
    (SELECT COUNT(*) FROM app_clinical.patients) AS application_count,
    ((SELECT COUNT(*) FROM stg_clinical.patients) - (SELECT COUNT(*) FROM app_clinical.patients)) AS discrepancy;

    USE app_clinical;

--  record analysis between the Staging Vitals table and the App Appointments table
SELECT 
    v.vital_id, v.patient_id, v.appointment_id
FROM stg_clinical.vitals v
LEFT JOIN app_clinical.appointments a ON v.appointment_id = a.appointment_id
WHERE v.appointment_id IS NOT NULL AND a.appointment_id IS NULL;

USE app_clinical;

-- 1. Identify records in the Staging Layer where essential dynamic status array columns are missing or malformed.
-- 2. Verify that existing data perfectly matches the target configuration mapping status in the Application Database Layer.
SELECT 
    app.admission_id, 
    stg.status AS staging_raw_status, 
    app.status AS application_clean_status
FROM app_clinical.admissions app
JOIN stg_clinical.admissions stg ON app.admission_id = stg.admission_id
WHERE stg.status IS NULL OR stg.status = '';



-- 2 taking 8 tables for validation check
SELECT 'departments' AS table_name, 
       (SELECT COUNT(*) FROM stg_clinical.departments) AS staging_count, 
       (SELECT COUNT(*) FROM app_clinical.departments) AS application_count,
       ((SELECT COUNT(*) FROM stg_clinical.departments) - (SELECT COUNT(*) FROM app_clinical.departments)) AS discrepancy
UNION ALL
SELECT 'staff', (SELECT COUNT(*) FROM stg_clinical.staff), (SELECT COUNT(*) FROM app_clinical.staff),
       ((SELECT COUNT(*) FROM stg_clinical.staff) - (SELECT COUNT(*) FROM app_clinical.staff))
UNION ALL
SELECT 'patients', (SELECT COUNT(*) FROM stg_clinical.patients), (SELECT COUNT(*) FROM app_clinical.patients),
       ((SELECT COUNT(*) FROM stg_clinical.patients) - (SELECT COUNT(*) FROM app_clinical.patients))
UNION ALL
SELECT 'rooms', (SELECT COUNT(*) FROM stg_clinical.rooms), (SELECT COUNT(*) FROM app_clinical.rooms),
       ((SELECT COUNT(*) FROM stg_clinical.rooms) - (SELECT COUNT(*) FROM app_clinical.rooms))
UNION ALL
SELECT 'appointments', (SELECT COUNT(*) FROM stg_clinical.appointments), (SELECT COUNT(*) FROM app_clinical.appointments),
       ((SELECT COUNT(*) FROM stg_clinical.appointments) - (SELECT COUNT(*) FROM app_clinical.appointments))
UNION ALL
SELECT 'admissions', (SELECT COUNT(*) FROM stg_clinical.admissions), (SELECT COUNT(*) FROM app_clinical.admissions),
       ((SELECT COUNT(*) FROM stg_clinical.admissions) - (SELECT COUNT(*) FROM app_clinical.admissions))
UNION ALL
SELECT 'vitals', (SELECT COUNT(*) FROM stg_clinical.vitals), (SELECT COUNT(*) FROM app_clinical.vitals),
       ((SELECT COUNT(*) FROM stg_clinical.vitals) - (SELECT COUNT(*) FROM app_clinical.vitals))
UNION ALL
SELECT 'prescriptions', (SELECT COUNT(*) FROM stg_clinical.prescriptions), (SELECT COUNT(*) FROM app_clinical.prescriptions),
       ((SELECT COUNT(*) FROM stg_clinical.prescriptions) - (SELECT COUNT(*) FROM app_clinical.prescriptions));

USE app_clinical;

-- Comprehensive Custom Data Audit & Table Reconciliation Dashboard
SELECT 
    'invoice_items' AS table_name,
    (SELECT COUNT(*) FROM app_clinical.invoice_items) AS application_count,
    CASE 
        WHEN EXISTS (SELECT 1 FROM information_schema.tables WHERE table_schema = 'stg_clinical' AND table_name = 'invoice_items')
        THEN (SELECT COUNT(*) FROM stg_clinical.invoice_items)
        ELSE NULL 
    END AS staging_count,
    CASE 
        WHEN EXISTS (SELECT 1 FROM information_schema.tables WHERE table_schema = 'stg_clinical' AND table_name = 'invoice_items')
        THEN ((SELECT COUNT(*) FROM stg_clinical.invoice_items) - (SELECT COUNT(*) FROM app_clinical.invoice_items))
        ELSE 'Table Missing in Staging'
    END AS discrepancy

UNION ALL

SELECT 'invoices', (SELECT COUNT(*) FROM app_clinical.invoices),
    CASE WHEN EXISTS (SELECT 1 FROM information_schema.tables WHERE table_schema = 'stg_clinical' AND table_name = 'invoices') THEN (SELECT COUNT(*) FROM stg_clinical.invoices) ELSE NULL END,
    CASE WHEN EXISTS (SELECT 1 FROM information_schema.tables WHERE table_schema = 'stg_clinical' AND table_name = 'invoices') THEN ((SELECT COUNT(*) FROM stg_clinical.invoices) - (SELECT COUNT(*) FROM app_clinical.invoices)) ELSE 'Table Missing in Staging' END

UNION ALL

SELECT 'lab_order_items', (SELECT COUNT(*) FROM app_clinical.lab_order_items),
    CASE WHEN EXISTS (SELECT 1 FROM information_schema.tables WHERE table_schema = 'stg_clinical' AND table_name = 'lab_order_items') THEN (SELECT COUNT(*) FROM stg_clinical.lab_order_items) ELSE NULL END,
    CASE WHEN EXISTS (SELECT 1 FROM information_schema.tables WHERE table_schema = 'stg_clinical' AND table_name = 'lab_order_items') THEN ((SELECT COUNT(*) FROM stg_clinical.lab_order_items) - (SELECT COUNT(*) FROM app_clinical.lab_order_items)) ELSE 'Table Missing in Staging' END

UNION ALL

SELECT 'lab_orders', (SELECT COUNT(*) FROM app_clinical.lab_orders),
    CASE WHEN EXISTS (SELECT 1 FROM information_schema.tables WHERE table_schema = 'stg_clinical' AND table_name = 'lab_orders') THEN (SELECT COUNT(*) FROM stg_clinical.lab_orders) ELSE NULL END,
    CASE WHEN EXISTS (SELECT 1 FROM information_schema.tables WHERE table_schema = 'stg_clinical' AND table_name = 'lab_orders') THEN ((SELECT COUNT(*) FROM stg_clinical.lab_orders) - (SELECT COUNT(*) FROM app_clinical.lab_orders)) ELSE 'Table Missing in Staging' END

UNION ALL

SELECT 'medicines', (SELECT COUNT(*) FROM app_clinical.medicines),
    CASE WHEN EXISTS (SELECT 1 FROM information_schema.tables WHERE table_schema = 'stg_clinical' AND table_name = 'medicines') THEN (SELECT COUNT(*) FROM stg_clinical.medicines) ELSE NULL END,
    CASE WHEN EXISTS (SELECT 1 FROM information_schema.tables WHERE table_schema = 'stg_clinical' AND table_name = 'medicines') THEN ((SELECT COUNT(*) FROM stg_clinical.medicines) - (SELECT COUNT(*) FROM app_clinical.medicines)) ELSE 'Table Missing in Staging' END

UNION ALL

SELECT 'patients_procedure', (SELECT COUNT(*) FROM app_clinical.patients_procedure),
    CASE WHEN EXISTS (SELECT 1 FROM information_schema.tables WHERE table_schema = 'stg_clinical' AND table_name = 'patients_procedure') THEN (SELECT COUNT(*) FROM stg_clinical.patients_procedure) ELSE NULL END,
    CASE WHEN EXISTS (SELECT 1 FROM information_schema.tables WHERE table_schema = 'stg_clinical' AND table_name = 'patients_procedure') THEN ((SELECT COUNT(*) FROM stg_clinical.patients_procedure) - (SELECT COUNT(*) FROM app_clinical.patients_procedure)) ELSE 'Table Missing in Staging' END

UNION ALL

SELECT 'prescription_items', (SELECT COUNT(*) FROM app_clinical.prescription_items),
    CASE WHEN EXISTS (SELECT 1 FROM information_schema.tables WHERE table_schema = 'stg_clinical' AND table_name = 'prescription_items') THEN (SELECT COUNT(*) FROM stg_clinical.prescription_items) ELSE NULL END,
    CASE WHEN EXISTS (SELECT 1 FROM information_schema.tables WHERE table_schema = 'stg_clinical' AND table_name = 'prescription_items') THEN ((SELECT COUNT(*) FROM stg_clinical.prescription_items) - (SELECT COUNT(*) FROM app_clinical.prescription_items)) ELSE 'Table Missing in Staging' END

UNION ALL

SELECT 'lab_tests', (SELECT COUNT(*) FROM app_clinical.lab_tests),
    CASE WHEN EXISTS (SELECT 1 FROM information_schema.tables WHERE table_schema = 'stg_clinical' AND table_name = 'lab_tests') THEN (SELECT COUNT(*) FROM stg_clinical.lab_tests) ELSE NULL END,
    CASE WHEN EXISTS (SELECT 1 FROM information_schema.tables WHERE table_schema = 'stg_clinical' AND table_name = 'lab_tests') THEN ((SELECT COUNT(*) FROM stg_clinical.lab_tests) - (SELECT COUNT(*) FROM app_clinical.lab_tests)) ELSE 'Table Missing in Staging' END

UNION ALL

SELECT 'procedures', (SELECT COUNT(*) FROM app_clinical.procedures),
    CASE WHEN EXISTS (SELECT 1 FROM information_schema.tables WHERE table_schema = 'stg_clinical' AND table_name = 'procedures') THEN (SELECT COUNT(*) FROM stg_clinical.procedures) ELSE NULL END,
    CASE WHEN EXISTS (SELECT 1 FROM information_schema.tables WHERE table_schema = 'stg_clinical' AND table_name = 'procedures') THEN ((SELECT COUNT(*) FROM stg_clinical.procedures) - (SELECT COUNT(*) FROM app_clinical.procedures)) ELSE 'Table Missing in Staging' END;


