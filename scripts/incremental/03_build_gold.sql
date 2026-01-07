-- Gold Layer - Incremental Build Script
-- Inserts only NEW data from Silver to Gold (avoiding full table rebuild)
--
-- Key improvements:
-- 1. Uses INSERT instead of CREATE OR REPLACE (preserves existing data)
-- 2. Only processes months newer than latest in Gold (watermark pattern)
-- 3. Maintains partitioning and clustering for query performance

-- Step 1: Find latest month in Gold (watermark)
DECLARE latest_month DATE;

-- Get the latest month already in Gold, or default to very old date
SET latest_month = (
  SELECT COALESCE(MAX(incident_month), DATE('2000-01-01'))
  FROM `tag-specialist.vancouver_crime_data.crime_gold`
);

-- Step 2: Insert only NEW months from Silver
INSERT INTO `tag-specialist.vancouver_crime_data.crime_gold`
SELECT
  crime_type,
  year,
  month,
  day,
  hour,
  minute,
  hundred_block,
  neighbourhood,
  utm_x,
  utm_y,
  latitude,
  longitude,
  incident_datetime,
  incident_date,
  incident_month,
  ST_GEOGPOINT(longitude, latitude) AS geo
FROM `tag-specialist.vancouver_crime_data.crime_silver`
WHERE incident_month > latest_month
  AND longitude IS NOT NULL
  AND latitude IS NOT NULL;

-- Step 3: Display summary
SELECT
  FORMAT('Incremental load complete. Processed months after: %t', latest_month) AS status,
  COUNT(*) AS new_records_added
FROM `tag-specialist.vancouver_crime_data.crime_gold`
WHERE incident_month > latest_month;
