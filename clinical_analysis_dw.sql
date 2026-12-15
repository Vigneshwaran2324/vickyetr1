-- Creating table fo data warehouse process

CREATE DATABASE IF NOT EXISTS dw_clinical;
USE dw_clinical;

SET FOREIGN_KEY_CHECKS = 0;


-- creating dimension storage

DROP TABLE IF EXISTS dim_patients;
CREATE TABLE dim_patients (
    patient_id INT PRIMARY KEY,
    patient_code VARCHAR(20) NOT NULL,
    full_name VARCHAR(100) NOT NULL,
    gender VARCHAR(10),
    age_group VARCHAR(20), -- Calculated indicator during extract step
    blood_group VARCHAR(5),
    city VARCHAR(50)
);

DROP TABLE IF EXISTS dim_staff;
CREATE TABLE dim_staff (
    staff_id INT PRIMARY KEY,
    staff_code VARCHAR(20) NOT NULL,
    full_name VARCHAR(100) NOT NULL,
    role VARCHAR(50),
    designation VARCHAR(50)
);

DROP TABLE IF EXISTS dim_departments;
CREATE TABLE dim_departments (
    department_id INT PRIMARY KEY,
    department_name VARCHAR(100) NOT NULL,
    department_type VARCHAR(50)
);

DROP TABLE IF EXISTS dim_rooms;
CREATE TABLE dim_rooms (
    room_id INT PRIMARY KEY,
    room_number VARCHAR(10) NOT NULL,
    room_type VARCHAR(50),
    daily_charge DECIMAL(10,2)
);

-- Consolidated service catalog dimension for faster inventory/clinical joins
DROP TABLE IF EXISTS dim_clinical_catalog;
CREATE TABLE dim_clinical_catalog (
    catalog_sk INT AUTO_INCREMENT PRIMARY KEY,
    item_id INT NOT NULL,
    item_type VARCHAR(30), -- 'MEDICINE', 'LAB_TEST', 'PROCEDURE'
    item_name VARCHAR(100) NOT NULL,
    category_group VARCHAR(50),
    standard_price DECIMAL(10,2)
);

-- fact table architecture

-- Process A Fact Table: Clinical Encounters Tracker Matrix
DROP TABLE IF EXISTS fact_clinical_encounter;
CREATE TABLE fact_clinical_encounter (
    encounter_sk INT AUTO_INCREMENT PRIMARY KEY,
    encounter_id INT, -- Maps back to natural key ids maps logic records
    patient_id INT,
    staff_id INT, -- Refers to treating physician metadata lookup tables nodes
    department_id INT,
    room_id INT,
    encounter_type VARCHAR(20), -- 'OPD' or 'IPD' table segregation lines
    encounter_status VARCHAR(20),
    recorded_temperature DECIMAL(4,1),
    recorded_pulse INT,
    recorded_spo2 DECIMAL(5,2),
    recorded_weight DECIMAL(5,2),
    length_of_stay_days INT DEFAULT 0,
    encounter_date DATE,
    FOREIGN KEY (patient_id) REFERENCES dim_patients(patient_id),
    FOREIGN KEY (staff_id) REFERENCES dim_staff(staff_id),
    FOREIGN KEY (department_id) REFERENCES dim_departments(department_id),
    FOREIGN KEY (room_id) REFERENCES dim_rooms(room_id)
);

-- Process B Fact Table: Financial Billings Audit Matrix
DROP TABLE IF EXISTS fact_financial_billing;
CREATE TABLE fact_financial_billing (
    billing_sk INT AUTO_INCREMENT PRIMARY KEY,
    patient_id INT,
    staff_id INT, -- Billing desk representative data records logs
    item_type VARCHAR(50), -- 'ROOM_CHARGE', 'PROCEDURE', 'LAB_TEST', 'MEDICINE'
    billed_quantity INT,
    unit_price DECIMAL(10,2),
    total_price DECIMAL(10,2),
    invoice_sub_total DECIMAL(10,2),
    tax_amount DECIMAL(10,2),
    discount_applied DECIMAL(10,2),
    final_total_amount DECIMAL(10,2),
    payment_status VARCHAR(20),
    billing_date DATE,
    FOREIGN KEY (patient_id) REFERENCES dim_patients(patient_id),
    FOREIGN KEY (staff_id) REFERENCES dim_staff(staff_id)
);

-- Restart constraints safety operations check layers validation checks lines
SET FOREIGN_KEY_CHECKS = 1;


-- Clinical Efficiency Executive Insight View
CREATE OR REPLACE VIEW dm_view_clinical_efficiency AS
SELECT 
    dd.department_name,
    f.encounter_type,
    p.gender,
    COUNT(f.encounter_sk) AS total_patient_visits,
    AVG(f.recorded_spo2) AS average_oxygen_saturation,
    SUM(f.length_of_stay_days) AS total_hospital_bed_days
FROM fact_clinical_encounter f
JOIN dim_patients p ON f.patient_id = p.patient_id
LEFT JOIN dim_departments dd ON f.department_id = dd.department_id
GROUP BY dd.department_name, f.encounter_type, p.gender;

-- Executive Revenue Realization View
CREATE OR REPLACE VIEW dm_view_financial_revenue AS
SELECT 
    fb.item_type AS billing_category,
    fb.payment_status,
    COUNT(fb.billing_sk) AS transaction_line_counts,
    SUM(fb.billed_quantity) AS inventory_volumes_issued,
    SUM(fb.total_price) AS standard_gross_revenue,
    SUM(fb.discount_applied) AS total_markdowns_concessions,
    SUM(fb.final_total_amount) AS liquid_net_revenue
FROM fact_financial_billing fb
GROUP BY fb.item_type, fb.payment_status;

USE dw_clinical;

-- Check view configurations mappings structures logs matrix outputs data
SELECT * FROM dm_view_clinical_efficiency LIMIT 10;
SELECT * FROM dm_view_financial_revenue;





USE dw_clinical;

-- SAFETY INITIALIZATION & CLEAN LOAD CONFIGURATION

SET FOREIGN_KEY_CHECKS = 0;

-- Refreshing existing destination entities to ensure fresh data flow parity
TRUNCATE TABLE dim_patients;
TRUNCATE TABLE dim_staff;
TRUNCATE TABLE dim_departments;
TRUNCATE TABLE dim_rooms;
TRUNCATE TABLE dim_clinical_catalog;
TRUNCATE TABLE fact_clinical_encounter;
TRUNCATE TABLE fact_financial_billing;

--  LOAD DIMENSION TABLES (Context Masters Extraction)


-- 1. Ingesting Patients Dimension with Dynamic Age Group Classification
INSERT INTO dim_patients (patient_id, patient_code, full_name, gender, age_group, blood_group, city)
SELECT 
    patient_id,
    patient_code,
    full_name,
    gender,
    -- Analytical Step: Age derived dynamically from DOB to establish reporting metrics
    CASE 
        WHEN TIMESTAMPDIFF(YEAR, date_of_birth, CURDATE()) < 18 THEN 'Pediatric (<18)'
        WHEN TIMESTAMPDIFF(YEAR, date_of_birth, CURDATE()) BETWEEN 18 AND 40 THEN 'Young Adult (18-40)'
        WHEN TIMESTAMPDIFF(YEAR, date_of_birth, CURDATE()) BETWEEN 41 AND 60 THEN 'Middle Aged (41-60)'
        ELSE 'Geriatric (>60)'
    END AS age_group,
    blood_group,
    city
FROM app_clinical.patients;

-- 2. Ingesting Staff Dimension
INSERT INTO dim_staff (staff_id, staff_code, full_name, role, designation)
SELECT staff_id, staff_code, full_name, role, designation 
FROM app_clinical.staff;

-- 3. Ingesting Departments Dimension
INSERT INTO dim_departments (department_id, department_name, department_type)
SELECT department_id, department_name, department_type 
FROM app_clinical.departments;

-- 4. Ingesting Rooms Dimension
INSERT INTO dim_rooms (room_id, room_number, room_type, daily_charge)
SELECT room_id, room_number, room_type, daily_charge 
FROM app_clinical.rooms;

-- 5. Building Consolidated Clinical Catalog Service Dimension (Cross-Selling Analysis)
-- Ingesting Medicines Data Catalog
INSERT INTO dim_clinical_catalog (item_id, item_type, item_name, category_group, standard_price)
SELECT medicine_id, 'MEDICINE', medicine_name, category, price 
FROM app_clinical.medicines;

-- Ingesting Lab Tests Data Catalog
INSERT INTO dim_clinical_catalog (item_id, item_type, item_name, category_group, standard_price)
SELECT test_id, 'LAB_TEST', test_name, test_type, price 
FROM app_clinical.lab_tests;

-- Ingesting Procedures Data Catalog
INSERT INTO dim_clinical_catalog (item_id, item_type, item_name, category_group, standard_price)
SELECT procedure_id, 'PROCEDURE', procedure_name, 'Clinical Procedure', price 
FROM app_clinical.procedures;


-- =========================================================================
-- STEP 3: LOAD FACT TABLES (Transactional Operational Aggregations)
-- =========================================================================

-- 1. Extracting Process A: Clinical Encounters Management Fact Table (Consolidating OPD & IPD)
USE dw_clinical;

-- 1. தற்காலிகமாக செக்யூரிட்டி லாக்ஸ் மற்றும் டேபிள்களை கிளியர் செய்கிறோம்
SET FOREIGN_KEY_CHECKS = 0;
TRUNCATE TABLE fact_clinical_encounter;
TRUNCATE TABLE fact_financial_billing;

-- =========================================================================
-- சரிசெய்யப்பட்ட லாஜிக் 1: CLINICAL ENCOUNTERS MANAGEMENT FACT
-- (GROUP BY மூலம் Vitals டூப்ளிகேஷன்களைத் தடுத்து 230 ரெக்கார்டுகளை மட்டும் லோட் செய்கிறோம்)
-- =========================================================================
INSERT INTO fact_clinical_encounter (
    encounter_id, patient_id, staff_id, department_id, room_id, 
    encounter_type, encounter_status, recorded_temperature, 
    recorded_pulse, recorded_spo2, recorded_weight, 
    length_of_stay_days, encounter_date
)
SELECT 
    a.appointment_id AS encounter_id,
    a.patient_id,
    a.doctor_id AS staff_id,
    a.department_id,
    adm.room_id AS room_id,
    a.patient_type AS encounter_type,
    a.status AS encounter_status,
    -- MAX() 
    MAX(v.temperature) AS recorded_temperature,
    MAX(v.pulse) AS recorded_pulse,
    MAX(v.spo2) AS recorded_spo2,
    MAX(v.weight_kg) AS recorded_weight,
    COALESCE(DATEDIFF(adm.discharge_date, adm.admit_date), 0) AS length_of_stay_days,
    a.appointment_date AS encounter_date
FROM app_clinical.appointments a
LEFT JOIN app_clinical.admissions adm ON a.appointment_id = adm.appointment_id
LEFT JOIN app_clinical.vitals v ON (a.appointment_id = v.appointment_id OR adm.admission_id = v.admission_id)
GROUP BY a.appointment_id, a.patient_id, a.doctor_id, a.department_id, adm.room_id, a.patient_type, a.status, adm.discharge_date, adm.admit_date, a.appointment_date;


-- 2: FINANCIAL PERFORMANCE FACT

INSERT INTO fact_financial_billing (
    patient_id, staff_id, item_type, billed_quantity, 
    unit_price, total_price, invoice_sub_total, 
    tax_amount, discount_applied, final_total_amount, 
    payment_status, billing_date
)
SELECT 
    inv.patient_id,
    inv.generated_by AS staff_id,
    item.item_type,
    item.quantity AS billed_quantity,
    item.unit_price,
    item.total_price,
    item.total_price AS invoice_sub_total, 
    0.00 AS tax_amount, 
    0.00 AS discount_applied,
    item.total_price AS final_total_amount, 
    inv.payment_status,
    DATE(inv.invoice_date) AS billing_date
FROM app_clinical.invoice_items item
JOIN app_clinical.invoices inv ON item.invoice_id = inv.invoice_id;

SET FOREIGN_KEY_CHECKS = 1;

--  RESTORE SECURITY CONSTRAINT CHECKERS

SET FOREIGN_KEY_CHECKS = 1;




USE dw_clinical;

-- Check record counts across DWH Layers
SELECT 'dim_patients' AS table_name, COUNT(*) AS exact_records FROM dim_patients
UNION ALL SELECT 'dim_staff', COUNT(*) FROM dim_staff
UNION ALL SELECT 'dim_clinical_catalog', COUNT(*) FROM dim_clinical_catalog
UNION ALL SELECT 'fact_clinical_encounter', COUNT(*) FROM fact_clinical_encounter
UNION ALL SELECT 'fact_financial_billing', COUNT(*) FROM fact_financial_billing;







USE dw_clinical;

-- 1. FACT LAYER RECONCILIATION CHECKS  
--  Financial Revenue Reconciliation 
SELECT 
    (SELECT SUM(total_price) FROM app_clinical.invoice_items) AS source_line_items_total,
    (SELECT SUM(final_total_amount) FROM dw_clinical.fact_financial_billing) AS dwh_fact_grand_total,
    COALESCE((SELECT SUM(total_price) FROM app_clinical.invoice_items), 0.00) - 
    COALESCE((SELECT SUM(final_total_amount) FROM dw_clinical.fact_financial_billing), 0.00) AS revenue_discrepancy_amount;


-- Encounter Record Volume Reconciliation
SELECT 
    (SELECT COUNT(*) FROM app_clinical.appointments) AS source_appointment_count,
    (SELECT COUNT(*) FROM dw_clinical.fact_clinical_encounter) AS dwh_encounter_count,
    (SELECT COUNT(*) FROM app_clinical.appointments) - 
    (SELECT COUNT(*) FROM dw_clinical.fact_clinical_encounter) AS volume_discrepancy_count;


-- 2. DIMENSION INTEGRITY & QUALITY CHECKS  
--  Check for Orphaned Facts 
SELECT 
    'Unmapped Patients in Fact' AS validation_issue,
    COUNT(*) AS flawed_rows_count
FROM dw_clinical.fact_clinical_encounter f
LEFT JOIN dw_clinical.dim_patients p ON f.patient_id = p.patient_id
WHERE p.patient_id IS NULL

UNION ALL

SELECT 
    'Unmapped Staff in Fact' AS validation_issue,
    COUNT(*) AS flawed_rows_count
FROM dw_clinical.fact_clinical_encounter f
LEFT JOIN dw_clinical.dim_staff s ON f.staff_id = s.staff_id
WHERE s.staff_id IS NULL;


-- Business Rules Validation on Calculated Fields
SELECT 
    age_group, 
    COUNT(*) AS registered_patients_count
FROM dw_clinical.dim_patients
GROUP BY age_group;


--  Length of Stay (LOS) Logic Validation
SELECT 
    COUNT(*) AS invalid_negative_los_records
FROM dw_clinical.fact_clinical_encounter
WHERE length_of_stay_days < 0;





USE dw_clinical;


--  STRUCTURAL VOLUME AUDIT
SELECT 
    'patients' AS table_name,
    (SELECT COUNT(*) FROM app_clinical.patients) AS app_db_count,
    (SELECT COUNT(*) FROM dw_clinical.dim_patients) AS dwh_count,
    ((SELECT COUNT(*) FROM app_clinical.patients) - (SELECT COUNT(*) FROM dw_clinical.dim_patients)) AS discrepancy

UNION ALL

SELECT 
    'staff',
    (SELECT COUNT(*) FROM app_clinical.staff),
    (SELECT COUNT(*) FROM dw_clinical.dim_staff),
    ((SELECT COUNT(*) FROM app_clinical.staff) - (SELECT COUNT(*) FROM dw_clinical.dim_staff))

UNION ALL

SELECT 
    'encounters_fact_grain_check',
    (SELECT COUNT(*) FROM app_clinical.appointments) AS app_db_count,
    (SELECT COUNT(*) FROM dw_clinical.fact_clinical_encounter) AS dwh_count,
    ((SELECT COUNT(*) FROM app_clinical.appointments) - (SELECT COUNT(*) FROM dw_clinical.fact_clinical_encounter)) AS discrepancy;



--  PIPELINE INTEGRITY RULE CHECK
SELECT encounter_sk, encounter_type, encounter_status
FROM dw_clinical.fact_clinical_encounter
WHERE TRIM(UPPER(encounter_type)) LIKE '%OPD%' AND room_id IS NOT NULL;


--  EXECUTIVE CLINICAL REPORTING VIEW
SELECT 
    p.gender AS Patient_Gender,
    f.encounter_type AS Care_Track,
    COUNT(f.encounter_sk) AS Total_Encounters,
    ROUND(AVG(COALESCE(f.recorded_temperature, 0.00)), 2) AS Average_Temperature,
    SUM(f.length_of_stay_days) AS Total_Bed_Days_Occupied
FROM dw_clinical.fact_clinical_encounter f
JOIN dw_clinical.dim_patients p ON f.patient_id = p.patient_id
GROUP BY p.gender, f.encounter_type
ORDER BY Total_Encounters DESC;


SELECT * FROM dim_patients;



-- DATABASE MAINTENANCE INDEXES & QUERY TUNING LAYOUT

USE app_clinical;

--  Optimization for central transactional appointments filter sequences
CREATE INDEX idx_perf_appointments_patient_type 
ON app_clinical.appointments (patient_type, appointment_date, appointment_id);

--  Optimization for transactional billing general ledgers query lines
CREATE INDEX idx_perf_invoices_revenue_ledger 
ON app_clinical.invoices (appointment_id, admission_id, total_amount);

--  Optimization for Inpatient operational admissions query tracks
CREATE INDEX idx_perf_admissions_discharge_status 
ON app_clinical.admissions (status, admit_date, discharge_date);

--  Optimization for core healthcare auditing matrix monitoring layer
CREATE INDEX idx_perf_etl_audit_logs_status 
ON app_clinical.etl_audit_logs (execution_status, procedure_name);


USE dw_clinical;

--  Optimization for Warehouse Star Architecture Fact Grain
CREATE INDEX idx_perf_fact_clinical_encounter_grain 
ON dw_clinical.fact_clinical_encounter (encounter_type, encounter_date, department_id);

--  Optimization for Financial Performance Metrics Matrix
CREATE INDEX idx_perf_fact_financial_billing_category 
ON dw_clinical.fact_financial_billing (item_type, billing_date);
