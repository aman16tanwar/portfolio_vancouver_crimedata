#!/bin/bash
# Bronze Layer - Incremental Load Script
# Loads only NEW months of crime data to avoid duplicates
#
# Usage: ./01_load_bronze.sh <filename>
# Example: ./01_load_bronze.sh 2026.csv

set -e  # Exit on error

PROJECT_ID="tag-specialist"
DATASET_ID="vancouver_crime_data"
BRONZE_TABLE="${PROJECT_ID}:${DATASET_ID}.crime_bronze"
STAGING_TABLE="${PROJECT_ID}:${DATASET_ID}.crime_bronze_staging"
BUCKET_NAME="vancouver_crime_data"

# File name should be passed as argument (e.g., 2026.csv)
FILE_NAME=${1:-"2026.csv"}

echo "================================================"
echo "Starting Bronze Incremental Load"
echo "File: gs://${BUCKET_NAME}/${FILE_NAME}"
echo "================================================"

# Step 1: Load CSV to staging table (temporary table, overwrite each time)
echo ""
echo "[1/4] Loading CSV to staging table..."
bq load --replace \
  --source_format=CSV \
  --autodetect \
  --skip_leading_rows=1 \
  ${STAGING_TABLE} \
  gs://${BUCKET_NAME}/${FILE_NAME}

echo "✓ Loaded to staging table"

# Step 2: Add incident_month column to staging (for watermarking)
echo ""
echo "[2/4] Adding incident_month column to staging..."
bq query --use_legacy_sql=false <<SQL
CREATE OR REPLACE TABLE \`${STAGING_TABLE}\` AS
SELECT
  *,
  DATE(YEAR, MONTH, 1) AS incident_month
FROM \`${STAGING_TABLE}\`
SQL

echo "✓ Added incident_month column"

# Step 3: Find the latest month already in Bronze (watermark)
echo ""
echo "[3/4] Finding latest month in Bronze table..."

# Check if bronze table exists
if bq show ${BRONZE_TABLE} &> /dev/null; then
  LATEST_MONTH=$(bq query --use_legacy_sql=false --format=csv --quiet \
    "SELECT COALESCE(MAX(incident_month), DATE('2000-01-01'))
     FROM \`${BRONZE_TABLE}\`" | tail -n 1)
  echo "✓ Latest month in Bronze: ${LATEST_MONTH}"
else
  echo "⚠ Bronze table doesn't exist yet. Will load all data."
  LATEST_MONTH="2000-01-01"
fi

# Step 4: Insert only NEW months from staging to bronze
echo ""
echo "[4/4] Inserting new data (months > ${LATEST_MONTH})..."

# If bronze table doesn't exist, create it
if ! bq show ${BRONZE_TABLE} &> /dev/null; then
  echo "Creating bronze table..."
  bq query --use_legacy_sql=false <<SQL
CREATE TABLE \`${BRONZE_TABLE}\` AS
SELECT * FROM \`${STAGING_TABLE}\`
WHERE incident_month > DATE('${LATEST_MONTH}')
SQL
else
  # Append only new months
  bq query --use_legacy_sql=false <<SQL
INSERT INTO \`${BRONZE_TABLE}\`
SELECT * FROM \`${STAGING_TABLE}\`
WHERE incident_month > DATE('${LATEST_MONTH}')
SQL
fi

# Get count of new records inserted
NEW_RECORDS=$(bq query --use_legacy_sql=false --format=csv --quiet \
  "SELECT COUNT(*) FROM \`${STAGING_TABLE}\`
   WHERE incident_month > DATE('${LATEST_MONTH}')" | tail -n 1)

echo "✓ Inserted ${NEW_RECORDS} new records"

# Step 5: Verify total count
TOTAL_RECORDS=$(bq query --use_legacy_sql=false --format=csv --quiet \
  "SELECT COUNT(*) FROM \`${BRONZE_TABLE}\`" | tail -n 1)

echo ""
echo "================================================"
echo "Bronze Layer Load Complete!"
echo "New records added: ${NEW_RECORDS}"
echo "Total records in Bronze: ${TOTAL_RECORDS}"
echo "================================================"
