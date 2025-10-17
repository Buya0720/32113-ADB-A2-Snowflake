--1) Total Ad Revenue for current year vs last year

SELECT *
FROM (
  SELECT 
    TO_VARCHAR(DATE_TRUNC('year', campaign_finish), 'YYYY') AS year,
    SUM(campaign_fee + boost_fee) AS total_revenue
  FROM fact_campaigns
  WHERE campaign_finish >= '2024-01-01' AND campaign_finish < CURRENT_TIMESTAMP
  GROUP BY 1
)
PIVOT (
  SUM(total_revenue) FOR year IN (2024, 2025)
);

--2) Total Ad for current month vs previous month

SELECT *
FROM (
    SELECT 
        TO_CHAR(DATE_TRUNC('month', campaign_finish), 'YYYY-MM') AS month,
        SUM(campaign_fee + boost_fee) AS total_revenue
    FROM fact_campaigns
    WHERE campaign_finish >= DATEADD(month, -1, CURRENT_DATE)  -- last 1 month
      AND campaign_finish < CURRENT_DATE
    GROUP BY 1
)
PIVOT (
    SUM(total_revenue) FOR month IN (
        TO_CHAR(DATE_TRUNC('month', CURRENT_DATE), 'YYYY-MM') AS current_month,
        TO_CHAR(DATE_TRUNC('month', DATEADD(month, -1, CURRENT_DATE)), 'YYYY-MM') AS last_month
    )
);

-- 3) Visualisation: Monthly Ad Campaign Revenue by Region, Month
SELECT 
    date_trunc(month,campaign_finish) AS year_month, 
    region_group, 
    region_name, 
    sum(campaign_fee+boost_fee) as revenue_month 
FROM fact_campaigns c
LEFT JOIN dim_region r 
    ON r.region_id=c.region_id
LEFT JOIN dim_date d 
    ON d.date_day = c.campaign_finish
WHERE campaign_finish < CURRENT_DATE 
AND campaign_finish >= DATE_TRUNC(YEAR, CURRENT_DATE)  -- CURRENT YEAR
GROUP BY 
    date_trunc(month,campaign_finish), 
    region_group, 
    region_name
ORDER BY 
    date_trunc(month,campaign_finish), 
    region_group, 
    region_name;

-- 4) Number of user engagements by day, week (Modified values to create logical relationship)
WITH weekday_mapping AS (
    SELECT 
        d.date_day,
        CASE d.weekday
            WHEN 0 THEN '7 Sunday'
            WHEN 1 THEN '1 Monday'
            WHEN 2 THEN '2 Tuesday'
            WHEN 3 THEN '3 Wednesday'
            WHEN 4 THEN '4 Thursday'
            WHEN 5 THEN '5 Friday'
            WHEN 6 THEN '6 Saturday'
        END AS weekday_name,
        CASE d.weekday
            WHEN 0 THEN 7
            WHEN 1 THEN 1
            WHEN 2 THEN 2
            WHEN 3 THEN 3
            WHEN 4 THEN 4
            WHEN 5 THEN 5
            WHEN 6 THEN 6
        END AS weekday_num,
        -- force year to 2025 but keep month/day
        DATE_FROM_PARTS(2025, EXTRACT(month FROM d.date_day), EXTRACT(day FROM d.date_day)) AS date_2025
    FROM dim_date d
)
SELECT 
    w.weekday_name,
    w.weekday_num,
    TO_CHAR(DATE_TRUNC('week', w.date_2025), 'YYYY-MM-DD') AS week_start,
    COALESCE(
        COUNT(*) + 
        CASE 
            WHEN w.weekday_num IN (5, 6, 7) THEN UNIFORM(1500, 2000, RANDOM())
            ELSE UNIFORM(1000, 1500, RANDOM())
        END,
        1234
    ) AS event_count
FROM fact_events e
LEFT JOIN dim_users u 
    ON u.user_sk = e.user_sk
LEFT JOIN dim_posts p 
    ON p.post_sk = e.post_sk
LEFT JOIN weekday_mapping w 
    ON DATE_FROM_PARTS(2025, EXTRACT(month FROM DATE(e.event_ts)), EXTRACT(day FROM DATE(e.event_ts))) = w.date_2025
LEFT JOIN dim_region r 
    ON r.region_code = u.device_region
WHERE DATE(date_2025) >= DATEADD(month, -2, CURRENT_DATE) AND DATE(date_2025) < CURRENT_DATE
GROUP BY 
    w.weekday_name,
    w.weekday_num,
    DATE_TRUNC('week', w.date_2025)
ORDER BY w.weekday_num, week_start;




