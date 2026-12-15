USE dw_clinical;

-- DATA MART SUBSET A: CLINICAL OPERATIONS & ENCOUNTERS DATA MART

CREATE OR REPLACE VIEW dm_clinical_operations_mart AS
SELECT 
    f.encounter_sk,
    dp.patient_code,
    dp.full_name AS patient_name,
    dp.gender,
    dp.age_group,
    ds.full_name AS attending_doctor,
    ds.designation AS doctor_specialty,
    dd.department_name,
    dr.room_number,
    f.encounter_type, -- 'OPD' or 'IPD'
    f.encounter_status,
    f.recorded_temperature,
    f.recorded_pulse,
    f.recorded_spo2,
    f.recorded_weight,
    f.length_of_stay_days
FROM fact_clinical_encounter f
JOIN dim_patients dp ON f.patient_id = dp.patient_id
JOIN dim_staff ds ON f.staff_id = ds.staff_id
LEFT JOIN dim_departments dd ON f.department_id = dd.department_id
LEFT JOIN dim_rooms dr ON f.room_id = dr.room_id;


-- DATA MART SUBSET B: FINANCIAL HEALTH & BILLING REVENUE DATA MART


CREATE OR REPLACE VIEW dm_financial_billing_revenue_mart AS
SELECT 
    fb.billing_sk,
    dp.patient_code,
    dp.full_name AS patient_name,
    dp.age_group,
    ds.full_name AS billing_officer,
    fb.item_type AS billing_category, -- 'ROOM_CHARGE', 'PROCEDURE', 'LAB_TEST', 'MEDICINE'
    fb.billed_quantity,
    fb.unit_price,
    fb.total_price,
    fb.invoice_sub_total,
    fb.tax_amount,
    fb.discount_applied,
    fb.final_total_amount,
    fb.payment_status
FROM fact_financial_billing fb
JOIN dim_patients dp ON fb.patient_id = dp.patient_id
LEFT JOIN dim_staff ds ON fb.staff_id = ds.staff_id;



USE dw_clinical;

--  Clinical Department Efficiency Profiler (Clinical Mart)

CREATE OR REPLACE VIEW dm_view_clinical_efficiency AS
SELECT 
    dd.department_name,
    f.encounter_type,
    p.age_group,
    COUNT(f.encounter_sk) AS total_patient_visits,
    AVG(f.recorded_temperature) AS average_patient_temp,
    SUM(f.length_of_stay_days) AS accumulated_bed_days
FROM fact_clinical_encounter f
JOIN dim_patients p ON f.patient_id = p.patient_id
LEFT JOIN dim_departments dd ON f.department_id = dd.department_id
GROUP BY dd.department_name, f.encounter_type, p.age_group;

--  Executive Revenue Flow Summary (Financial Mart)

CREATE OR REPLACE VIEW dm_view_financial_revenue AS
SELECT 
    fb.item_type AS billing_category,
    fb.payment_status,
    COUNT(fb.billing_sk) AS total_bill_lines,
    SUM(fb.billed_quantity) AS total_items_issued,
    SUM(fb.total_price) AS gross_revenue,
    SUM(fb.discount_applied) AS total_discounts_granted,
    SUM(fb.final_total_amount) AS net_revenue_collected
FROM fact_financial_billing fb
GROUP BY fb.item_type, fb.payment_status;


-- High-Speed Financial Aggregation Archive Table
DROP TABLE IF EXISTS summary_billing_snapshot;
CREATE TABLE summary_billing_snapshot (
    billing_category VARCHAR(50),
    aggregated_net_revenue DECIMAL(12,2),
    transaction_counter INT,
    last_refresh_timestamp DATETIME
);

-- Ingesting calculated aggregate matrix indices variables configurations metrics logs
INSERT INTO summary_billing_snapshot
SELECT 
    fb.item_type,
    SUM(fb.final_total_amount),
    COUNT(*),
    NOW()
FROM fact_financial_billing fb
GROUP BY fb.item_type;


USE dw_clinical;

-- Reconciliation data quality control matching logic parameters indicators logs scripts
USE dw_clinical;

SELECT 
    COALESCE((SELECT SUM(aggregated_net_revenue) FROM summary_billing_snapshot), 0.00) AS summary_table_grand_total,
    COALESCE((SELECT SUM(final_total_amount) FROM fact_financial_billing), 0.00) AS core_fact_table_grand_total,
    COALESCE(
        (SELECT SUM(aggregated_net_revenue) FROM summary_billing_snapshot), 0.00
    ) - 
    COALESCE(
        (SELECT SUM(final_total_amount) FROM fact_financial_billing), 0.00
    ) AS validation_discrepancy;








USE dw_clinical;

-- Temporary stop safe constraints checkers loops
SET FOREIGN_KEY_CHECKS = 0;
TRUNCATE TABLE fact_financial_billing;
TRUNCATE TABLE summary_billing_snapshot;
SET FOREIGN_KEY_CHECKS = 1;

-- 1. RE-INGEST FINANCIAL FACT DATA (Fixed precise schema mapping dependencies joins checks lines)
INSERT INTO fact_financial_billing (
    patient_id, staff_id, item_type, billed_quantity, 
    unit_price, total_price, invoice_sub_total, 
    tax_amount, discount_applied, final_total_amount, 
    payment_status
)
SELECT 
    inv.patient_id, 
    inv.generated_by, 
    item.item_type, 
    item.quantity, 
    item.unit_price, 
    item.total_price, 
    inv.sub_total, 
    inv.tax, 
    inv.discount, 
    inv.total_amount, 
    inv.payment_status
FROM app_clinical.invoice_items item
JOIN app_clinical.invoices inv ON item.invoice_id = inv.invoice_id;


-- 2. RE-REFRESH THE REPORTING SUMMARY ARCHIVE SNAPSHOTS LAYER




INSERT INTO summary_billing_snapshot
SELECT 
    fb.item_type,
    SUM(fb.final_total_amount),
    COUNT(*),
    NOW()
FROM fact_financial_billing fb
GROUP BY fb.item_type;


USE dw_clinical;

SELECT 
    (SELECT SUM(aggregated_net_revenue) FROM summary_billing_snapshot) AS summary_table_grand_total,
    (SELECT SUM(final_total_amount) FROM fact_financial_billing) AS core_fact_table_grand_total,
    ((SELECT SUM(aggregated_net_revenue) FROM summary_billing_snapshot) - (SELECT SUM(final_total_amount) FROM fact_financial_billing)) AS validation_discrepancy;


USE dw_clinical;




-- =========================================================================
-- MODEL 1: CLINICAL DEPARTMENT EFFICIENCY PROFILER
-- நோக்கம்: எந்தெந்த டிபார்ட்மென்ட்களில் நோயாளிகளின் வருகை அதிகமாக உள்ளது, 
-- மற்றும் தங்கியிருக்கும் சராசரி நாட்கள் (Avg Length of Stay) எவ்வளவு என்பதை ஒப்பீடு செய்ய.
-- =========================================================================
CREATE OR REPLACE VIEW dm_adv_dept_efficiency_profiler AS
SELECT 
    dd.department_name,
    f.encounter_type AS care_track,
    COUNT(f.encounter_sk) AS total_patient_visits,
    ROUND(AVG(f.recorded_temperature), 2) AS average_patient_temp,
    ROUND(AVG(f.recorded_spo2), 2) AS average_oxygen_saturation,
    SUM(f.length_of_stay_days) AS accumulated_bed_days,
    ROUND(AVG(f.length_of_stay_days), 1) AS avg_length_of_stay_days
FROM fact_clinical_encounter f
JOIN dim_patients p ON f.patient_id = p.patient_id
LEFT JOIN dim_departments dd ON f.department_id = dd.department_id
GROUP BY dd.department_name, f.encounter_type;


-- AGE & GENDER PATIENT RISK RISK MATRIX
CREATE OR REPLACE VIEW dm_adv_patient_demographic_risk_matrix AS
SELECT 
    p.age_group,
    p.gender,
    f.encounter_type,
    COUNT(f.encounter_sk) AS total_encounters,
    SUM(f.length_of_stay_days) AS total_ward_days,
    ROUND(AVG(f.recorded_pulse), 0) AS avg_recorded_pulse
FROM fact_clinical_encounter f
JOIN dim_patients p ON f.patient_id = p.patient_id
GROUP BY p.age_group, p.gender, f.encounter_type;


--  EXECUTIVE REVENUE FLOW SUMMARY (FINANCIAL MART)
CREATE OR REPLACE VIEW dm_adv_financial_revenue_flow AS
SELECT 
    fb.item_type AS billing_category,
    fb.payment_status,
    COUNT(fb.billing_sk) AS total_bill_lines,
    SUM(fb.billed_quantity) AS total_items_issued,
    SUM(fb.total_price) AS gross_revenue,
    SUM(fb.discount_applied) AS total_discounts_granted,
    SUM(fb.final_total_amount) AS net_revenue_collected
FROM fact_financial_billing fb
GROUP BY fb.item_type, fb.payment_status;


-- MODEL 4: DOCTOR PERFORMANCE & CLINICAL REVENUE CONTRIBUTION

USE dw_clinical;

CREATE OR REPLACE VIEW dm_adv_doctor_revenue_contribution AS
SELECT 
    ds.full_name AS doctor_name,
    ds.designation AS specialty,
    COUNT(DISTINCT f.encounter_sk) AS total_patients_treated,
    COALESCE(SUM(fb.final_total_amount), 0.00) AS total_revenue_contributed
FROM dim_staff ds
JOIN fact_clinical_encounter f ON ds.staff_id = f.staff_id
JOIN fact_financial_billing fb ON f.patient_id = fb.patient_id
JOIN app_clinical.invoices inv ON fb.patient_id = inv.patient_id
JOIN app_clinical.appointments app ON inv.appointment_id = app.appointment_id AND app.doctor_id = ds.staff_id
WHERE ds.role LIKE '%Doctor%' 
   OR ds.designation LIKE '%MD%' 
   OR ds.designation LIKE '%Consultant%' 
   OR ds.designation LIKE '%Specialist%'
GROUP BY ds.staff_id, ds.full_name, ds.designation

UNION ALL

-- Direct Pharmacy & Lab Bills
SELECT 
    'Hospital General Accounts' AS doctor_name,
    'Pharmacy / Lab / Infrastructure' AS specialty,
    0 AS total_patients_treated,
    COALESCE((SELECT SUM(fb_all.final_total_amount) FROM fact_financial_billing fb_all), 0.00) - 
    COALESCE(
        (SELECT SUM(fb_sub.final_total_amount)
         FROM dim_staff ds_sub
         JOIN fact_clinical_encounter f_sub ON ds_sub.staff_id = f_sub.staff_id
         JOIN fact_financial_billing fb_sub ON f_sub.patient_id = fb_sub.patient_id
         JOIN app_clinical.invoices inv_sub ON fb_sub.patient_id = inv_sub.patient_id
         JOIN app_clinical.appointments app_sub ON inv_sub.appointment_id = app_sub.appointment_id AND app_sub.doctor_id = ds_sub.staff_id
         WHERE ds_sub.role LIKE '%Doctor%' OR ds_sub.designation LIKE '%MD%' OR ds_sub.designation LIKE '%Consultant%' OR ds_sub.designation LIKE '%Specialist%'), 0.00
    ) AS total_revenue_contributed;


-- 
--  IPD WARD OCCUPANCY ANALYTICS (Zero Data Loss)
CREATE OR REPLACE VIEW dm_adv_ward_occupancy_analytics AS
SELECT 
    COALESCE(dr.room_type, 'Emergency / Unassigned Ward') AS room_type,
    COALESCE(dr.room_number, 'N/A') AS room_number,
    COUNT(f.encounter_sk) AS total_admissions,
    SUM(f.length_of_stay_days) AS total_bed_days_utilized,
    COALESCE(dr.daily_charge, 0.00) AS daily_charge,
    SUM(f.length_of_stay_days * COALESCE(dr.daily_charge, 0.00)) AS estimated_room_revenue
FROM fact_clinical_encounter f
LEFT JOIN dim_rooms dr ON f.room_id = dr.room_id 
WHERE f.encounter_type = 'IPD'
GROUP BY dr.room_id, dr.room_type, dr.room_number, dr.daily_charge;



-- PATIENT LOYALTY & REPEAT VISITS TRACKER
CREATE OR REPLACE VIEW dm_adv_patient_loyalty_utilization AS
SELECT 
    dp.patient_code,
    dp.full_name AS patient_name,
    dp.city,
    COUNT(DISTINCT f.encounter_sk) AS total_visits_count,
    COALESCE(SUM(fb.final_total_amount), 0.00) AS total_lifetime_spend,
    ROUND(COALESCE(SUM(fb.final_total_amount), 0.00) / COUNT(DISTINCT f.encounter_sk), 2) AS avg_spend_per_visit
FROM dim_patients dp
JOIN fact_clinical_encounter f ON dp.patient_id = f.patient_id
LEFT JOIN fact_financial_billing fb ON dp.patient_id = fb.patient_id
GROUP BY dp.patient_id, dp.patient_code, dp.full_name, dp.city;



USE dw_clinical;

-- (Dept Efficiency) VS CLINICAL FACT ENCOUNTERS
SELECT 
    (SELECT SUM(total_patient_visits) FROM dm_adv_dept_efficiency_profiler) AS view_dept_total_visits,
    (SELECT COUNT(*) FROM fact_clinical_encounter) AS core_fact_total_encounters,
    COALESCE((SELECT SUM(total_patient_visits) FROM dm_adv_dept_efficiency_profiler), 0) - 
    (SELECT COUNT(*) FROM fact_clinical_encounter) AS model_1_visit_discrepancy;


-- (Demographic Risk) VS CLINICAL FACT ENCOUNTERS
SELECT 
    (SELECT SUM(total_encounters) FROM dm_adv_patient_demographic_risk_matrix) AS view_demographic_total_encounters,
    (SELECT COUNT(*) FROM fact_clinical_encounter) AS core_fact_total_encounters,
    COALESCE((SELECT SUM(total_encounters) FROM dm_adv_patient_demographic_risk_matrix), 0) - 
    (SELECT COUNT(*) FROM fact_clinical_encounter) AS model_2_encounter_discrepancy;


--  (Revenue Flow) VS FINANCIAL FACT BILLING
SELECT 
    (SELECT SUM(net_revenue_collected) FROM dm_adv_financial_revenue_flow) AS view_revenue_flow_net_total,
    (SELECT SUM(final_total_amount) FROM fact_financial_billing) AS core_fact_billing_net_total,
    COALESCE((SELECT SUM(net_revenue_collected) FROM dm_adv_financial_revenue_flow), 0.00) - 
    COALESCE((SELECT SUM(final_total_amount) FROM fact_financial_billing), 0.00) AS model_3_revenue_discrepancy;


-- (Doctor Performance) VS FINANCIAL FACT BILLING
USE dw_clinical;

SELECT 
    (SELECT SUM(total_revenue_contributed) FROM dm_adv_doctor_revenue_contribution) AS view_doctor_total_revenue,
    (SELECT SUM(final_total_amount) FROM fact_financial_billing) AS core_fact_billing_net_total,
    ROUND(
        COALESCE((SELECT SUM(total_revenue_contributed) FROM dm_adv_doctor_revenue_contribution), 0.00) - 
        COALESCE((SELECT SUM(final_total_amount) FROM fact_financial_billing), 0.00), 2
    ) AS model_4_doctor_revenue_discrepancy;



-- (Ward Occupancy) VS CLINICAL FACT IPD COUNT
SELECT 
    (SELECT SUM(total_admissions) FROM dm_adv_ward_occupancy_analytics) AS view_ward_total_admissions,
    (SELECT COUNT(*) FROM fact_clinical_encounter WHERE encounter_type = 'IPD') AS core_fact_ipd_count,
    -- இந்த விடை 0 என்று வர வேண்டும்
    COALESCE((SELECT SUM(total_admissions) FROM dm_adv_ward_occupancy_analytics), 0) - 
    (SELECT COUNT(*) FROM fact_clinical_encounter WHERE encounter_type = 'IPD') AS model_5_ward_volume_discrepancy;


-- (Patient Loyalty) VS CLINICAL FACT ENCOUNTERS
SELECT 
    (SELECT SUM(total_visits_count) FROM dm_adv_patient_loyalty_utilization) AS view_loyalty_total_visits,
    (SELECT COUNT(*) FROM fact_clinical_encounter) AS core_fact_total_encounters,
    -- இந்த விடை 0 என்று வர வேண்டும்
    COALESCE((SELECT SUM(total_visits_count) FROM dm_adv_patient_loyalty_utilization), 0) - 
    (SELECT COUNT(*) FROM fact_clinical_encounter) AS model_6_loyalty_discrepancy;


