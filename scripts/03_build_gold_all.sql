CREATE OR REPLACE TABLE `tag-specialist.vancouver_crime_data.crime_gold_all`
PARTITION BY incident_month
CLUSTER BY neighbourhood, crime_type AS
SELECT
  *,
  IF(longitude IS NOT NULL AND latitude IS NOT NULL,
     ST_GEOGPOINT(longitude, latitude),
     NULL) AS geo
FROM `tag-specialist.vancouver_crime_data.crime_silver`;
