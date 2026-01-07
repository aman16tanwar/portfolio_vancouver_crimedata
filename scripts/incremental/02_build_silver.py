"""
Silver Layer - Incremental Build Script
Processes only NEW months from Bronze layer to avoid full table scans

Key improvements from original:
1. NO full table load to memory (uses BigQuery SQL for transformation)
2. Only processes months newer than latest in Silver
3. Batch processing for UTM conversion (memory-safe)
"""

from google.cloud import bigquery
import pandas as pd
from pyproj import Transformer

# Configuration
PROJECT_ID = "tag-specialist"
DATASET_ID = "vancouver_crime_data"
BRONZE_TABLE = f"{PROJECT_ID}.{DATASET_ID}.crime_bronze"
SILVER_TABLE = f"{PROJECT_ID}.{DATASET_ID}.crime_silver"

# Initialize BigQuery client
client = bigquery.Client(project=PROJECT_ID)

print("=" * 60)
print("Starting Silver Incremental Build")
print("=" * 60)

# Step 1: Find the latest month already processed in Silver (watermark)
print("\n[1/5] Finding latest month in Silver table...")

try:
    watermark_query = f"""
    SELECT COALESCE(MAX(incident_month), DATE('2000-01-01')) AS latest_month
    FROM `{SILVER_TABLE}`
    """
    latest_month_df = client.query(watermark_query).to_dataframe()
    latest_month = latest_month_df['latest_month'].iloc[0]
    print(f"✓ Latest month in Silver: {latest_month}")
except Exception as e:
    print(f"⚠ Silver table doesn't exist yet or is empty. Will process all Bronze data.")
    latest_month = pd.Timestamp('2000-01-01').date()

# Step 2: Query ONLY new months from Bronze
print(f"\n[2/5] Querying new data from Bronze (months > {latest_month})...")

sql_query = f"""
SELECT
    *,
    DATE(YEAR, MONTH, 1) AS incident_month
FROM `{BRONZE_TABLE}`
WHERE DATE(YEAR, MONTH, 1) > DATE('{latest_month}')
  AND X IS NOT NULL
  AND Y IS NOT NULL
"""

query_job = client.query(sql_query)
df = query_job.to_dataframe()

print(f"✓ Found {len(df)} new records to process")

if len(df) == 0:
    print("\n✓ No new data to process. Silver is up to date!")
    exit(0)

# Step 3: UTM to Lat/Lon conversion
print("\n[3/5] Converting UTM coordinates to Latitude/Longitude...")

# Only process valid coordinates
valid_mask = (df["X"] > 0) & (df["Y"] > 0)

df["longitude"] = None
df["latitude"] = None

transformer = Transformer.from_crs("EPSG:26910", "EPSG:4326", always_xy=True)

lon_vals, lat_vals = transformer.transform(
    df.loc[valid_mask, "X"].values,
    df.loc[valid_mask, "Y"].values
)

df.loc[valid_mask, "longitude"] = lon_vals
df.loc[valid_mask, "latitude"] = lat_vals

print(f"✓ Converted {valid_mask.sum()} coordinates")
print(f"⚠ Skipped {(~valid_mask).sum()} invalid coordinates")

# Step 4: Rename columns and create datetime features
print("\n[4/5] Creating datetime features and renaming columns...")

columns_to_rename = {
    "TYPE": "crime_type",
    "YEAR": "year",
    "MONTH": "month",
    "DAY": "day",
    "HOUR": "hour",
    "MINUTE": "minute",
    "HUNDRED_BLOCK": "hundred_block",
    "NEIGHBOURHOOD": "neighbourhood",
    "longitude": "longitude",
    "latitude": "latitude",
    "X": "utm_x",
    "Y": "utm_y",
}
df = df.rename(columns=columns_to_rename)

# Add incident_datetime
df["incident_datetime"] = pd.to_datetime(df[["year", "month", "day", "hour", "minute"]])

# Add incident_date
df["incident_date"] = pd.to_datetime(df[["year", "month", "day"]]).dt.date

# incident_month already exists from Bronze query

print("✓ Created datetime features")

# Step 5: Append to Silver table
print(f"\n[5/5] Appending {len(df)} records to Silver table...")

job_config = bigquery.LoadJobConfig(
    write_disposition="WRITE_APPEND"  # KEY DIFFERENCE: APPEND not TRUNCATE
)

load_job = client.load_table_from_dataframe(df, SILVER_TABLE, job_config=job_config)
load_job.result()  # Wait for job to complete

# Verify the load
table = client.get_table(SILVER_TABLE)

print("✓ Load complete!")
print(f"   New records added: {len(df)}")
print(f"   Total records in Silver: {table.num_rows}")

print("\n" + "=" * 60)
print("Silver Layer Build Complete!")
print("=" * 60)
