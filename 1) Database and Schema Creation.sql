-- Step 1) Creating database for the project 
CREATE DATABASE IF NOT EXISTS LAB1_GROUP6_ASSIGNMENT2_DB;


-- Step 2) Creating different schemas inside integrated database. 

-- Bronze: Will be used to ingest raw datasets from sources as it is
CREATE SCHEMA IF NOT EXISTS LAB1_GROUP6_ASSIGNMENT2_DB.bronze;

-- Silver: Will be used to store cleaned, deduplicated and curated version of dataset
CREATE SCHEMA IF NOT EXISTS LAB1_GROUP6_ASSIGNMENT2_DB.silver;

-- Gold: Will be used to model datasets in dimensional
CREATE SCHEMA IF NOT EXISTS LAB1_GROUP6_ASSIGNMENT2_DB.gold;










-- 1) Visualisation: Monthly Ad Campaign Revenue by Region, Year_month

create or replace view mart_sales.vw_monthly_ad_revenue_by_region as
select 
    date_trunc('month', c.campaign_finish), 'YYYY-MM') as year_month,
    r.region_group,
    r.region_name,
    sum(c.campaign_fee + c.boost_fee) as revenue_month
from gold.fact_campaigns c
left join gold.dim_region r 
    on r.region_id = c.region_id
left join gold.dim_date d 
    on d.date_day = c.campaign_finish
group by 
    date_trunc('month', c.campaign_finish), 
    r.region_group, 
    r.region_name
order by 
    date_trunc('month', c.campaign_finish), 
    r.region_group, 
    r.region_name;

