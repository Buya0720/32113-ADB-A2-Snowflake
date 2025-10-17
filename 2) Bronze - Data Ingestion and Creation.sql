-- Selecting newly created database and schema
USE DATABASE LAB1_GROUP6_ASSIGNMENT2_DB;
USE SCHEMA BRONZE;

-- STEP 1) Creating bronze layer tables before data creation

--USERS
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
--POSTS
CREATE OR REPLACE TABLE LAB1_GROUP6_ASSIGNMENT2_DB.bronze.posts (
    post_id            VARCHAR,
    author_user_id     VARCHAR,
    content_type       VARCHAR,      -- IMAGE/REEL/STORY
    created_at         TIMESTAMP_NTZ,
    caption_text       VARCHAR,
    language           VARCHAR,
    tag_list           VARIANT
);
--EVENTS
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

-- STEP 2) Creating unclean and raw dataset for POSTS, USERS, EVENTS tables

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

  /* created_at: 1%NULL、the rest is rondom from 2022 to 2024 */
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

-- 