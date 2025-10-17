--CREATING GOLD LAYER TABLES

--CREATION USERS DIMENSION 
CREATE OR REPLACE TABLE GOLD.dim_users AS
SELECT 
USER_SK AS USER_ID,
us
FROM SILVER.USERS;

-- CREATING POSTS DIMENSION 
CREATE OR REPLACE TABLE GOLD.dim_posts AS
SELECT *
FROM SILVER.posts;

--CREATING DATE DIMENSON 
CREATE OR REPLACE TABLE GOLD.dim_date AS
SELECT DISTINCT
    DATE_TRUNC('day', date_col) AS date_day,
    EXTRACT(year FROM date_col) AS year,
    EXTRACT(month FROM date_col) AS month,
    EXTRACT(day FROM date_col) AS day,
    EXTRACT(weekday FROM date_col) AS weekday
FROM (
    SELECT campaign_finish AS date_col 
    FROM SILVER.business_account_campaigns
    UNION
    SELECT event_ts AS date_col FROM SILVER.events
);

--CREATION REGION DIMENSION
CREATE OR REPLACE TABLE GOLD.dim_region AS
SELECT DISTINCT
    ROW_NUMBER() OVER (ORDER BY region_code) AS REGION_ID,  -- surrogate key
    region_code AS REGION_CODE,
    CASE region_code
        WHEN 'US' THEN 'United States'
        WHEN 'AU' THEN 'Australia'
        WHEN 'IN' THEN 'India'
        WHEN 'JP' THEN 'Japan'
        WHEN 'GB' THEN 'United Kingdom'
        WHEN 'SG' THEN 'Singapore'
        ELSE 'Unknown'
    END AS REGION_NAME,
    CASE region_code
        WHEN 'US' THEN 'North America'
        WHEN 'AU' THEN 'APAC'
        WHEN 'IN' THEN 'APAC'
        WHEN 'JP' THEN 'APAC'
        WHEN 'GB' THEN 'Europe'
        WHEN 'SG' THEN 'APAC'
        ELSE 'Other'
    END AS REGION_GROUP
FROM (
    -- Collect all region codes from campaigns or users
    SELECT DISTINCT DEVICE_REGION AS region_code FROM SILVER.users
);

-- CREATING CAMPAIGNS FACT TABLE
CREATE OR REPLACE TABLE GOLD.fact_campaigns AS
SELECT 
    c.CAMPAIGN_ID,
    u.USER_ID,
    p.POST_ID,
    r.REGION_ID,
    c.CAMPAIGN_FEE,
    c.BOOST_FEE,
    c.CAMPAIGN_FINISH
FROM SILVER.business_account_campaigns c
LEFT JOIN GOLD.dim_users u ON c.USERNAME = u.USERNAME
LEFT JOIN GOLD.dim_posts p ON c.POST_ID = p.POST_ID
LEFT JOIN GOLD.dim_region r on r.region_code = u.device_region
WHERE u.user_id IS NOT NULL
AND p.post_id IS NOT NULL
AND r.region_id is not NULL;


-- CREATING EVENTS FACT TABLE
CREATE OR REPLACE TABLE GOLD.fact_events AS
SELECT 
    *
FROM SILVER.events e;











