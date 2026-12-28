-- Run after Sections 1–5 of Project_3_AEGIS.sql and clear report filters.
-- Compare this output with expected_powerbi_kpis.csv and Power BI.
USE aegis_db;

SELECT 'Overall' AS scope, 'All' AS region, COUNT(*) AS policies,
       SUM(claims) AS claims, SUM(amount)/NULLIF(SUM(n_amt),0) AS average_claim_amount,
       SUM(approved) AS approved_claims, SUM(approved)/NULLIF(SUM(claims),0) AS approval_rate,
       SUM(fraud) AS fraud_claims, SUM(fraud)/NULLIF(SUM(claims),0) AS fraud_ratio,
       SUM(paid) AS approved_claim_amount, SUM(earned) AS earned_premium,
       SUM(paid)/NULLIF(SUM(earned),0) AS loss_ratio,
       SUM(premium_strict) AS earned_premium_strict,
       SUM(paid)/NULLIF(SUM(premium_strict),0) AS loss_ratio_strict
FROM policy_summary
UNION ALL
SELECT 'Region', Region, COUNT(*), SUM(claims), SUM(amount)/NULLIF(SUM(n_amt),0),
       SUM(approved), SUM(approved)/NULLIF(SUM(claims),0),
       SUM(fraud), SUM(fraud)/NULLIF(SUM(claims),0),
       SUM(paid), SUM(earned), SUM(paid)/NULLIF(SUM(earned),0),
       SUM(premium_strict), SUM(paid)/NULLIF(SUM(premium_strict),0)
FROM policy_summary
GROUP BY Region;

SELECT 'Overall' AS scope, 'All' AS region,
       SUM(Status='Lapsed') AS lapsed_policies,
       AVG(Status='Lapsed') AS policy_lapse_rate,
       SUM(Annual_Premium) AS premium_sold
FROM policy_details
UNION ALL
SELECT 'Region', c.Region, SUM(p.Status='Lapsed'), AVG(p.Status='Lapsed'), SUM(p.Annual_Premium)
FROM policy_details p JOIN customer_master c USING (Customer_ID)
GROUP BY c.Region;

SELECT 'Overall' AS scope, 'All' AS region, COUNT(*) AS customers
FROM customer_master
UNION ALL
SELECT 'Region', Region, COUNT(*) FROM customer_master GROUP BY Region;

SELECT 'Overall' AS scope, 'All' AS region, AVG(Satisfaction_Score) AS average_satisfaction
FROM customer_feedback_surveys
UNION ALL
SELECT 'Region', c.Region, AVG(f.Satisfaction_Score)
FROM customer_feedback_surveys f JOIN customer_master c USING (Customer_ID)
GROUP BY c.Region;

SELECT 'Overall' AS scope, 'All' AS region, AVG(h.Days_To_Process) AS average_processing_days
FROM claim_history h
UNION ALL
SELECT 'Region', c.Region, AVG(h.Days_To_Process)
FROM claim_history h JOIN policy_details p USING (Policy_ID) JOIN customer_master c USING (Customer_ID)
GROUP BY c.Region;

-- Each role must expose only the expected customer/policy/claim rows from the same region.
SELECT c.Region, COUNT(DISTINCT c.Customer_ID) AS customers_with_or_without_policy,
       COUNT(DISTINCT p.Policy_ID) AS policies, COUNT(DISTINCT h.Claim_ID) AS claims
FROM customer_master c
LEFT JOIN policy_details p USING (Customer_ID)
LEFT JOIN claim_history h USING (Policy_ID)
GROUP BY c.Region;
