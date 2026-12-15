-- 1. Create and Select Database Schema
CREATE DATABASE IF NOT EXISTS stg_clinical;
USE stg_clinical;

-- -----------------------------------------------------
-- 2. Master & Lookup Tables
-- -----------------------------------------------------

DROP TABLE IF EXISTS departments;
CREATE TABLE IF NOT EXISTS departments (
    department_id INT PRIMARY KEY,
    department_name VARCHAR(100) NOT NULL,
    department_type VARCHAR(50),
    is_active TINYINT(1) DEFAULT 1
);

DROP TABLE IF EXISTS staff;
CREATE TABLE IF NOT EXISTS staff (
    staff_id INT PRIMARY KEY,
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
    FOREIGN KEY (department_id) REFERENCES departments(department_id)
);

DROP TABLE IF EXISTS patients;
CREATE TABLE IF NOT EXISTS patients (
    patient_id INT PRIMARY KEY,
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
    registration_date DATETIME
);

DROP TABLE IF EXISTS rooms;
CREATE TABLE IF NOT EXISTS rooms (
    room_id INT PRIMARY KEY,
    room_number VARCHAR(10) NOT NULL,
    bed_number VARCHAR(10),
    room_type VARCHAR(50),
    department_id INT,
    daily_charge DECIMAL(10,2),
    status VARCHAR(20),
    FOREIGN KEY (department_id) REFERENCES departments(department_id)
);

DROP TABLE IF EXISTS procedures;
CREATE TABLE IF NOT EXISTS procedures (
    procedure_id INT PRIMARY KEY,
    procedure_name VARCHAR(100) NOT NULL,
    department_id INT,
    price DECIMAL(10,2),
    duration_minutes INT,
    status VARCHAR(20),
    FOREIGN KEY (department_id) REFERENCES departments(department_id)
);

DROP TABLE IF EXISTS lab_tests;
CREATE TABLE IF NOT EXISTS lab_tests (
    test_id INT PRIMARY KEY,
    test_name VARCHAR(100) NOT NULL,
    test_type VARCHAR(50),
    department_id INT,
    price DECIMAL(10,2),
    status VARCHAR(20),
    FOREIGN KEY (department_id) REFERENCES departments(department_id)
);

DROP TABLE IF EXISTS medicines;
CREATE TABLE IF NOT EXISTS medicines (
    medicine_id INT PRIMARY KEY,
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
    appointment_id INT PRIMARY KEY,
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
    created_at DATETIME,
    FOREIGN KEY (patient_id) REFERENCES patients(patient_id),
    FOREIGN KEY (doctor_id) REFERENCES staff(staff_id),
    FOREIGN KEY (department_id) REFERENCES departments(department_id)
);

DROP TABLE IF EXISTS admissions;
CREATE TABLE IF NOT EXISTS admissions (
    admission_id INT PRIMARY KEY,
    patient_id INT NOT NULL,
    doctor_id INT NOT NULL,
    room_id INT,
    appointment_id INT NULL,
    admit_date DATETIME,
    discharge_date DATETIME,
    discharge_summary TEXT,
    status VARCHAR(20),
    FOREIGN KEY (patient_id) REFERENCES patients(patient_id),
    FOREIGN KEY (doctor_id) REFERENCES staff(staff_id),
    FOREIGN KEY (room_id) REFERENCES rooms(room_id),
    FOREIGN KEY (appointment_id) REFERENCES appointments(appointment_id)
);

-- -----------------------------------------------------
-- 4. Clinical Care Details (XOR Encounters)
-- -----------------------------------------------------

DROP TABLE IF EXISTS vitals;
CREATE TABLE IF NOT EXISTS vitals (
    vital_id INT PRIMARY KEY,
    patient_id INT NOT NULL,
    appointment_id INT NULL,
    admission_id INT NULL,
    blood_pressure VARCHAR(20),
    temperature DECIMAL(4,1),
    pulse INT,
    spo2 DECIMAL(5,2),
    weight_kg DECIMAL(5,2),
    recorded_by INT,
    recorded_at DATETIME,
    FOREIGN KEY (patient_id) REFERENCES patients(patient_id),
    FOREIGN KEY (appointment_id) REFERENCES appointments(appointment_id),
    FOREIGN KEY (admission_id) REFERENCES admissions(admission_id),
    FOREIGN KEY (recorded_by) REFERENCES staff(staff_id),
    CONSTRAINT chk_vitals_xor CHECK (
        (appointment_id IS NOT NULL AND admission_id IS NULL) OR 
        (appointment_id IS NULL AND admission_id IS NOT NULL)
    )
);

DROP TABLE IF EXISTS patient_procedures;
CREATE TABLE IF NOT EXISTS patient_procedures (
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

-- -----------------------------------------------------
-- 5. Financial Billing Tables
-- -----------------------------------------------------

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




USE stg_clinical;

-- Step 1: Disable Foreign Key Checks for Bulk Ingestion
SET FOREIGN_KEY_CHECKS = 0;

-- Step 2: Clear Existing Data (Clean Slate)
TRUNCATE TABLE invoice_items;
TRUNCATE TABLE invoices;
TRUNCATE TABLE prescription_items;
TRUNCATE TABLE prescriptions;
TRUNCATE TABLE lab_order_items;
TRUNCATE TABLE lab_orders;
TRUNCATE TABLE patient_procedures;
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

-- Step 3: Populate Core Tables (Process 6 - Data Load)
INSERT INTO departments (department_id, department_name, department_type, is_active) VALUES
(1, 'Cardiology', 'Medical', 1),
(2, 'ENT', 'Medical', 1);

INSERT INTO staff (staff_id, staff_code, full_name, role, designation, department_id, phone, email, status) VALUES
(1, 'DOC001', 'Dr. Aravinth Kumar', 'Doctor', 'Cardiologist', 1, '9876543210', 'aravinth@hospital.com', 'Active'),
(2, 'DOC002', 'Dr. Kavitha Raj', 'Doctor', 'ENT Specialist', 2, '9876543211', 'kavitha@hospital.com', 'Active'),
(3, 'NUR001', 'Priya Dharshini', 'Nurse', 'Staff Nurse', 1, '9876543212', 'priya@hospital.com', 'Active');

INSERT INTO patients (patient_id, patient_code, full_name, date_of_birth, gender, phone, blood_group, registration_date) VALUES
(1, 'PAT001', 'Suresh Raman', '1990-05-15', 'Male', '9123456780', 'O+', NOW()),
(2, 'PAT002', 'Anita Kumaran', '1995-08-22', 'Female', '9123456781', 'A+', NOW());

INSERT INTO rooms (room_id, room_number, bed_number, room_type, department_id, daily_charge, status) VALUES
(101, 'R-101', 'B-1', 'ICU', 1, 2500.00, 'Occupied');

INSERT INTO appointments (appointment_id, patient_id, doctor_id, department_id, appointment_date, appointment_time, appointment_type, status) VALUES
(1, 1, 1, 1, CURDATE(), '10:00:00', 'OPD', 'Completed'),
(2, 2, 2, 2, CURDATE(), '11:30:00', 'OPD', 'Scheduled');

INSERT INTO admissions (admission_id, patient_id, doctor_id, room_id, appointment_id, admit_date, status) VALUES
(1, 1, 1, 101, 1, NOW(), NULL);

-- Step 4: Add XOR Transactions (Testing Constraints)
-- Vital for Appointment (XOR: appointment_id NOT NULL, admission_id IS NULL)
INSERT INTO vitals (vital_id, patient_id, appointment_id, admission_id, blood_pressure, temperature, pulse, recorded_by, recorded_at) VALUES
(1, 2, 2, NULL, '120/80', 98.6, 72, 3, NOW());

-- Vital for Admission (XOR: appointment_id IS NULL, admission_id NOT NULL)
INSERT INTO vitals (vital_id, patient_id, appointment_id, admission_id, blood_pressure, temperature, pulse, recorded_by, recorded_at) VALUES
(2, 1, NULL, 1, '130/85', 99.1, 80, 3, NOW());

-- Step 5: Data Cleansing (Process 7 - Initial Data Cleansing)
UPDATE admissions
SET status = 'IN_PATIENT'
WHERE status IS NULL OR discharge_date IS NULL;

-- Step 6: Re-enable Foreign Key Checks
SET FOREIGN_KEY_CHECKS = 1;

-- Step 7: Final Verification Audit Query
SELECT 'departments' AS table_name, COUNT(*) AS total_rows FROM departments
UNION ALL
SELECT 'staff', COUNT(*) FROM staff
UNION ALL
SELECT 'patients', COUNT(*) FROM patients
UNION ALL
SELECT 'rooms', COUNT(*) FROM rooms
UNION ALL
SELECT 'appointments', COUNT(*) FROM appointments
UNION ALL
SELECT 'admissions', COUNT(*) FROM admissions
UNION ALL
SELECT 'vitals', COUNT(*) FROM vitals;



USE stg_clinical;

-- Query 1: Department Staff Count
SELECT 
    d.department_name,
    COUNT(s.staff_id) AS total_staff
FROM departments d
LEFT JOIN staff s ON d.department_id = s.department_id
GROUP BY d.department_id, d.department_name;

-- Query 2: Patient Traffic (OPD vs IPD)
SELECT 
    p.full_name AS patient_name,
    COUNT(DISTINCT app.appointment_id) AS total_opd_visits,
    COUNT(DISTINCT adm.admission_id) AS total_ipd_admissions
FROM patients p
LEFT JOIN appointments app ON p.patient_id = app.patient_id
LEFT JOIN admissions adm ON p.patient_id = adm.patient_id
GROUP BY p.patient_id, p.full_name;


USE stg_clinical;

-- 1. View for Daily OPD Traffic
CREATE OR REPLACE VIEW vw_daily_opd_traffic AS
SELECT 
    appointment_date,
    COUNT(appointment_id) AS total_appointments,
    SUM(CASE WHEN status = 'Completed' THEN 1 ELSE 0 END) AS completed_visits
FROM appointments
GROUP BY appointment_date;

-- 2. View for Current IPD Bed Occupancy
CREATE OR REPLACE VIEW vw_active_ipd_occupancy AS
SELECT 
    r.room_number,
    r.room_type,
    p.full_name AS patient_name,
    adm.admit_date
FROM admissions adm
JOIN rooms r ON adm.room_id = r.room_id
JOIN patients p ON adm.patient_id = p.patient_id
WHERE adm.status = 'IN_PATIENT';

-- 3. Verify Created Views
SELECT * FROM vw_daily_opd_traffic;

USE stg_clinical;

-- 1. View for Inpatients Room Occupancy Check
SELECT * FROM vw_active_ipd_occupancy;

-- 2. XOR Constraint Audit Query (Vitals Integrity Check)
-- Invalid records (both NOT NULL or both NULL) koodadhu; 0 rows varanum
SELECT 
    vital_id,
    patient_id,
    appointment_id,
    admission_id,
    CASE 
        WHEN appointment_id IS NOT NULL AND admission_id IS NULL THEN 'Valid OPD Vital'
        WHEN appointment_id IS NULL AND admission_id IS NOT NULL THEN 'Valid IPD Vital'
        ELSE 'XOR Violation Error'
    END AS xor_status
FROM vitals;

USE stg_clinical;
    
SELECT department_id, department_name, department_type, is_active   FROM  departments;

