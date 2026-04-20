=============================================================
--           Hospital Management System - Project Queries
=============================================================

USE HospitalManagementSystem;
GO

-------------------------------------------------------------
-- Q1: Patient Registry View
-------------------------------------------------------------
CREATE OR ALTER VIEW vw_PatientRegistry AS
SELECT 
    patient_id AS PatientID,
    CONCAT(first_name, ' ', last_name) AS FullName,
    gender AS Gender,
    date_of_birth AS DOB,
    CASE 
        WHEN CHARINDEX(' ', address) > 0 
        THEN SUBSTRING(
                address, 
                CHARINDEX(' ', address) + 1, 
                CHARINDEX(' ', address + ' ', CHARINDEX(' ', address) + 1) - CHARINDEX(' ', address) - 1
             )
        ELSE address 
    END AS City,
    contact_number AS Phone,
    registration_date AS RegistrationDate,
    DATEDIFF(YEAR, date_of_birth, GETDATE()) - 
        CASE 
            WHEN FORMAT(GETDATE(), 'MMdd') < FORMAT(date_of_birth, 'MMdd')
            THEN 1 ELSE 0 
        END AS PatientAge
FROM patients_import;
GO

-- Display Q1 results
SELECT 'Q1: Top 20 Newest Patients' AS QueryTitle;
SELECT TOP 20 * FROM vw_PatientRegistry ORDER BY RegistrationDate DESC;
GO

-------------------------------------------------------------
-- Q2: Daily Doctor Schedule View 
-------------------------------------------------------------
CREATE OR ALTER VIEW vw_DailyDoctorSchedule AS
SELECT
    CONCAT(d.first_name, ' ', d.last_name) AS DoctorName,
    ISNULL(dept.department_name, d.hospital_branch) AS DepartmentName,
    CONVERT(VARCHAR(5), a.appointment_time, 108) AS AppointmentTime,
    CONCAT(p.first_name, ' ', p.last_name) AS PatientName,
    a.status AS AppointmentStatus,
    a.appointment_date  
FROM appointments_import a
LEFT JOIN doctors_import d ON a.doctor_id = d.doctor_id
LEFT JOIN departments_import dept ON d.specialization = dept.department_name
LEFT JOIN patients_import p ON a.patient_id = p.patient_id
WHERE a.appointment_date = (SELECT MAX(appointment_date) FROM appointments_import);
GO

-- Display Q2 results 
SELECT 'Q2: Daily Doctor Schedule (Last Day)' AS QueryTitle;
SELECT * FROM vw_DailyDoctorSchedule ORDER BY DoctorName, AppointmentTime;
GO

-------------------------------------------------------------
-- Q2: Daily Appointments Schedule (Per Doctor)
-------------------------------------------------------------
SELECT 'Q2: Daily Appointments for Specific Doctor' AS QueryTitle;

DECLARE @DoctorID VARCHAR(10) = 'D009';   -- Write DodtorID
DECLARE @SearchDate DATE = '2023-08-09';  -- Write Date

SELECT
    CONCAT(d.first_name, ' ', d.last_name) AS DoctorName,
    ISNULL(dept.department_name, d.hospital_branch) AS DepartmentName,
    CONVERT(VARCHAR(5), a.appointment_time, 108) AS AppointmentTime,
    CONCAT(p.first_name, ' ', p.last_name) AS PatientName,
    a.status AS AppointmentStatus
FROM appointments_import a
LEFT JOIN doctors_import d ON a.doctor_id = d.doctor_id
LEFT JOIN departments_import dept ON d.specialization = dept.department_name
LEFT JOIN patients_import p ON a.patient_id = p.patient_id
WHERE a.doctor_id = @DoctorID
  AND a.appointment_date = @SearchDate
ORDER BY a.appointment_time;
GO

-------------------------------------------------------------
-- Q3: No-Show Rate Per Department
-------------------------------------------------------------
SELECT 'Q3: No-Show Rate Per Department (Last 3 Months)' AS QueryTitle;
SELECT 
    ISNULL(dept.department_name, 'No Department') AS DepartmentName,
    COUNT(a.appointment_id) AS TotalAppointments,
    SUM(CASE WHEN LOWER(a.status) = 'no-show' THEN 1 ELSE 0 END) AS NoShows,
    CAST(
        SUM(CASE WHEN LOWER(a.status) = 'no-show' THEN 1.0 ELSE 0 END) * 100 
        / COUNT(a.appointment_id)
        AS DECIMAL(5,2)
    ) AS NoShowRate
FROM appointments_import a
LEFT JOIN doctors_import doc ON a.doctor_id = doc.doctor_id
LEFT JOIN departments_import dept ON doc.hospital_branch = dept.hospital_branch
WHERE a.appointment_date >= DATEADD(MONTH, -3, 
        (SELECT MAX(appointment_date) FROM appointments_import)
    )
GROUP BY ISNULL(dept.department_name, 'No Department')
ORDER BY NoShowRate DESC;
GO

-------------------------------------------------------------
-- Q4: Patient Visit Summary View
-------------------------------------------------------------
CREATE OR ALTER VIEW vw_PatientVisitSummary AS
WITH PatientLastVisit AS (
    SELECT 
        a.patient_id,
        COUNT(a.appointment_id) AS TotalVisits,
        MAX(a.appointment_date) AS LastVisitDate
    FROM appointments_import a
    GROUP BY a.patient_id
),
LastAppointmentDetails AS (
    SELECT 
        a.patient_id,
        a.appointment_id,
        a.appointment_date,
        CONCAT(d.first_name, ' ', d.last_name) AS LastDoctorSeen,
        t.description AS LastDiagnosis,
        ROW_NUMBER() OVER (
            PARTITION BY a.patient_id 
            ORDER BY a.appointment_date DESC, a.appointment_time DESC
        ) AS rn
    FROM appointments_import a
    LEFT JOIN doctors_import d ON a.doctor_id = d.doctor_id
    LEFT JOIN treatments_import t ON a.appointment_id = t.appointment_id
)
SELECT 
    plv.patient_id,
    plv.TotalVisits,
    plv.LastVisitDate,
    lad.LastDoctorSeen,
    ISNULL(lad.LastDiagnosis, 'No Diagnosis') AS LastDiagnosis
FROM PatientLastVisit plv
LEFT JOIN LastAppointmentDetails lad 
    ON plv.patient_id = lad.patient_id AND lad.rn = 1;
GO

-- Display Q4 results
SELECT 'Q4: Patient Visit Summary' AS QueryTitle;
SELECT * FROM vw_PatientVisitSummary ORDER BY TotalVisits DESC;
GO

-------------------------------------------------------------
-- Q5: Repeat Visitors (More than 4 visits in last 6 months)
-------------------------------------------------------------
SELECT 'Q5: Repeat Visitors (Last 6 Months)' AS QueryTitle;
SELECT 
    CONCAT(p.first_name, ' ', p.last_name) AS PatientName,
    p.contact_number AS Phone,
    COUNT(a.appointment_id) AS TotalVisits,
    MAX(a.appointment_date) AS LastVisitDate
FROM appointments_import a
JOIN patients_import p ON a.patient_id = p.patient_id
WHERE a.appointment_date >= DATEADD(MONTH, -6, 
        (SELECT MAX(appointment_date) FROM appointments_import)
    )
GROUP BY p.patient_id, p.first_name, p.last_name, p.contact_number
HAVING COUNT(a.appointment_id) > 4
ORDER BY TotalVisits DESC;
GO


-------------------------------------------------------------
-- Q6: Prescription Analytics (Top 10 Medications)
-------------------------------------------------------------
SELECT 'Q6: Top 10 Most Prescribed Medications (Last 90 Days)' AS QueryTitle;

WITH PrescriptionCounts AS (
    SELECT 
        pr.medication_name,
        COUNT(pr.prescription_id) AS PrescriptionsCount,
        dept.department_name,
        ROW_NUMBER() OVER (
            PARTITION BY pr.medication_name 
            ORDER BY COUNT(pr.prescription_id) DESC
        ) AS rn
    FROM Prescription pr
    LEFT JOIN doctors_import d ON pr.doctor_id = d.doctor_id
    LEFT JOIN departments_import dept ON d.specialization = dept.department_name
    WHERE pr.prescription_date >= DATEADD(DAY, -90, '2023-12-31')
    GROUP BY pr.medication_name, dept.department_name
)
SELECT TOP 10
    medication_name AS MedicationName,
    SUM(PrescriptionsCount) AS PrescriptionsCount,
    MAX(CASE WHEN rn = 1 THEN department_name END) AS MostPrescribedDepartment
FROM PrescriptionCounts
GROUP BY medication_name
ORDER BY PrescriptionsCount DESC;
GO

-- Bonus: Create View for Top Medications
CREATE OR ALTER VIEW vw_TopMedications_Last90Days AS
WITH PrescriptionCounts AS (
    SELECT 
        pr.medication_name,
        COUNT(pr.prescription_id) AS PrescriptionsCount,
        dept.department_name,
        ROW_NUMBER() OVER (
            PARTITION BY pr.medication_name 
            ORDER BY COUNT(pr.prescription_id) DESC
        ) AS rn
    FROM Prescription pr
    LEFT JOIN doctors_import d ON pr.doctor_id = d.doctor_id
    LEFT JOIN departments_import dept ON d.specialization = dept.department_name
    WHERE pr.prescription_date >= DATEADD(DAY, -90, '2023-12-31')
    GROUP BY pr.medication_name, dept.department_name
)
SELECT TOP 10
    medication_name AS MedicationName,
    SUM(PrescriptionsCount) AS PrescriptionsCount,
    MAX(CASE WHEN rn = 1 THEN department_name END) AS MostPrescribedDepartment
FROM PrescriptionCounts
GROUP BY medication_name
ORDER BY PrescriptionsCount DESC;
GO

-- Display View Results
SELECT 'Q6 Bonus: Top 10 Medications (Last 90 Days)' AS QueryTitle;
SELECT * FROM vw_TopMedications_Last90Days;
GO

-------------------------------------------------------------
-- Q7: Lab Test Turnaround Time
-------------------------------------------------------------
SELECT 'Q7: Lab Test Turnaround Time (Last 30 Days)' AS QueryTitle;

SELECT 
    t.treatment_type AS TestName,
    AVG(DATEDIFF(HOUR, a.appointment_date, t.treatment_date)) AS AvgTurnaroundHours
FROM treatments_import t
JOIN appointments_import a ON t.appointment_id = a.appointment_id
WHERE t.treatment_date >= DATEADD(DAY, -30, 
        (SELECT MAX(appointment_date) FROM appointments_import)
    )
GROUP BY t.treatment_type
ORDER BY AvgTurnaroundHours;
GO

-------------------------------------------------------------
-- Q8: Unpaid Invoices & Aging Report View
-------------------------------------------------------------
CREATE OR ALTER VIEW vw_InvoiceAging AS
WITH MaxDate AS (
    SELECT MAX(bill_date) AS RefDate FROM billing_import
)
SELECT 
    b.bill_id AS InvoiceID,
    CONCAT(p.first_name, ' ', p.last_name) AS PatientName,
    b.bill_date AS InvoiceDate,
    b.amount AS TotalAmount,
    CASE WHEN b.payment_status = 'Paid' THEN b.amount ELSE 0 END AS PaidAmount,
    CASE WHEN b.payment_status = 'Paid' THEN 0 ELSE b.amount END AS OutstandingAmount,
    CASE
        WHEN DATEDIFF(DAY, b.bill_date, m.RefDate) BETWEEN 0 AND 30 THEN '0-30 days'
        WHEN DATEDIFF(DAY, b.bill_date, m.RefDate) BETWEEN 31 AND 60 THEN '31-60 days'
        WHEN DATEDIFF(DAY, b.bill_date, m.RefDate) BETWEEN 61 AND 90 THEN '61-90 days'
        ELSE '90+ days'
    END AS AgingBucket
FROM billing_import b
CROSS JOIN MaxDate m
JOIN patients_import p ON b.patient_id = p.patient_id
WHERE b.payment_status != 'Paid';
GO

-- Display Q8 results
SELECT 'Q8: Unpaid Invoices Aging Report' AS QueryTitle;
SELECT * FROM vw_InvoiceAging ORDER BY AgingBucket, InvoiceDate;
GO

-- Aging Summary
SELECT 
    AgingBucket,
    COUNT(*) AS InvoiceCount,
    SUM(OutstandingAmount) AS TotalOutstanding
FROM vw_InvoiceAging
GROUP BY AgingBucket
ORDER BY 
    CASE AgingBucket
        WHEN '0-30 days' THEN 1
        WHEN '31-60 days' THEN 2
        WHEN '61-90 days' THEN 3
        ELSE 4
    END;
GO

-------------------------------------------------------------
-- Q9: Revenue & Payment Breakdown (Last 12 Months)
-------------------------------------------------------------
SELECT 'Q9: Monthly Revenue Breakdown (Last 12 Months)' AS QueryTitle;

SELECT 
    FORMAT(b.bill_date, 'yyyy-MM') AS YearMonth,
    SUM(b.amount) AS TotalBilled,
    SUM(CASE WHEN b.payment_status = 'Paid' THEN b.amount ELSE 0 END) AS TotalPaid,
    SUM(CASE WHEN b.payment_status != 'Paid' THEN b.amount ELSE 0 END) AS Outstanding,
    SUM(CASE WHEN b.payment_method = 'Cash' THEN b.amount ELSE 0 END) AS PaidByCash,
    SUM(CASE WHEN b.payment_method = 'Credit Card' THEN b.amount ELSE 0 END) AS PaidByCard,
    SUM(CASE WHEN b.payment_method = 'Insurance' THEN b.amount ELSE 0 END) AS PaidByInsurance
FROM billing_import b
WHERE b.bill_date >= DATEADD(MONTH, -12, (SELECT MAX(bill_date) FROM billing_import))
GROUP BY FORMAT(b.bill_date, 'yyyy-MM')
ORDER BY YearMonth DESC;
GO

-- Bonus: Create View for Monthly Revenue
CREATE OR ALTER VIEW vw_MonthlyRevenue AS
SELECT 
    FORMAT(b.bill_date, 'yyyy-MM') AS YearMonth,
    SUM(b.amount) AS TotalBilled,
    SUM(CASE WHEN b.payment_status = 'Paid' THEN b.amount ELSE 0 END) AS TotalPaid,
    SUM(CASE WHEN b.payment_status != 'Paid' THEN b.amount ELSE 0 END) AS Outstanding,
    SUM(CASE WHEN b.payment_method = 'Cash' THEN b.amount ELSE 0 END) AS PaidByCash,
    SUM(CASE WHEN b.payment_method = 'Credit Card' THEN b.amount ELSE 0 END) AS PaidByCard,
    SUM(CASE WHEN b.payment_method = 'Insurance' THEN b.amount ELSE 0 END) AS PaidByInsurance
FROM billing_import b
WHERE b.bill_date >= DATEADD(MONTH, -12, (SELECT MAX(bill_date) FROM billing_import))
GROUP BY FORMAT(b.bill_date, 'yyyy-MM');
GO

-------------------------------------------------------------
-- Q10: Doctor Performance Report View (Last 30 Days)
-------------------------------------------------------------
CREATE OR ALTER VIEW vw_DoctorPerformance AS
SELECT 
    d.doctor_id,
    CONCAT(d.first_name, ' ', d.last_name) AS DoctorName,
    COUNT(a.appointment_id) AS TotalAppointments,
    SUM(CASE WHEN LOWER(a.status) = 'completed' THEN 1 ELSE 0 END) AS CompletedVisits,
    SUM(CASE WHEN LOWER(a.status) = 'no-show' THEN 1 ELSE 0 END) AS NoShows,
    ISNULL(SUM(b.amount), 0) AS TotalBilledAmount,
    NULL AS AvgPatientWaitTime   -- No check-in time available
FROM doctors_import d
LEFT JOIN appointments_import a ON d.doctor_id = a.doctor_id
    AND a.appointment_date >= DATEADD(DAY, -30, 
        (SELECT MAX(appointment_date) FROM appointments_import)
    )
LEFT JOIN treatments_import t ON a.appointment_id = t.appointment_id
LEFT JOIN billing_import b ON t.treatment_id = b.treatment_id
GROUP BY d.doctor_id, d.first_name, d.last_name;
GO

-- Display Q10 results
SELECT 'Q10: Doctor Performance Report (Last 30 Days)' AS QueryTitle;
SELECT * FROM vw_DoctorPerformance ORDER BY TotalBilledAmount DESC;
GO

=============================================================
--                        END
=============================================================
SELECT 'All Queries Executed Successfully!' AS FinalMessage;
GO