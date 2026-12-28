-- ============================================================
-- AegisLife Insurance | Risk Analytics & Claims Intelligence
-- By  Aashish Yadav
-- ============================================================
-- Execution order:
-- 1. Database and schema
-- 2. CSV import 
-- 3. Data validation and integrity checks
-- 4. Business analysis and KPIs
-- 5. Power BI source views


-- ============================================================
-- SECTION 1: DATABASE AND TABLE CREATION
-- ============================================================

CREATE DATABASE IF NOT EXISTS aegis_db;
USE aegis_db;


-- Configure a local MySQL practice account named aegis with privileges scoped to aegis_db.
-- Set its password in your local environment; never commit credentials.
-- See README.md for setup details.
-- The notebook connects to port 3306; this should show 3306.
SELECT @@port AS mysql_port;



-- 1. Customers
CREATE TABLE IF NOT EXISTS customer_master (
  Customer_ID          VARCHAR(20) PRIMARY KEY,
  Full_Name            VARCHAR(100),
  Age                  INT NULL CHECK (Age BETWEEN 18 AND 100),
  Gender               VARCHAR(20) CHECK (Gender IN ('Male','Female','Other')),
  Marital_Status       VARCHAR(20),
  Occupation           VARCHAR(50),
  Region               VARCHAR(20) CHECK (Region IN ('North','South','East','West','Central','North-East')),
  Smoking_Status       VARCHAR(10) CHECK (Smoking_Status IN ('Yes','No')),
  Pre_Existing_Illness VARCHAR(10) CHECK (Pre_Existing_Illness IN ('Yes','No')),
  Risk_Score           DECIMAL(6,3) CHECK (Risk_Score BETWEEN 0 AND 1),
  Date_Joined          DATE,
  Validation_Status    VARCHAR(20)
);


-- 2. Agents
CREATE TABLE IF NOT EXISTS agent_info (
  Agent_ID            VARCHAR(20) PRIMARY KEY,
  Region              VARCHAR(20) CHECK (Region IN ('North','South','East','West','Central','North-East')),
  Join_Date           DATE,
  Total_Policies_Sold INT CHECK (Total_Policies_Sold >= 0),
  Lapsed_Policies     INT,
  Avg_Premium_Sold    DECIMAL(14,2) CHECK (Avg_Premium_Sold >= 0),
  Fraud_Association   INT CHECK (Fraud_Association >= 0),
  Validation_Status   VARCHAR(20),
  CONSTRAINT chk_lapsed CHECK (Lapsed_Policies BETWEEN 0 AND Total_Policies_Sold)
);


-- 3. Policies (no check on Policy_End_Date: 25 rows are flagged for review)
CREATE TABLE IF NOT EXISTS policy_details (
  Policy_ID         VARCHAR(20) PRIMARY KEY,
  Customer_ID       VARCHAR(20) NOT NULL,
  Product_Type      VARCHAR(20) CHECK (Product_Type IN ('Term','Whole','Health','Vehicle','Property')),
  Coverage_Amount   DECIMAL(14,2) CHECK (Coverage_Amount > 0),
  Annual_Premium    DECIMAL(14,2) CHECK (Annual_Premium > 0),
  Policy_Start_Date DATE,
  Policy_End_Date   DATE,
  Agent_ID          VARCHAR(20) NOT NULL,
  Status            VARCHAR(20) CHECK (Status IN ('Active','Lapsed','Cancelled')),
  Validation_Status VARCHAR(20),
  FOREIGN KEY (Customer_ID) REFERENCES customer_master(Customer_ID),
  FOREIGN KEY (Agent_ID)    REFERENCES agent_info(Agent_ID)
);

-- 4. Claims (Claim_Amount can be NULL: 35 rows are blank, not imputed)
CREATE TABLE IF NOT EXISTS claim_history (
  Claim_ID          VARCHAR(20) PRIMARY KEY,
  Policy_ID         VARCHAR(20) NOT NULL,
  Claim_Date        DATE,
  Claim_Amount      DECIMAL(14,2) NULL CHECK (Claim_Amount >= 0),
  Claim_Status      VARCHAR(20) CHECK (Claim_Status IN ('Approved','Rejected','Pending')),
  Claim_Type        VARCHAR(20) CHECK (Claim_Type IN ('Hospital','Accident','Death','Theft','Other')),
  Fraud_Flag        VARCHAR(5) CHECK (Fraud_Flag IN ('Yes','No')),
  Days_To_Process   INT CHECK (Days_To_Process >= 0),
  Validation_Status VARCHAR(20),
  FOREIGN KEY (Policy_ID) REFERENCES policy_details(Policy_ID)
);



-- 5. Feedback (Customer_ID can be NULL: anonymous feedback)
CREATE TABLE IF NOT EXISTS customer_feedback_surveys (
  Feedback_ID        VARCHAR(20) PRIMARY KEY,
  Customer_ID        VARCHAR(20) NULL,
  Date_Submitted     DATE,
  Feedback_Text      TEXT,
  Satisfaction_Score TINYINT CHECK (Satisfaction_Score BETWEEN 1 AND 5),
  Contacted_Agent    VARCHAR(5) CHECK (Contacted_Agent IN ('Yes','No')),
  Referred_Claim     VARCHAR(5) CHECK (Referred_Claim IN ('Yes','No')),
  Validation_Status  VARCHAR(20),
  FOREIGN KEY (Customer_ID) REFERENCES customer_master(Customer_ID)
);

-- ============================================================
-- SECTION 2: LOAD CLEANED CSV FILES
-- ============================================================
-- Before running: copy the five CSV files from the 'cleaned' folder into
-- C:/ProgramData/MySQL/MySQL Server 8.0/Uploads/
-- To confirm that folder: SHOW VARIABLES LIKE 'secure_file_priv';

-- Empty the tables first so this section can be re-run (children first).
SET SQL_SAFE_UPDATES = 0;
DELETE FROM customer_feedback_surveys;
DELETE FROM claim_history;
DELETE FROM policy_details;
DELETE FROM agent_info;
DELETE FROM customer_master;
SET SQL_SAFE_UPDATES = 1;

LOAD DATA INFILE 'C:/ProgramData/MySQL/MySQL Server 8.0/Uploads/Customer_Master.csv'
INTO TABLE customer_master
CHARACTER SET utf8mb4
FIELDS TERMINATED BY ',' OPTIONALLY ENCLOSED BY '"'
LINES TERMINATED BY '\n'
IGNORE 1 LINES
(@Customer_ID, @Full_Name, @Age, @Gender, @Marital_Status, @Occupation, @Region, @Smoking_Status, @Pre_Existing_Illness, @Risk_Score, @Date_Joined, @Validation_Status)
SET
    Customer_ID = NULLIF(TRIM(TRAILING '\r' FROM @Customer_ID), ''),
    Full_Name = NULLIF(TRIM(TRAILING '\r' FROM @Full_Name), ''),
    Age = NULLIF(TRIM(TRAILING '\r' FROM @Age), ''),
    Gender = NULLIF(TRIM(TRAILING '\r' FROM @Gender), ''),
    Marital_Status = NULLIF(TRIM(TRAILING '\r' FROM @Marital_Status), ''),
    Occupation = NULLIF(TRIM(TRAILING '\r' FROM @Occupation), ''),
    Region = NULLIF(TRIM(TRAILING '\r' FROM @Region), ''),
    Smoking_Status = NULLIF(TRIM(TRAILING '\r' FROM @Smoking_Status), ''),
    Pre_Existing_Illness = NULLIF(TRIM(TRAILING '\r' FROM @Pre_Existing_Illness), ''),
    Risk_Score = NULLIF(TRIM(TRAILING '\r' FROM @Risk_Score), ''),
    Date_Joined = NULLIF(TRIM(TRAILING '\r' FROM @Date_Joined), ''),
    Validation_Status = NULLIF(TRIM(TRAILING '\r' FROM @Validation_Status), '');
SHOW WARNINGS;

LOAD DATA INFILE 'C:/ProgramData/MySQL/MySQL Server 8.0/Uploads/Agent_Info.csv'
INTO TABLE agent_info
CHARACTER SET utf8mb4
FIELDS TERMINATED BY ',' OPTIONALLY ENCLOSED BY '"'
LINES TERMINATED BY '\n'
IGNORE 1 LINES
(@Agent_ID, @Region, @Join_Date, @Total_Policies_Sold, @Lapsed_Policies, @Avg_Premium_Sold, @Fraud_Association, @Validation_Status)
SET
    Agent_ID = NULLIF(TRIM(TRAILING '\r' FROM @Agent_ID), ''),
    Region = NULLIF(TRIM(TRAILING '\r' FROM @Region), ''),
    Join_Date = NULLIF(TRIM(TRAILING '\r' FROM @Join_Date), ''),
    Total_Policies_Sold = NULLIF(TRIM(TRAILING '\r' FROM @Total_Policies_Sold), ''),
    Lapsed_Policies = NULLIF(TRIM(TRAILING '\r' FROM @Lapsed_Policies), ''),
    Avg_Premium_Sold = NULLIF(TRIM(TRAILING '\r' FROM @Avg_Premium_Sold), ''),
    Fraud_Association = NULLIF(TRIM(TRAILING '\r' FROM @Fraud_Association), ''),
    Validation_Status = NULLIF(TRIM(TRAILING '\r' FROM @Validation_Status), '');
SHOW WARNINGS;

LOAD DATA INFILE 'C:/ProgramData/MySQL/MySQL Server 8.0/Uploads/Policy_Details.csv'
INTO TABLE policy_details
CHARACTER SET utf8mb4
FIELDS TERMINATED BY ',' OPTIONALLY ENCLOSED BY '"'
LINES TERMINATED BY '\n'
IGNORE 1 LINES
(@Policy_ID, @Customer_ID, @Product_Type, @Coverage_Amount, @Annual_Premium, @Policy_Start_Date, @Policy_End_Date, @Agent_ID, @Status, @Validation_Status)
SET
    Policy_ID = NULLIF(TRIM(TRAILING '\r' FROM @Policy_ID), ''),
    Customer_ID = NULLIF(TRIM(TRAILING '\r' FROM @Customer_ID), ''),
    Product_Type = NULLIF(TRIM(TRAILING '\r' FROM @Product_Type), ''),
    Coverage_Amount = NULLIF(TRIM(TRAILING '\r' FROM @Coverage_Amount), ''),
    Annual_Premium = NULLIF(TRIM(TRAILING '\r' FROM @Annual_Premium), ''),
    Policy_Start_Date = NULLIF(TRIM(TRAILING '\r' FROM @Policy_Start_Date), ''),
    Policy_End_Date = NULLIF(TRIM(TRAILING '\r' FROM @Policy_End_Date), ''),
    Agent_ID = NULLIF(TRIM(TRAILING '\r' FROM @Agent_ID), ''),
    Status = NULLIF(TRIM(TRAILING '\r' FROM @Status), ''),
    Validation_Status = NULLIF(TRIM(TRAILING '\r' FROM @Validation_Status), '');
SHOW WARNINGS;

LOAD DATA INFILE 'C:/ProgramData/MySQL/MySQL Server 8.0/Uploads/Claim_History.csv'
INTO TABLE claim_history
CHARACTER SET utf8mb4
FIELDS TERMINATED BY ',' OPTIONALLY ENCLOSED BY '"'
LINES TERMINATED BY '\n'
IGNORE 1 LINES
(@Claim_ID, @Policy_ID, @Claim_Date, @Claim_Amount, @Claim_Status, @Claim_Type, @Fraud_Flag, @Days_To_Process, @Validation_Status)
SET
    Claim_ID = NULLIF(TRIM(TRAILING '\r' FROM @Claim_ID), ''),
    Policy_ID = NULLIF(TRIM(TRAILING '\r' FROM @Policy_ID), ''),
    Claim_Date = NULLIF(TRIM(TRAILING '\r' FROM @Claim_Date), ''),
    Claim_Amount = NULLIF(TRIM(TRAILING '\r' FROM @Claim_Amount), ''),
    Claim_Status = NULLIF(TRIM(TRAILING '\r' FROM @Claim_Status), ''),
    Claim_Type = NULLIF(TRIM(TRAILING '\r' FROM @Claim_Type), ''),
    Fraud_Flag = NULLIF(TRIM(TRAILING '\r' FROM @Fraud_Flag), ''),
    Days_To_Process = NULLIF(TRIM(TRAILING '\r' FROM @Days_To_Process), ''),
    Validation_Status = NULLIF(TRIM(TRAILING '\r' FROM @Validation_Status), '');
SHOW WARNINGS;

LOAD DATA INFILE 'C:/ProgramData/MySQL/MySQL Server 8.0/Uploads/Customer_Feedback_Surveys.csv'
INTO TABLE customer_feedback_surveys
CHARACTER SET utf8mb4
FIELDS TERMINATED BY ',' OPTIONALLY ENCLOSED BY '"'
LINES TERMINATED BY '\n'
IGNORE 1 LINES
(@Feedback_ID, @Customer_ID, @Date_Submitted, @Feedback_Text, @Satisfaction_Score, @Contacted_Agent, @Referred_Claim, @Validation_Status)
SET
    Feedback_ID = NULLIF(TRIM(TRAILING '\r' FROM @Feedback_ID), ''),
    Customer_ID = NULLIF(TRIM(TRAILING '\r' FROM @Customer_ID), ''),
    Date_Submitted = NULLIF(TRIM(TRAILING '\r' FROM @Date_Submitted), ''),
    Feedback_Text = NULLIF(TRIM(TRAILING '\r' FROM @Feedback_Text), ''),
    Satisfaction_Score = NULLIF(TRIM(TRAILING '\r' FROM @Satisfaction_Score), ''),
    Contacted_Agent = NULLIF(TRIM(TRAILING '\r' FROM @Contacted_Agent), ''),
    Referred_Claim = NULLIF(TRIM(TRAILING '\r' FROM @Referred_Claim), ''),
    Validation_Status = NULLIF(TRIM(TRAILING '\r' FROM @Validation_Status), '');
SHOW WARNINGS;

-- ============================================================
-- SECTION 3: POST-LOAD DATA VALIDATION
-- ============================================================

SHOW TABLES;
SELECT table_name, expected_rows, actual_rows,
       IF(expected_rows=actual_rows,'OK','REVIEW') AS load_status
FROM (
SELECT 'customer_master' AS table_name, 6000 AS expected_rows, COUNT(*) AS actual_rows FROM customer_master
UNION ALL
SELECT 'agent_info' AS table_name, 320 AS expected_rows, COUNT(*) AS actual_rows FROM agent_info
UNION ALL
SELECT 'policy_details' AS table_name, 9500 AS expected_rows, COUNT(*) AS actual_rows FROM policy_details
UNION ALL
SELECT 'claim_history' AS table_name, 4782 AS expected_rows, COUNT(*) AS actual_rows FROM claim_history
UNION ALL
SELECT 'customer_feedback_surveys' AS table_name, 3200 AS expected_rows, COUNT(*) AS actual_rows FROM customer_feedback_surveys
) AS counts;

-- Random spot checks: compare these records with the cleaned source.
SELECT * FROM customer_master ORDER BY RAND() LIMIT 5;
SELECT * FROM agent_info ORDER BY RAND() LIMIT 5;
SELECT * FROM policy_details ORDER BY RAND() LIMIT 5;
SELECT * FROM claim_history ORDER BY RAND() LIMIT 5;
SELECT * FROM customer_feedback_surveys ORDER BY RAND() LIMIT 5;

-- Foreign key consistency (all counts should be zero).
SELECT 'policy_details.Customer_ID' AS relationship_name, COUNT(*) AS unmatched
FROM policy_details x LEFT JOIN customer_master y ON x.Customer_ID=y.Customer_ID
WHERE x.Customer_ID IS NOT NULL AND y.Customer_ID IS NULL
UNION ALL
SELECT 'policy_details.Agent_ID' AS relationship_name, COUNT(*) AS unmatched
FROM policy_details x LEFT JOIN agent_info y ON x.Agent_ID=y.Agent_ID
WHERE x.Agent_ID IS NOT NULL AND y.Agent_ID IS NULL
UNION ALL
SELECT 'claim_history.Policy_ID' AS relationship_name, COUNT(*) AS unmatched
FROM claim_history x LEFT JOIN policy_details y ON x.Policy_ID=y.Policy_ID
WHERE x.Policy_ID IS NOT NULL AND y.Policy_ID IS NULL
UNION ALL
SELECT 'customer_feedback_surveys.Customer_ID' AS relationship_name, COUNT(*) AS unmatched
FROM customer_feedback_surveys x LEFT JOIN customer_master y ON x.Customer_ID=y.Customer_ID
WHERE x.Customer_ID IS NOT NULL AND y.Customer_ID IS NULL;

-- Outstanding anomalies: retain for review; these are not proof of fraud.
-- Expected: 4091 policies start before the customer's Date_Joined.
SELECT COUNT(*) AS starts_before_joined
FROM policy_details p
JOIN customer_master m ON m.Customer_ID = p.Customer_ID
WHERE p.Policy_Start_Date < m.Date_Joined;
SELECT COUNT(*) AS invalid_policy_dates FROM policy_details WHERE Policy_End_Date < Policy_Start_Date;
SELECT SUM(c.Claim_Date > p.Policy_End_Date) AS after_expiry,
       SUM(c.Claim_Date < p.Policy_Start_Date) AS before_start,
       SUM(c.Claim_Amount > p.Coverage_Amount) AS above_coverage
FROM claim_history c JOIN policy_details p ON c.Policy_ID=p.Policy_ID;

-- ============================================================
-- SECTION 4: BUSINESS ANALYSIS AND KPI CALCULATIONS
-- ============================================================

-- Full dataset snapshot, one row per policy.
-- Premium = Annual_Premium x years in force up to 31 Oct 2025 (latest claim date).
-- Active Health, Vehicle and Property policies are treated as renewed to that date
-- (same rule as the Python notebook).
-- This is an estimate: there are no lapse or cancellation dates.
-- Baseline retains active renewable policies through the cutoff, even when the recorded end date is invalid.
-- Strict sensitivity assigns zero premium to all 25 policies with end before start.
-- Approved claim amounts are not necessarily actual payments.
-- Decision: flagged claims are kept in the KPIs and are not treated as fraud.
-- Query 6 also reports the loss ratio without claims dated after policy end.


CREATE OR REPLACE VIEW policy_summary AS
SELECT m.Region, p.Product_Type, p.Agent_ID,
       p.Annual_Premium * GREATEST(DATEDIFF(
           IF(p.Status='Active' AND p.Product_Type IN ('Health','Vehicle','Property'),
              '2025-10-31', LEAST(p.Policy_End_Date,'2025-10-31')),
           p.Policy_Start_Date),0)/365.25 AS premium,
       p.Annual_Premium * GREATEST(DATEDIFF(
           IF(p.Status='Active' AND p.Product_Type IN ('Health','Vehicle','Property'),
              '2025-10-31', LEAST(p.Policy_End_Date,'2025-10-31')),
           p.Policy_Start_Date),0)/365.25 AS earned,
       CASE WHEN p.Policy_End_Date < p.Policy_Start_Date THEN 0 ELSE p.Annual_Premium * GREATEST(DATEDIFF(
           IF(p.Status='Active' AND p.Product_Type IN ('Health','Vehicle','Property'),
              '2025-10-31', LEAST(p.Policy_End_Date,'2025-10-31')),
           p.Policy_Start_Date),0)/365.25 END AS premium_strict,
       COALESCE(c.claims,0) AS claims, COALESCE(c.approved,0) AS approved,
       COALESCE(c.fraud,0) AS fraud, c.amount, COALESCE(c.n_amt,0) AS n_amt,
       CASE WHEN c.claims IS NULL THEN 0 ELSE c.paid END AS paid
FROM policy_details p
JOIN customer_master m ON m.Customer_ID=p.Customer_ID
JOIN agent_info a ON a.Agent_ID=p.Agent_ID
LEFT JOIN (
 SELECT Policy_ID, COUNT(*) AS claims,
        SUM(Claim_Status='Approved') AS approved,
        SUM(Fraud_Flag='Yes') AS fraud,
        SUM(Claim_Amount) AS amount, COUNT(Claim_Amount) AS n_amt,
        SUM(CASE WHEN Claim_Status='Approved' THEN Claim_Amount ELSE 0 END) AS paid
 FROM claim_history GROUP BY Policy_ID
) c ON c.Policy_ID=p.Policy_ID;

-- 2. KPIs by region
SELECT Region,
       ROUND(SUM(claims)/ NULLIF(COUNT(*),0), 3)        AS claim_frequency,
       ROUND(SUM(amount)/ NULLIF(SUM(n_amt),0))         AS avg_claim,
       ROUND(100*SUM(approved)/ NULLIF(SUM(claims),0), 1) AS approval_pct,
       ROUND(SUM(paid)/ NULLIF(SUM(premium),0), 2)       AS loss_ratio,
       ROUND(100*SUM(fraud)/ NULLIF(SUM(claims),0), 1)  AS fraud_pct
FROM policy_summary
GROUP BY Region
ORDER BY loss_ratio DESC;

-- 3. KPIs by product type
SELECT Product_Type,
       ROUND(SUM(claims)/ NULLIF(COUNT(*),0), 3)        AS claim_frequency,
       ROUND(SUM(amount)/ NULLIF(SUM(n_amt),0))         AS avg_claim,
       ROUND(100*SUM(approved)/ NULLIF(SUM(claims),0), 1) AS approval_pct,
       ROUND(SUM(paid)/ NULLIF(SUM(premium),0), 2)       AS loss_ratio,
       ROUND(100*SUM(fraud)/ NULLIF(SUM(claims),0), 1)  AS fraud_pct
FROM policy_summary
GROUP BY Product_Type
ORDER BY loss_ratio DESC;

-- 4. KPIs by agent (all agents with policies)
SELECT Agent_ID,
       ROUND(SUM(claims)/ NULLIF(COUNT(*),0), 3)        AS claim_frequency,
       ROUND(SUM(amount)/ NULLIF(SUM(n_amt),0))         AS avg_claim,
       ROUND(100*SUM(approved)/ NULLIF(SUM(claims),0), 1) AS approval_pct,
       ROUND(SUM(paid)/ NULLIF(SUM(premium),0), 2)       AS loss_ratio,
       ROUND(100*SUM(fraud)/ NULLIF(SUM(claims),0), 1)  AS fraud_pct
FROM policy_summary
GROUP BY Agent_ID
ORDER BY loss_ratio DESC;

-- 5. Loss ratio check: share of approved claim money dated after the policy end
SELECT ROUND(100 * SUM(IF(c.Claim_Status='Approved' AND c.Claim_Date > p.Policy_End_Date, c.Claim_Amount, 0))
                  / NULLIF(SUM(IF(c.Claim_Status='Approved', c.Claim_Amount, 0)),0), 1) AS pct_paid_after_policy_end
FROM claim_history c
JOIN policy_details p ON p.Policy_ID = c.Policy_ID;

-- 6. Overall loss ratio (earned premium estimate), with and without late claims
SELECT ROUND(SUM(paid)/NULLIF(SUM(premium),0), 4) AS loss_ratio_all_claims,
       ROUND((SUM(paid) - (
              SELECT COALESCE(SUM(c.Claim_Amount),0)
              FROM claim_history c
              JOIN policy_details p ON p.Policy_ID = c.Policy_ID
              WHERE c.Claim_Status='Approved' AND c.Claim_Date > p.Policy_End_Date
             )) / NULLIF(SUM(premium),0), 4) AS loss_ratio_without_late_claims,
       SUM(claims)-SUM(n_amt) AS claims_missing_amount
FROM policy_summary;

-- 7. Policy lapse rate by region
SELECT m.Region, COUNT(*) AS policies, SUM(p.Status='Lapsed') AS lapsed,
       ROUND(100 * SUM(p.Status='Lapsed') / NULLIF(COUNT(*),0), 1) AS lapse_rate_pct
FROM policy_details p
JOIN customer_master m ON m.Customer_ID = p.Customer_ID
GROUP BY m.Region
ORDER BY lapse_rate_pct DESC;

-- 8. Policy lapse rate by product type
SELECT Product_Type, COUNT(*) AS policies, SUM(Status='Lapsed') AS lapsed,
       ROUND(100 * SUM(Status='Lapsed') / NULLIF(COUNT(*),0), 1) AS lapse_rate_pct
FROM policy_details
GROUP BY Product_Type
ORDER BY lapse_rate_pct DESC;

-- 9. Agent productivity: top 10 agents by premium sold
SELECT p.Agent_ID, a.Region,
       COUNT(*) AS policies_sold,
       SUM(p.Annual_Premium) AS premium_sold,
       ROUND(AVG(p.Annual_Premium)) AS avg_premium,
       ROUND(100 * SUM(p.Status='Lapsed') / NULLIF(COUNT(*),0), 1) AS lapse_rate_pct
FROM policy_details p
JOIN agent_info a ON a.Agent_ID = p.Agent_ID
GROUP BY p.Agent_ID, a.Region
ORDER BY premium_sold DESC
LIMIT 10;

-- 10. Agent productivity by region
SELECT a.Region, COUNT(DISTINCT a.Agent_ID) AS agents, COUNT(p.Policy_ID) AS policies,
       ROUND(COUNT(p.Policy_ID) / NULLIF(COUNT(DISTINCT a.Agent_ID),0), 1) AS policies_per_agent,
       ROUND(SUM(p.Annual_Premium) / NULLIF(COUNT(DISTINCT a.Agent_ID),0)) AS premium_per_agent
FROM agent_info a
LEFT JOIN policy_details p ON p.Agent_ID = a.Agent_ID
GROUP BY a.Region
ORDER BY premium_per_agent DESC;

-- Optional: agent master productivity and fraud association ratio.
SELECT Agent_ID, Region, Total_Policies_Sold,
       ROUND(100*Lapsed_Policies/NULLIF(Total_Policies_Sold,0),2) AS lapse_pct,
       ROUND(100*Fraud_Association/NULLIF(Total_Policies_Sold,0),2) AS fraud_association_pct
FROM agent_info ORDER BY fraud_association_pct DESC;

-- Primary reported estimate vs stricter treatment of invalid dates.
SELECT SUM(premium) AS baseline_earned_premium,
       SUM(premium_strict) AS strict_earned_premium,
       SUM(paid)/NULLIF(SUM(premium),0) AS baseline_loss_ratio,
       SUM(paid)/NULLIF(SUM(premium_strict),0) AS strict_loss_ratio
FROM policy_summary;

-- Verify the policy review flags propagated to SQL.
SELECT Validation_Status, COUNT(*) AS policies
FROM policy_details GROUP BY Validation_Status;

-- ============================================================
-- SECTION 5: POWER BI SOURCE VIEWS
-- ============================================================

-- Compatibility aliases preserve the existing report field names.
CREATE OR REPLACE VIEW pbi_customer_master AS
SELECT c.*, Gender AS Gender_Clean, Region AS Region_Clean,
       Age AS Age_Clean, Risk_Score AS Risk_Score_Clean
FROM customer_master c;

CREATE OR REPLACE VIEW pbi_claim_history AS
SELECT h.*, Claim_Status AS Status_Clean
FROM claim_history h;

-- Check: expect 6000 and 4782
SELECT (SELECT COUNT(*) FROM pbi_customer_master) AS customers,
       (SELECT COUNT(*) FROM pbi_claim_history)  AS claims;

-- Policy-grain views avoid counting annual premium repeatedly for policies with several claims.
-- Baseline matches presentation; strict sensitivity assigns zero premium for invalid date sequences.
CREATE OR REPLACE VIEW pbi_policy_details AS
SELECT p.*,
       p.Annual_Premium * GREATEST(DATEDIFF(
           IF(p.Status='Active' AND p.Product_Type IN ('Health','Vehicle','Property'),
              '2025-10-31', LEAST(p.Policy_End_Date,'2025-10-31')),
           p.Policy_Start_Date),0)/365.25 AS Earned_Premium,
       CASE WHEN p.Policy_End_Date < p.Policy_Start_Date THEN 0
            ELSE p.Annual_Premium * GREATEST(DATEDIFF(
           IF(p.Status='Active' AND p.Product_Type IN ('Health','Vehicle','Property'),
              '2025-10-31', LEAST(p.Policy_End_Date,'2025-10-31')),
           p.Policy_Start_Date),0)/365.25 END AS Earned_Premium_Strict
FROM policy_details p;
SELECT COUNT(*) AS policies, SUM(Earned_Premium) AS baseline_earned,
       SUM(Earned_Premium_Strict) AS strict_earned
FROM pbi_policy_details;

-- Customer-region ownership map for secure agent metadata in IMPORT-mode Power BI.
-- Agents may sell policies across customer regions. Do not filter only by agent home region.
CREATE OR REPLACE VIEW pbi_region_agent_access AS
SELECT DISTINCT c.Region AS Region, p.Agent_ID
FROM policy_details p
JOIN customer_master c ON c.Customer_ID=p.Customer_ID;