-- ===============================
-- PROJECT: DOE CONTRACTS ANALYSIS
-- PURPOSE: STAGING AND CLEANING
-- ===============================



-- STEP 1: UNION ALL TABLES

CREATE OR REPLACE TABLE pge-project-495400.pge_dataset.all_contracts AS 

SELECT 
  contract_transaction_unique_key,
  action_date,
  action_date_fiscal_year,
  awarding_agency_name,
  awarding_sub_agency_name,
  recipient_name,
  federal_action_obligation,
  product_or_service_code_description,
  naics_description,
  transaction_description
FROM `pge_dataset.contracts_2020`
WHERE recipient_name IS NOT NULL AND
      federal_action_obligation > 0 AND 
      awarding_agency_name = 'Department of Energy'

UNION ALL 

SELECT 
  contract_transaction_unique_key,
  action_date,
  action_date_fiscal_year,
  awarding_agency_name,
  awarding_sub_agency_name,
  recipient_name,
  federal_action_obligation,
  product_or_service_code_description,
  naics_description,
  transaction_description
FROM `pge_dataset.contracts_2021`
WHERE recipient_name IS NOT NULL AND
      federal_action_obligation > 0 AND 
      awarding_agency_name = 'Department of Energy'

UNION ALL

SELECT 
  contract_transaction_unique_key,
  action_date,
  action_date_fiscal_year,
  awarding_agency_name,
  awarding_sub_agency_name,
  recipient_name,
  federal_action_obligation,
  product_or_service_code_description,
  naics_description,
  transaction_description
FROM `pge_dataset.contracts_2022`
WHERE recipient_name IS NOT NULL AND
      federal_action_obligation > 0 AND 
      awarding_agency_name = 'Department of Energy'

UNION ALL 

SELECT 
  contract_transaction_unique_key,
  action_date,
  action_date_fiscal_year,
  awarding_agency_name,
  awarding_sub_agency_name,
  recipient_name,
  federal_action_obligation,
  product_or_service_code_description,
  naics_description,
  transaction_description
FROM `pge_dataset.contracts_2023`
WHERE recipient_name IS NOT NULL AND
      federal_action_obligation > 0 AND 
      awarding_agency_name = 'Department of Energy'

UNION ALL 

SELECT 
  contract_transaction_unique_key,
  action_date,
  action_date_fiscal_year,
  awarding_agency_name,
  awarding_sub_agency_name,
  recipient_name,
  federal_action_obligation,
  product_or_service_code_description,
  naics_description,
  transaction_description
FROM `pge_dataset.contracts_2024`
WHERE recipient_name IS NOT NULL AND
      federal_action_obligation > 0 AND 
      awarding_agency_name = 'Department of Energy'

-- verify --
SELECT COUNT(*)
FROM `pge_dataset.all_contracts`

SELECT *
FROM `pge_dataset.all_contracts`
ORDER BY federal_action_obligation DESC
LIMIT 10

SELECT      -- contains appropriate years, shrinking contract count, gradually increasing spend over the years
  action_date_fiscal_year,
  COUNT(*) AS row_count,
  SUM(federal_action_obligation) AS total_spend
FROM `pge_dataset.all_contracts`
GROUP BY action_date_fiscal_year
ORDER BY action_date_fiscal_year ASC






-- STEP 2: CLEANING
-- Look for inconsistencies and errors

SELECT COUNT(DISTINCT awarding_agency_name) -- GOOD
FROM `pge_dataset.all_contracts`

SELECT COUNT(DISTINCT awarding_sub_agency_name) -- GOOD (only 2)
FROM `pge_dataset.all_contracts`

SELECT awarding_sub_agency_name -- sub agencies: department of energy & federal energy regulatory commission
FROM `pge-project-495400.pge_dataset.all_contracts`
GROUP BY awarding_sub_agency_name

SELECT COUNT(DISTINCT recipient_name) -- 220 different recipients
FROM `pge-project-495400.pge_dataset.all_contracts`

SELECT              -- MIN: 2019/10/10  MAX: 2024/09/30
    MIN(action_date),
    MAX(action_date)
FROM `pge-project-495400.pge_dataset.all_contracts`

SELECT COUNT(DISTINCT naics_description). -- 132 different industry categories
FROM `pge-project-495400.pge_dataset.all_contracts`

-- data looks clean and ready for analysis
