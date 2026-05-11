-- ===============================
-- PROJECT: DOE CONTRACTS ANALYSIS
-- PURPOSE: ANALYSIS
-- ===============================

-- STEP 1: VENDOR CONCENTRATION

CREATE OR REPLACE TABLE pge-project-495400.pge_dataset.vendor_concentration  AS 

WITH vendor_concentration AS (
SELECT 
    recipient_name,
    naics_description,
    SUM(federal_action_obligation) AS total_spend,
    COUNT(*) AS contract_count,
    ROUND(SUM(federal_action_obligation) / COUNT(*), 2) AS avg_contract_value
FROM pge_dataset.all_contracts
GROUP BY recipient_name, naics_description
ORDER BY total_spend DESC
)

SELECT  
    recipient_name,
    naics_description,
    total_spend,
    ROUND(total_spend / SUM(total_spend) OVER() * 100, 2) AS pct_of_total_spend,  -- vendor spending as pct of all spending within given timeframe
    contract_count,
    avg_contract_value, -- average contract value of an individual contract
    ROUND(SUM(total_spend) OVER(ORDER BY total_spend DESC) / SUM(total_spend) OVER () * 100, 2) AS cumulative_pct, -- runnng spending pct of total spend to identify how many vendors make up majority spend
    RANK() OVER(ORDER BY total_spend DESC) AS spend_rank,  -- vendor rank by total spend
    RANK() OVER(ORDER BY avg_contract_value DESC) AS contract_value_rank -- vendor rank by contract value
FROM vendor_concentration

-- FINDINGS
-- Top 2 vendors already account for 84% of total spend, 96% for top 3 vendors
-- Lawrence Livermore National Security accounts for more than half of total spend at 58%
-- Top vendors by spend are also fairly consistent with avg_contract_value
-- We don't see much discrepancy until vendor #10 (Crown Technical Systems)




-- STEP 2: YOY ANALYSIS
-- Concentration by year

CREATE OR REPLACE TABLE pge-project-495400.pge_dataset.vendor_concentration_yoy AS

WITH concentration_by_year AS (
SELECT
    action_date_fiscal_year,
    recipient_name,
    SUM(federal_action_obligation) AS total_spend
FROM `pge-project-495400.pge_dataset.all_contracts`
GROUP BY action_date_fiscal_year, recipient_name
),

rank_by_year AS (
SELECT
    action_date_fiscal_year,
    recipient_name,
    total_spend,
    ROUND(total_spend / SUM(total_spend) OVER(PARTITION BY action_date_fiscal_year) * 100, 2) AS pct_of_yearly_spend,
    RANK() OVER(PARTITION BY action_date_fiscal_year ORDER BY total_spend DESC) AS yearly_spend_rank
FROM concentration_by_year
ORDER BY action_date_fiscal_year, yearly_spend_rank
)

SELECT *
FROM rank_by_year
WHERE yearly_spend_rank BETWEEN 1 AND 10
ORDER BY action_date_fiscal_year, yearly_spend_rank

-- FINDINGS
-- Top 3 vendors by spend stay consistent each year by pct of total spend in that given year


-- TOTAL SPEND BY YEAR AND YEARLY SPEND PCT CHANGE

CREATE OR REPLACE TABLE pge-project-495400.pge_dataset.yoy_total_spend AS 

WITH total_spend AS (
SELECT
    action_date_fiscal_year,
    SUM(federal_action_obligation) AS total_yearly_spend,
    COUNT(*) AS contract_count
FROM `pge-project-495400.pge_dataset.all_contracts`
GROUP BY action_date_fiscal_year
ORDER BY total_yearly_spend
),

previous_spend AS (
SELECT *,
       LAG(total_yearly_spend) OVER(ORDER BY action_date_fiscal_year ASC) AS previous_year_spend
FROM total_spend
)


SELECT 
    action_date_fiscal_year,
    total_yearly_spend,
    previous_year_spend,
    contract_count,
    ROUND(((total_yearly_spend - previous_year_spend) / previous_year_spend) * 100, 2) AS pct_change_from_prev_year
FROM previous_spend
-- FINDINGS:
-- Though spending has increased each year, the rate of spending has decreased.
-- In 2021 spending increased by 11.6%, and in 2024 spending increased just 1.22%
-- Contracts have overall decreased in recent years as well. 
-- We can observe shrinking contracts, thus slower spend growth over the years
-- What does this mean? Concentration is a smaller set of vendors is increasing, overall spending rate is dropping indiicating tightening of spending
-- They are doing more with fewer vendors, utilizing larger vendor relationships, and overall tightening spend
-- Is tigtening spend an intentional strategy or is this a natural movement? 


-- HOW DOES SPEND CHANGE LOOK BY VENDOR, LETS CONFIRM WHAT WE OBSERVED ABOVE

CREATE OR REPLACE TABLE pge-project-495400.pge_dataset.yoy_vendor_spend AS 

WITH vendor_spend AS (
SELECT
      action_date_fiscal_year,
      recipient_name,
      SUM(federal_action_obligation) AS total_spend,
FROM `pge-project-495400.pge_dataset.all_contracts`
GROUP BY action_date_fiscal_year, recipient_name
),

prev_vendor_spend AS (
SELECT
    action_date_fiscal_year,
    recipient_name,
    total_spend,
    LAG(total_spend) OVER(PARTITION BY recipient_name ORDER BY action_date_fiscal_year ASC) AS prev_yr_total_spend
FROM vendor_spend
),

total_spend_vendor AS (       -- USE TO ORDER DATA BY THE MOST IMPACTFUL VENDORS FIRST
SELECT 
    recipient_name,
    SUM(total_spend) AS overall_total_spend
FROM vendor_spend
GROUP BY recipient_name
)

SELECT 
    action_date_fiscal_year,
    p.recipient_name,
    total_spend,
    prev_yr_total_spend,
    ROUND(((total_spend - prev_yr_total_spend) / prev_yr_total_spend) * 100, 2) AS pct_change_in_spend,
    overall_total_spend
FROM prev_vendor_spend AS p
INNER JOIN total_spend_vendor AS t
ON p.recipient_name = t.recipient_name
ORDER BY t.overall_total_spend DESC, action_date_fiscal_year

-- FINDINGS:
-- There looks to be some strategy involved with spending habits. 
-- The top two highest concentrated vendors by spending both experience shrinking spending while some select companies experienced rises
-- The Leland Stanford saw a 11.6% increase, General Atomics saw a 11.13% increase, Aerospace saw a 21.5% increase, Palantir saw a 121.9% increase, 
-- Is this intentional, natural? 



-- STEP 3: RECURRING VENDORS/NEW VENDORS (VENDOR LOYALTY)

CREATE OR REPLACE TABLE pge-project-495400.pge_dataset.vendor_loyalty AS 

SELECT
    recipient_name,
    COUNT(DISTINCT action_date_fiscal_year) AS years_contracted,
    SUM(federal_action_obligation) AS total_spend
FROM `pge-project-495400.pge_dataset.all_contracts`
GROUP BY recipient_name
ORDER BY total_spend DESC

-- percentage of vendors contracted 5 years, 4 years, etc.

CREATE OR REPLACE TABLE pge-project-495400.pge_dataset.vendor_loyalty_distribution AS 

WITH contracted_years AS (
SELECT9
    recipient_name,
    COUNT(DISTINCT action_date_fiscal_year) AS years_contracted,
    SUM(federal_action_obligation) AS total_spend
FROM `pge-project-495400.pge_dataset.all_contracts`
GROUP BY recipient_name
ORDER BY total_spend DESC
)

SELECT
    years_contracted,
    COUNT(*) AS contract_count, 
    ROUND(COUNT(*) / SUM(COUNT(*)) OVER() * 100, 2) AS pct_of_vendors,
    SUM(total_spend) AS total_spend_by_group,
    ROUND(SUM(total_spend) / SUM(SUM(total_spend)) OVER() * 100, 2) AS pct_total_spend
FROM contracted_years
GROUP BY years_contracted
ORDER BY years_contracted DESC

-- FINDINGS
-- Top vendor spending also have had contracts for all 5 years
--  notable new vendors with considerable spend include: Palantir Tech., Parsons Government, MP Mine Operations, 
-- 45% of vendors have only been contracted 1 years
--  while just 16% make up vendors contracted 5 years, their pct of total spend makes of nearly 100% of all spend
-- a contract count of 37 for contracts of 5 years, is not a bad result at all and is comparable to the other years aside from 1 year
-- it's not too surprising that 101 vendors have only had one contract, and that our big spenders are vendors that have continued to come back each year





-- STEP 6: OUTLIER CONTRACTS 
-- OUTLIER CONTRACTS
SELECT *
FROM `pge-project-495400.pge_dataset.all_contracts`
ORDER BY federal_action_obligation DESC
-- TOP SPENDERS ARE ALL FROM LAWRENCE LIVERMORE (no surprise there)

SELECT *
FROM `pge-project-495400.pge_dataset.all_contracts`
ORDER BY federal_action_obligation ASC
-- LOWEST SPEND BY TIBARAY, INC AT 0.14 (potential error)
-- IF NOT ERRORS THEY MAY BE ADJUSTMENTS? 
   




