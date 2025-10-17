
-- Create schemas for each layer, three schemas are created bronze, and silver
CREATE SCHEMA IF NOT EXISTS LAB1_GROUP6_ASSIGNMENT2_DB.bronze;
CREATE SCHEMA IF NOT EXISTS LAB1_GROUP6_ASSIGNMENT2_DB.silver;

-- create bronze layer tables
CREATE OR REPLACE TABLE LAB1_GROUP6_ASSIGNMENT2_DB.bronze.users (
    user_id            VARCHAR,
    username           VARCHAR,
    created_at         TIMESTAMP_NTZ,
    locale             VARCHAR,
    privacy_flag       BOOLEAN,
    account_type       VARCHAR,      -- PERSONAL/CREATOR/BUSINESS
    device_region      VARCHAR,
    age_bucket         VARCHAR
);



CREATE OR REPLACE TABLE LAB1_GROUP6_ASSIGNMENT2_DB.bronze.posts (
    post_id            VARCHAR,
    author_user_id     VARCHAR,
    content_type       VARCHAR,      -- IMAGE/REEL/STORY
    created_at         TIMESTAMP_NTZ,
    caption_text       VARCHAR,
    language           VARCHAR,
    tag_list           VARIANT
);


CREATE OR REPLACE TABLE LAB1_GROUP6_ASSIGNMENT2_DB.bronze.events (
    event_id           VARCHAR,
    user_id            VARCHAR,
    post_id            VARCHAR,
    event_type         VARCHAR,      -- LIKE/SAVE/COMMENT/SHARE/VIEW/STORY_VIEW
    event_ts           TIMESTAMP_NTZ,
    session_id         VARCHAR,
    device             VARCHAR,
    dwell_time_ms      NUMBER(10,0)  -- null 可
);

 -- Bronze: intentionally dirty users
INSERT INTO LAB1_GROUP6_ASSIGNMENT2_DB.bronze.users
SELECT
  /* user_id: duplicate data ID(U0001 - U0006) */
  IFF(UNIFORM(0,100,RANDOM()) < 1, NULL,
      IFF(UNIFORM(0,100,RANDOM()) < 6,
          ARRAY_CONSTRUCT('U0001','U0002','U0003','U0004','U0005','U0006')
              [UNIFORM(0,5,RANDOM())]::STRING,
          'U' || LPAD(SEQ4()::STRING, 4, '0')
      )
  ) AS user_id,

  /* username: 1%NULL */
  IFF(UNIFORM(0,100,RANDOM()) < 1, NULL,
      LOWER(ARRAY_CONSTRUCT('john','jane','ali','sarah','mike','ana','lisa','raj','tom','emily')
          [UNIFORM(0,9,RANDOM())]::STRING)
      || '_' || LPAD(SEQ4()::STRING, 3, '0')
  ) AS username,

  /* created_at: 1%NULL、the rest is random from 2022 to 2024 */
  IFF(UNIFORM(0,100,RANDOM()) < 1, NULL,
      DATEADD('minute', UNIFORM(0, 24*60*365*3, RANDOM()),
              TO_TIMESTAMP_NTZ('2022-01-01'))
  ) AS created_at,

  /* locale: 1%NULL */
  IFF(UNIFORM(0,100,RANDOM()) < 1, NULL,
      ARRAY_CONSTRUCT('en_US','ja_JP','en_AU','zh_CN','ko_KR','es_ES')
        [UNIFORM(0,5,RANDOM())]::STRING
  ) AS locale,

  /* privacy_flag: 1%NULL、TRUE/FALSE */
  IFF(UNIFORM(0,100,RANDOM()) < 1, NULL,
      IFF(UNIFORM(0,9,RANDOM()) < 2, TRUE, FALSE)
  ) AS privacy_flag,

  /* account_type: 1%NULL、PERSONAL/BUSINESS */
  IFF(UNIFORM(0,100,RANDOM()) < 1, NULL,
      ARRAY_CONSTRUCT('PERSONAL','BUSINESS')[UNIFORM(0,1,RANDOM())]::STRING
  ) AS account_type,

  /* device_region: 1%NULL */
  IFF(UNIFORM(0,100,RANDOM()) < 1, NULL,
      ARRAY_CONSTRUCT('AU','JP','US','SG','IN','GB')
        [UNIFORM(0,5,RANDOM())]::STRING
  ) AS device_region,

  /* age_bucket: 1%NULL */
  IFF(UNIFORM(0,100,RANDOM()) < 1, NULL,
      ARRAY_CONSTRUCT('<=18','19-24','25-34','35-44','45-54','55+')
        [UNIFORM(0,5,RANDOM())]::STRING
  ) AS age_bucket

FROM TABLE(GENERATOR(ROWCOUNT => 1000));

-- View all inserted records in the Bronze user table
SELECT * from LAB1_GROUP6_ASSIGNMENT2_DB.bronze.users;

-- Check for duplicate user_id values
SELECT user_id, COUNT(*) c FROM LAB1_GROUP6_ASSIGNMENT2_DB.bronze.users
GROUP BY user_id HAVING c > 1 ORDER BY c DESC;

-- Count the number of NULL values for each column
SELECT
  COUNT_IF(user_id IS NULL)       AS null_user_id,
  COUNT_IF(username IS NULL)      AS null_username,
  COUNT_IF(created_at IS NULL)    AS null_created_at,
  COUNT_IF(locale IS NULL)        AS null_locale,
  COUNT_IF(privacy_flag IS NULL)  AS null_privacy_flag,
  COUNT_IF(account_type IS NULL)  AS null_account_type,
  COUNT_IF(device_region IS NULL) AS null_device_region,
  COUNT_IF(age_bucket IS NULL)    AS null_age_bucket
FROM LAB1_GROUP6_ASSIGNMENT2_DB.bronze.users;


-- Insert 5,000 dummy posts
INSERT INTO LAB1_GROUP6_ASSIGNMENT2_DB.bronze.posts
SELECT
  -- post_id: 1% NULL, 4% duplicates from a fixed set, rest sequential P0001, P0002, ...
  IFF(UNIFORM(0,100,RANDOM()) < 1, NULL,
      IFF(UNIFORM(0,100,RANDOM()) < 4,
          ARRAY_CONSTRUCT('P0001','P0002','P0003','P0004','P0005','P0006')
              [UNIFORM(0,5,RANDOM())]::STRING,
          'P' || LPAD(SEQ4()::STRING, 4, '0')
      )
  ) AS post_id,

  -- author_user_id: 1% NULL, otherwise distributed evenly from users table
  IFF(UNIFORM(0,100,RANDOM()) < 1, NULL, t.user_id) AS author_user_id,

  -- content_type: 1% NULL, otherwise IMAGE (60%), REEL (30%), STORY (10%)
  IFF(UNIFORM(0,100,RANDOM()) < 1, NULL,
      IFF(UNIFORM(1,100,RANDOM()) <= 60, 'IMAGE',
          IFF(UNIFORM(1,100,RANDOM()) <= 90, 'REEL', 'STORY')
      )
  ) AS content_type,

  -- created_at: 1% NULL, otherwise random timestamp between 2022-01-01 and 2025-01-01
  IFF(UNIFORM(0,100,RANDOM()) < 1, NULL,
      DATEADD('minute', UNIFORM(0, 24*60*365*3, RANDOM()),
              TO_TIMESTAMP_NTZ('2022-01-01'))
  ) AS created_at,

  -- caption_text: 2% NULL, otherwise composed of random words + sequential suffix
  IFF(UNIFORM(0,100,RANDOM()) < 2, NULL,
      ARRAY_CONSTRUCT('amazing','sunny','cozy','delicious','urban',
                      'weekend','vibes','daily','travel','study')
        [UNIFORM(0,9,RANDOM())]::STRING
      || ' '
      || ARRAY_CONSTRUCT('morning','lunch','spot','view','routine',
                         'update','challenge','walk','recipe','hack')
           [UNIFORM(0,9,RANDOM())]::STRING
      || ' #' ||
         ARRAY_CONSTRUCT('life','food','australia','sydney','uni',
                         'cloud','dev','music','fitness','coffee')
           [UNIFORM(0,9,RANDOM())]::STRING
      || '_' || LPAD(SEQ4()::STRING, 4, '0')
  ) AS caption_text,

  -- language: 1% NULL, otherwise randomly chosen
  IFF(UNIFORM(0,100,RANDOM()) < 1, NULL,
      ARRAY_CONSTRUCT('en','ja','zh','ko','es','fr')
        [UNIFORM(0,5,RANDOM())]::STRING
  ) AS language,

  -- tag_list (VARIANT): 10% empty array, otherwise random subset of tags
  IFF(UNIFORM(0,9,RANDOM()) = 0,
      ARRAY_CONSTRUCT(),
      ARRAY_COMPACT(ARRAY_CONSTRUCT(
        IFF(UNIFORM(0,100,RANDOM()) < 40, 'travel',  NULL),
        IFF(UNIFORM(0,100,RANDOM()) < 35, 'food',    NULL),
        IFF(UNIFORM(0,100,RANDOM()) < 25, 'study',   NULL),
        IFF(UNIFORM(0,100,RANDOM()) < 20, 'cloud',   NULL),
        IFF(UNIFORM(0,100,RANDOM()) < 15, 'music',   NULL),
        IFF(UNIFORM(0,100,RANDOM()) < 15, 'fitness', NULL)
      ))
  )::VARIANT AS tag_list

FROM (
  -- Generate 5,000 rows and evenly distribute author_user_id from users table
  WITH users_enum AS (
    SELECT user_id,
           ROW_NUMBER() OVER (ORDER BY user_id) AS rn,
           COUNT(*) OVER () AS n_users
    FROM LAB1_GROUP6_ASSIGNMENT2_DB.bronze.users
    WHERE user_id IS NOT NULL
  ),
  g AS (
    SELECT SEQ4() AS s
    FROM TABLE(GENERATOR(ROWCOUNT => 5000))
  )
  SELECT g.s, u.user_id
  FROM g
  JOIN users_enum u
    ON u.rn = 1 + MOD(g.s, NULLIF(u.n_users,0))
) t;

-- View all inserted records in the Bronze posts table
SELECT * FROM LAB1_GROUP6_ASSIGNMENT2_DB.bronze.posts;

-- Check for duplicate post_id values (limit to top 10)
SELECT post_id, COUNT(*) c FROM LAB1_GROUP6_ASSIGNMENT2_DB.bronze.posts
GROUP BY post_id HAVING c > 1 ORDER BY c DESC LIMIT 10;

-- Count the number of NULL values for each column in the posts table
SELECT
  COUNT_IF(post_id IS NULL)       AS null_post_id,
  COUNT_IF(author_user_id IS NULL)AS null_author_user_id,
  COUNT_IF(content_type IS NULL)  AS null_content_type,
  COUNT_IF(created_at IS NULL)    AS null_created_at,
  COUNT_IF(caption_text IS NULL)  AS null_caption_text,
  COUNT_IF(language IS NULL)      AS null_language
FROM LAB1_GROUP6_ASSIGNMENT2_DB.bronze.posts;


-- Insert 5,000 events
INSERT INTO LAB1_GROUP6_ASSIGNMENT2_DB.bronze.events
SELECT
  -- event_id: 1% NULL, 3% duplicates from a fixed set, otherwise sequential E00001, E00002...
  IFF(UNIFORM(0,100,RANDOM()) < 1, NULL,
      IFF(UNIFORM(0,100,RANDOM()) < 3,
          ARRAY_CONSTRUCT('E0001','E0002','E0003','E0004','E0005','E0006')
            [UNIFORM(0,5,RANDOM())]::STRING,
          'E' || LPAD(CAST(SEQ4() AS STRING), 4, '0')
      )
  ) AS event_id,

  -- user_id: 1% NULL, otherwise joined from users table
  IFF(UNIFORM(0,100,RANDOM()) < 1, NULL, t.user_id) AS user_id,

  -- post_id: 1% NULL, otherwise joined from posts table
  IFF(UNIFORM(0,100,RANDOM()) < 1, NULL, t.post_id) AS post_id,

  -- event_type: 1% NULL, otherwise weighted distribution
  IFF(UNIFORM(0,100,RANDOM()) < 1, NULL,
      CASE 
        WHEN UNIFORM(1,100,RANDOM()) <= 40 THEN 'VIEW'
        WHEN UNIFORM(1,100,RANDOM()) <= 65 THEN 'LIKE'
        WHEN UNIFORM(1,100,RANDOM()) <= 80 THEN 'COMMENT'
        WHEN UNIFORM(1,100,RANDOM()) <= 90 THEN 'SAVE'
        WHEN UNIFORM(1,100,RANDOM()) <= 97 THEN 'SHARE'
        ELSE 'STORY_VIEW'
      END
  ) AS event_type,

  -- event_ts: 1% NULL, otherwise random timestamp between 2022-01-01 and ~3 years later
  IFF(UNIFORM(0,100,RANDOM()) < 1, NULL,
      DATEADD('second', UNIFORM(0, 24*60*60*365*3, RANDOM()), 
              TO_TIMESTAMP_NTZ('2022-01-01'))
  ) AS event_ts,

  -- session_id: 2% NULL, otherwise sequential S00001...
  IFF(UNIFORM(0,100,RANDOM()) < 2, NULL,
      'S' || LPAD(CAST(SEQ4() AS STRING), 5, '0')
  ) AS session_id,

  -- device: 1% NULL, otherwise random pick
  IFF(UNIFORM(0,100,RANDOM()) < 1, NULL,
      ARRAY_CONSTRUCT('iOS','Android','Web','Tablet')
        [UNIFORM(0,3,RANDOM())]::STRING
  ) AS device,

  -- dwell_time_ms: 15% NULL, otherwise 100–10000 ms
  IFF(UNIFORM(0,100,RANDOM()) < 15, NULL,
      UNIFORM(100,10000,RANDOM())
  ) AS dwell_time_ms

FROM (
  -- Generate 5,000 rows and map evenly to users and posts
  WITH users_enum AS (
    SELECT user_id,
           ROW_NUMBER() OVER (ORDER BY user_id) AS rn,
           COUNT(*) OVER () AS n_users
    FROM LAB1_GROUP6_ASSIGNMENT2_DB.bronze.users
    WHERE user_id IS NOT NULL
  ),
  posts_enum AS (
    SELECT post_id,
           ROW_NUMBER() OVER (ORDER BY post_id) AS rn,
           COUNT(*) OVER () AS n_posts
    FROM LAB1_GROUP6_ASSIGNMENT2_DB.bronze.posts
    WHERE post_id IS NOT NULL
  ),
  g AS (
    SELECT SEQ4() AS s
    FROM TABLE(GENERATOR(ROWCOUNT => 5000))
  )
  SELECT g.s, u.user_id, p.post_id
  FROM g
  JOIN users_enum u ON u.rn = 1 + MOD(g.s, NULLIF(u.n_users,0))
  JOIN posts_enum p ON p.rn = 1 + MOD(g.s, NULLIF(p.n_posts,0))
) t;

-- View all inserted records in the Bronze events table
select * from LAB1_GROUP6_ASSIGNMENT2_DB.bronze.events;

-- Check for duplicate event_id values (limit to top 10)
SELECT event_id, COUNT(*) AS c
FROM LAB1_GROUP6_ASSIGNMENT2_DB.bronze.events
GROUP BY event_id
HAVING c > 1
ORDER BY c DESC
LIMIT 10;

-- Count the number of NULL values for each column in the events table
SELECT
  COUNT_IF(event_id IS NULL)      AS null_event_id,
  COUNT_IF(user_id IS NULL)       AS null_user_id,
  COUNT_IF(post_id IS NULL)       AS null_post_id,
  COUNT_IF(event_type IS NULL)    AS null_event_type,
  COUNT_IF(event_ts IS NULL)      AS null_event_ts,
  COUNT_IF(session_id IS NULL)    AS null_session_id,
  COUNT_IF(device IS NULL)        AS null_device,
  COUNT_IF(dwell_time_ms IS NULL) AS null_dwell_time
FROM LAB1_GROUP6_ASSIGNMENT2_DB.bronze.events;

USE DATABASE LAB1_GROUP6_ASSIGNMENT2_DB;
USE SCHEMA SILVER;

-- surrogate key sequences
CREATE OR REPLACE SEQUENCE LAB1_GROUP6_ASSIGNMENT2_DB.silver.seq_user_sk  START = 1 INCREMENT = 1;
CREATE OR REPLACE SEQUENCE LAB1_GROUP6_ASSIGNMENT2_DB.silver.seq_post_sk  START = 1 INCREMENT = 1;
CREATE OR REPLACE SEQUENCE LAB1_GROUP6_ASSIGNMENT2_DB.silver.seq_event_sk START = 1 INCREMENT = 1;

-- Users (cleaned)
CREATE OR REPLACE TABLE LAB1_GROUP6_ASSIGNMENT2_DB.silver.users (
  user_sk        NUMBER          NOT NULL,
  user_id        STRING          NOT NULL,              -- business key
  username       STRING,
  created_at     TIMESTAMP_NTZ,
  locale         STRING,                                -- validated to allowlist
  privacy_flag   BOOLEAN,
  account_type   STRING,                                -- PERSONAL or BUSINESS
  device_region  STRING,                                -- AU/JP/US/SG/IN/GB
  age_bucket     STRING,
  src_loaded_at  TIMESTAMP_NTZ DEFAULT CURRENT_TIMESTAMP()
);

-- Posts (cleaned)
CREATE OR REPLACE TABLE LAB1_GROUP6_ASSIGNMENT2_DB.silver.posts (
  post_sk        NUMBER          NOT NULL,
  post_id        STRING          NOT NULL,              -- business key
  author_user_sk NUMBER          NOT NULL,              -- FK to silver.users
  content_type   STRING,                                -- IMAGE/REEL/STORY
  created_at     TIMESTAMP_NTZ,
  caption_text   STRING,
  language       STRING,                                -- en/ja/zh/ko/es/fr
  src_loaded_at  TIMESTAMP_NTZ DEFAULT CURRENT_TIMESTAMP()
);

-- Optional normalized post tags
CREATE OR REPLACE TABLE LAB1_GROUP6_ASSIGNMENT2_DB.silver.post_tags (
  post_sk        NUMBER          NOT NULL,
  tag            STRING          NOT NULL
);

-- Events (cleaned fact)
CREATE OR REPLACE TABLE LAB1_GROUP6_ASSIGNMENT2_DB.silver.events (
  event_sk       NUMBER          NOT NULL,
  event_id       STRING,                                  -- may be null/dup in bronze
  user_sk        NUMBER          NOT NULL,
  post_sk        NUMBER          NOT NULL,
  event_type     STRING          NOT NULL,                -- VIEW/LIKE/COMMENT/SAVE/SHARE/STORY_VIEW
  event_ts       TIMESTAMP_NTZ   NOT NULL,
  session_id     STRING,
  device         STRING,                                  -- iOS/Android/Web/Tablet
  dwell_time_ms  NUMBER(10,0),
  src_loaded_at  TIMESTAMP_NTZ DEFAULT CURRENT_TIMESTAMP()
);

--INSERT and de-duplicate user data from bronze layer into silver layer tables

INSERT INTO LAB1_GROUP6_ASSIGNMENT2_DB.silver.users
SELECT
  LAB1_GROUP6_ASSIGNMENT2_DB.silver.seq_user_sk.NEXTVAL                     AS user_sk,
  b.user_id                                                                 AS user_id,
  b.username                                                                AS username,
  b.created_at                                                              AS created_at,
  -- locale allowlist
  CASE WHEN b.locale IN ('en_US','ja_JP','en_AU','zh_CN','ko_KR','es_ES')
       THEN b.locale END                                                    AS locale,
  b.privacy_flag                                                            AS privacy_flag,
  -- normalize account_type to PERSONAL/BUSINESS only
  CASE WHEN b.account_type IN ('PERSONAL','BUSINESS')
       THEN b.account_type END                                              AS account_type,
  CASE WHEN b.device_region IN ('AU','JP','US','SG','IN','GB')
       THEN b.device_region END                                             AS device_region,
  CASE WHEN b.age_bucket IN ('<=18','19-24','25-34','35-44','45-54','55+')
       THEN b.age_bucket END                                                AS age_bucket,
  CURRENT_TIMESTAMP()                                                       AS src_loaded_at
FROM (
  SELECT *
  FROM LAB1_GROUP6_ASSIGNMENT2_DB.bronze.users
  WHERE user_id IS NOT NULL                            -- drop rows with missing BK
  QUALIFY ROW_NUMBER() OVER (PARTITION BY user_id
                             ORDER BY created_at DESC NULLS LAST, username DESC) = 1
) b;

-- View all inserted records in the Silver users table
select * from LAB1_GROUP6_ASSIGNMENT2_DB.silver.users;

--INSERT and de-duplicate post data from bronze layer into silver layer tables
INSERT INTO LAB1_GROUP6_ASSIGNMENT2_DB.silver.posts
WITH u AS (
  SELECT user_id, user_sk FROM LAB1_GROUP6_ASSIGNMENT2_DB.silver.users
),
b AS (
  SELECT *
  FROM LAB1_GROUP6_ASSIGNMENT2_DB.bronze.posts
  WHERE post_id IS NOT NULL
  QUALIFY ROW_NUMBER() OVER (PARTITION BY post_id
                             ORDER BY created_at DESC NULLS LAST) = 1
)
SELECT
  LAB1_GROUP6_ASSIGNMENT2_DB.silver.seq_post_sk.NEXTVAL                                    AS post_sk,
  b.post_id                                                                 AS post_id,
  u.user_sk                                                                 AS author_user_sk,
  CASE WHEN b.content_type IN ('IMAGE','REEL','STORY') THEN b.content_type END  AS content_type,
  b.created_at                                                              AS created_at,
  NULLIF(TRIM(b.caption_text), '')                                          AS caption_text,
  CASE WHEN b.language IN ('en','ja','zh','ko','es','fr') THEN b.language END   AS language,
  CURRENT_TIMESTAMP()                                                       AS src_loaded_at
FROM b
JOIN u
  ON b.author_user_id = u.user_id;           -- discard posts with unknown user



--INSERT and de-duplicate events data from bronze layer into silver layer tables
INSERT INTO LAB1_GROUP6_ASSIGNMENT2_DB.silver.events
WITH u AS (SELECT user_id, user_sk FROM LAB1_GROUP6_ASSIGNMENT2_DB.silver.users),
     p AS (SELECT post_id, post_sk FROM LAB1_GROUP6_ASSIGNMENT2_DB.silver.posts),
     base AS (
       SELECT
         e.event_id,
         e.user_id,
         e.post_id,
         e.event_type,
         e.event_ts,
         e.session_id,
         e.device,
         e.dwell_time_ms
       FROM LAB1_GROUP6_ASSIGNMENT2_DB.bronze.events e
     ),
     joined AS (
       SELECT
         b.*,
         u.user_sk,
         p.post_sk,
         COALESCE(
           b.event_id,
           CONCAT_WS('|', b.user_id, b.post_id, TO_VARCHAR(b.event_ts))
         ) AS dedupe_key
       FROM base b
       JOIN u ON b.user_id = u.user_id
       JOIN p ON b.post_id = p.post_id
       WHERE b.event_type IS NOT NULL
         AND b.event_ts   IS NOT NULL
     )
SELECT
  LAB1_GROUP6_ASSIGNMENT2_DB.silver.seq_event_sk.NEXTVAL AS event_sk,  -- ★ seq_name.NEXTVAL
  event_id,
  user_sk,
  post_sk,
  event_type,
  event_ts,
  session_id,
  device,
  dwell_time_ms,
  CURRENT_TIMESTAMP()                     AS src_loaded_at
FROM joined
QUALIFY ROW_NUMBER() OVER (
          PARTITION BY dedupe_key
          ORDER BY event_ts DESC, event_id DESC NULLS LAST
       ) = 1;

-- counts
SELECT 'users' AS t, COUNT(*) c FROM LAB1_GROUP6_ASSIGNMENT2_DB.silver.users
UNION ALL
SELECT 'posts', COUNT(*) FROM LAB1_GROUP6_ASSIGNMENT2_DB.silver.posts
UNION ALL
SELECT 'events', COUNT(*) FROM LAB1_GROUP6_ASSIGNMENT2_DB.silver.events;

-- FK integrity
SELECT COUNT(*) invalid_posts
FROM LAB1_GROUP6_ASSIGNMENT2_DB.silver.posts p
LEFT JOIN LAB1_GROUP6_ASSIGNMENT2_DB.silver.users u ON p.author_user_sk = u.user_sk
WHERE u.user_sk IS NULL;

SELECT COUNT(*) invalid_events
FROM LAB1_GROUP6_ASSIGNMENT2_DB.silver.events e
LEFT JOIN LAB1_GROUP6_ASSIGNMENT2_DB.silver.users u ON e.user_sk = u.user_sk
LEFT JOIN LAB1_GROUP6_ASSIGNMENT2_DB.silver.posts  p ON e.post_sk = p.post_sk
WHERE u.user_sk IS NULL OR p.post_sk IS NULL;

-- distributions (spot checks)
SELECT account_type, COUNT(*) FROM LAB1_GROUP6_ASSIGNMENT2_DB.silver.users GROUP BY 1;
SELECT content_type, COUNT(*) FROM LAB1_GROUP6_ASSIGNMENT2_DB.silver.posts GROUP BY 1;
SELECT event_type, COUNT(*) FROM LAB1_GROUP6_ASSIGNMENT2_DB.silver.events GROUP BY 1 ORDER BY 2 DESC;


select * from LAB1_GROUP6_ASSIGNMENT2_DB.GOLD.FACT_EVENTS;

SELECT campaign_id, COUNT(*) c FROM LAB1_GROUP6_ASSIGNMENT2_DB.BRONZE.BUSINESS_ACCOUNT_CAMPAIGNS
GROUP BY campaign_id HAVING c > 1 ORDER BY c DESC;

-- drop table LAB1_GROUP6_ASSIGNMENT2_DB.GOLD.POST_DAILY_ENGAGEMENT;

--defining database
use database LAB1_GROUP6_ASSIGNMENT2_DB;

--defining schema
use schema gold;


-- fact_campaign joined with all dimensions
select * from fact_campaigns c
left join dim_region r on r.region_id=c.region_id
left join dim_users u on u.user_id = c.user_id
left join dim_posts p on p.post_id = c.post_id
left join dim_date d on d.date_day = c.campaign_finish;


-- fact_events joined with all dimensions
select * from fact_events e
left join dim_users u on u.user_sk = e.user_sk
left join dim_posts p on p.post_sk = e.post_sk
left join dim_date d on d.date_day = date(e.event_ts)
left join dim_region r on r.region_code = u.device_region;


--example report view for monthly ad campaigns revenue by region
select date_trunc(month,campaign_finish) as year_month, region_group, region_name, sum(campaign_fee+boost_fee) as revenue_month from fact_campaigns c
left join dim_region r on r.region_id=c.region_id
left join dim_date d on d.date_day = c.campaign_finish
group by date_trunc(month,campaign_finish), region_group, region_name
order by date_trunc(month,campaign_finish), region_group, region_name;

-- user engagement by day of the week 
select d.weekday, count(*) 
from fact_events e
left join dim_users u on u.user_sk = e.user_sk
left join dim_posts p on p.post_sk = e.post_sk
left join dim_date d on d.date_day = date(e.event_ts)
left join dim_region r on r.region_code = u.device_region
group by d.weekday
order by d.weekday;

USE SCHEMA GOLD;
SHOW TABLES;

