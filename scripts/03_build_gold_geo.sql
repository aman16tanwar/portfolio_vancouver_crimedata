CREATE OR REPLACE TABLE `tag-specialist.vancouver_crime_data.crime_gold_geo`
PARTITION BY incident_month
CLUSTER BY neighbourhood, crime_type AS
SELECT
  *,
  ST_GEOGPOINT(longitude, latitude) AS geo
FROM `tag-specialist.vancouver_crime_data.crime_silver`
WHERE longitude IS NOT NULL AND latitude IS NOT NULL;


