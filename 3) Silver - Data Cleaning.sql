-- Checking duplicated rows
SELECT count(*) AS duplicated_rows
FROM (
    SELECT *,
           ROW_NUMBER() OVER (PARTITION BY CAMPAIGN_ID ORDER BY campaign_finish DESC) AS row_num
    FROM BRONZE.BUSINESS_ACCOUNT_CAMPAIGNS
) 
WHERE row_num > 1;


-- Selecting silver layer
USE DATABASE LAB1_GROUP6_ASSIGNMENT2_DB;
USE SCHEMA BRONZE;

-- Creating silver layer campaigns by deduplicating it and removing dummy (test) rows
CREATE OR REPLACE TABLE SILVER.BUSINESS_ACCOUNT_CAMPAIGNS AS
SELECT *
FROM (
    SELECT *,
           ROW_NUMBER() OVER (PARTITION BY CAMPAIGN_ID ORDER BY campaign_finish DESC) AS row_num
    FROM BRONZE.BUSINESS_ACCOUNT_CAMPAIGNS
) t
WHERE row_num = 1
AND USERNAME != 'test_user';

-- Checking duplciates after cleaning

SELECT count(*) AS duplicated_rows
FROM (
    SELECT *,
           ROW_NUMBER() OVER (PARTITION BY CAMPAIGN_ID ORDER BY campaign_finish DESC) AS row_num2
    FROM SILVER.BUSINESS_ACCOUNT_CAMPAIGNS
) 
WHERE row_num2 > 1;