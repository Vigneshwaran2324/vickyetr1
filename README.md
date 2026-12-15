Clinical Resource Analytics & Enterprise Data Warehouse

An end-to-end Healthcare Data Engineering & Analytics project built with MySQL 8.0+, Automated ETL Stored Procedures, and Power BI. This platform transforms raw, unstructured hospital records into a normalized operational database, a multidimensional Star Schema Data Warehouse, and executive Data Marts for clinical and financial reporting.

Project Architecture (Three-Tier Data Lifecycle)

To ensure zero data loss, strict referential integrity, and high-speed analytical querying, data flows sequentially through three isolated database layers:

Staging Tier (stg_clinical) — Raw ingestion workspace for untrusted source datasets, initial bulk loading, and baseline data cleansing.

Application Layer (app_clinical) — Production OLTP relational schema comprising 17 normalized tables (Master, Lookup, and Transactional) enforced with Primary/Foreign Keys, indexing, and XOR encounter constraints (ensuring clinical care records map strictly to either OPD or IPD).

Data Warehouse & Data Mart Tier (dw_clinical) — Multidimensional Star Schema (Dimensions & Fact tables) powering executive analytical views for department efficiency, ward occupancy, doctor revenue contribution, and financial billing reconciliation.

Entity-Relationship & Star Schema Diagram

Repository Structure

├── clinical_analysis.sql                             # Staging layer (stg_clinical) schema, load & audit queries
├── clinical_analysis_app.sql                         # Application OLTP layer (app_clinical), indexing & reconciliation
├── clinical_analysis_dw.sql                          # Data Warehouse (dw_clinical) Star Schema (Dims & Facts)
├── clinical_analysis_dm.sql                          # Analytical Data Mart views & financial snapshot tables
├── clinical_analysis_etl_scripts.sql                 # End-to-end Staging -> App -> DW migration scripts
├── stored_procedure.sql                              # Automated ETL stored procedures & audit logging (etl_audit_logs)
├── er_diagram.png                                    # Visual ER & Star Schema diagram
├── er_diagram.png.mwb                                # MySQL Workbench model file
├── Clinical Resource Analytics Dataset - hm.csv      # Raw clinical dataset (CSV)
├── Clinical Resource Analytics Dataset - hm.xlsx     # Raw clinical dataset (Excel)
├── clinical_resource_technical_documentation.docx    # Full Technical Architecture Manual
├── clinical_resource_anlytics_dashboard.zip          # Power BI dashboard & screenshots archive
├── clinical resource analytics.zip                   # Complete project bundle archive
└── README.md                                         # Project documentation


Key Technical Highlights

17-Table Relational Design: Clean separation of Master (patients, staff), Lookup (departments, rooms, procedures, lab_tests, medicines), and Transactional (appointments, admissions, vitals, lab_orders, prescriptions, invoices, etc.) tables.

Automated ETL Orchestration (stored_procedure.sql):

sp_etl_staging_to_app() — Incremental, fault-isolated ingestion across all 17 tables using INSERT IGNORE and SQLEXCEPTION handlers.

sp_etl_opd_data_validation_cleansing() & sp_etl_ipd_data_validation_cleansing() — Standardizes OPD/IPD text casing, resolves missing statuses, and flags date anomalies.

sp_etl_app_to_warehouse_loading() — Dynamically computes patient age_group brackets, consolidates clinical catalogs, and aggregates grain-safe fact tables (fact_clinical_encounter, fact_financial_billing).

sp_master_run_entire_etl_pipeline() — Single-call master orchestrator with real-time execution tracking in app_clinical.etl_audit_logs.

Analytical Data Marts (clinical_analysis_dm.sql):

Clinical Department Efficiency Profiler (visit volume, avg temperature, SpO2, Length of Stay)

Patient Demographic Risk Matrix (age group & gender breakdown)

Executive Revenue Flow & Doctor Revenue Contribution

IPD Ward Occupancy & Patient Loyalty Utilization

Zero-Discrepancy Reconciliation: Built-in audit queries verify row counts and financial totals across Staging, App, Data Warehouse, and Data Mart layers.

Tools & Technologies

Database & ETL: MySQL 8.0+, Stored Procedures, Views, Indexing, Star Schema Modeling

Business Intelligence: Microsoft Power BI, DAX, Interactive Dashboards

Data Modeling & Docs: MySQL Workbench (.mwb), Microsoft Excel, Technical Documentation

How to Run

Execute SQL Scripts in Order (MySQL Workbench or CLI):

clinical_analysis.sql (Creates stg_clinical)

clinical_analysis_app.sql (Creates app_clinical)

clinical_analysis_dw.sql (Creates dw_clinical)

stored_procedure.sql (Deploys ETL procedures & audit logs)

clinical_analysis_dm.sql (Creates Data Mart analytical views)

Run the Master ETL Pipeline:

CALL app_clinical.sp_master_run_entire_etl_pipeline();
SELECT * FROM app_clinical.etl_audit_logs;


Explore the Dashboard: Extract clinical_resource_anlytics_dashboard.zip and open the .pbix file in Power BI Desktop.
