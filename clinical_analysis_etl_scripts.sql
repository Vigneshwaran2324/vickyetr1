
-- Automated SQL script for Staging -> App DB -> Data Warehouse migration


SET FOREIGN_KEY_CHECKS = 0;

-- 1. Purge mapping handlers if saved previously in schema buffer
DROP PROCEDURE IF EXISTS sp_run_staging_to_app_etl;
DROP PROCEDURE IF EXISTS sp_run_app_to_dwh_etl;

--  DIRECT RAW DATA INJECTION MIGRATION

--  Patients Table Exact Column Inject Target Mapping
TRUNCATE TABLE app_clinical.patients;
INSERT INTO app_clinical.patients (patient_id, patient_code, full_name, date_of_birth, gender, phone, email, national_id, address, city, blood_group, weight_kg, height_cm)
SELECT patient_id, patient_code, full_name, date_of_birth, gender, phone, email, national_id, address, city, blood_group, weight_kg, height_cm 
FROM stg_clinical.patients;

--  Staff Table Strict Direct Core Field Parameters Map 
TRUNCATE TABLE app_clinical.staff;
INSERT INTO app_clinical.staff (staff_id, staff_code, full_name, role, designation, department_id, phone, email, license_number, status, date_joined, username)
SELECT staff_id, staff_code, full_name, role, designation, department_id, phone, email, license_number, status, date_joined, username 
FROM stg_clinical.staff;

--  Departments Data Schema Mapping Ingestion Line
TRUNCATE TABLE app_clinical.departments;
INSERT INTO app_clinical.departments (department_id, department_name, department_type, is_active)
SELECT department_id, department_name, department_type, is_active 
FROM stg_clinical.departments;

--  Appointments Data Pipeline Separation Explicit Columns Map 
TRUNCATE TABLE app_clinical.appointments;
INSERT INTO app_clinical.appointments (appointment_id, patient_id, doctor_id, department_id, appointment_date, appointment_time, appointment_type, consultation_type, patient_type, severity, reason_for_visit, diagnosis_notes, status, created_at)
SELECT appointment_id, patient_id, doctor_id, department_id, appointment_date, appointment_time, appointment_type, consultation_type, patient_type, severity, reason_for_visit, diagnosis_notes, status, created_at 
FROM stg_clinical.appointments;

--  Admissions Target Transaction Data Stream Sync 
TRUNCATE TABLE app_clinical.admissions;
INSERT INTO app_clinical.admissions (admission_id, patient_id, doctor_id, room_id, appointment_id, admit_date, discharge_date, discharge_summary, status)
SELECT admission_id, patient_id, doctor_id, room_id, appointment_id, admit_date, discharge_date, discharge_summary, status 
FROM stg_clinical.admissions;


--  APP DB TO DATA WAREHOUSE MIGRATION DATA STREAM 
-- Load Dimension Data Matrix: dim_patients
TRUNCATE TABLE dw_clinical.dim_patients;
INSERT INTO dw_clinical.dim_patients (patient_id, patient_code, full_name, gender, age_group, blood_group, city)
SELECT 
    patient_id,
    patient_code,
    full_name,
    gender,
    CASE 
        WHEN TIMESTAMPDIFF(YEAR, date_of_birth, CURDATE()) < 18 THEN 'Pediatric (<18)'
        WHEN TIMESTAMPDIFF(YEAR, date_of_birth, CURDATE()) BETWEEN 18 AND 40 THEN 'Young Adult (18-40)'
        WHEN TIMESTAMPDIFF(YEAR, date_of_birth, CURDATE()) BETWEEN 41 AND 60 THEN 'Middle Aged (41-60)'
        ELSE 'Geriatric (>60)'
    END AS age_group,
    blood_group,
    city
FROM app_clinical.patients;

-- Load Dimension Staff Metadata Lookups Matrix
TRUNCATE TABLE dw_clinical.dim_staff;
INSERT INTO dw_clinical.dim_staff (staff_id, staff_code, full_name, role, designation)
SELECT staff_id, staff_code, full_name, role, designation 
FROM app_clinical.staff;

-- Load Dimension Departments Mapping Frameworks
TRUNCATE TABLE dw_clinical.dim_departments;
INSERT INTO dw_clinical.dim_departments (department_id, department_name, department_type)
SELECT department_id, department_name, department_type 
FROM app_clinical.departments;

-- Load Clinical Fact Encounters Aggregate Analytical Snapshot
TRUNCATE TABLE dw_clinical.fact_clinical_encounter;
INSERT INTO dw_clinical.fact_clinical_encounter (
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

-- Safe checks validation reset trigger parameters line
SET FOREIGN_KEY_CHECKS = 1;


--  FINAL SEPARATION REPORT WITH ACCURATE UNION GRAND TOTAL
(
    SELECT  
        d.department_name AS department_name,
        COUNT(DISTINCT CASE WHEN TRIM(UPPER(a.patient_type)) LIKE '%OPD%' THEN a.appointment_id END) AS total_opd_patients,
        COUNT(DISTINCT CASE WHEN TRIM(UPPER(a.patient_type)) LIKE '%IPD%' THEN a.appointment_id END) AS total_ipd_patients,
        COALESCE(SUM(inv.total_amount), 0) AS total_revenue_generated,
        0 AS is_grand_total 
    FROM app_clinical.departments d
    LEFT JOIN app_clinical.appointments a ON d.department_id = a.department_id
    LEFT JOIN app_clinical.invoices inv ON a.appointment_id = inv.appointment_id
    GROUP BY d.department_id, d.department_name
)
UNION ALL
(
    SELECT  
        'Grand Total' AS department_name,
        COUNT(DISTINCT CASE WHEN TRIM(UPPER(a.patient_type)) LIKE '%OPD%' THEN a.appointment_id END) AS total_opd_patients,
        COUNT(DISTINCT CASE WHEN TRIM(UPPER(a.patient_type)) LIKE '%IPD%' THEN a.appointment_id END) AS total_ipd_patients,
        COALESCE(SUM(inv.total_amount), 0) AS total_revenue_generated,
        1 AS is_grand_total
    FROM app_clinical.departments d
    LEFT JOIN app_clinical.appointments a ON d.department_id = a.department_id
    LEFT JOIN app_clinical.invoices inv ON a.appointment_id = inv.appointment_id
)
ORDER BY 
    is_grand_total ASC,               
    total_revenue_generated DESC; 