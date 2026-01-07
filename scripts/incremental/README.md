# Incremental Pipeline Scripts

This folder contains **incremental versions** of the data pipeline that only process NEW data, avoiding expensive full table scans and rewrites.

## Key Differences from Original Scripts

| Aspect | Original Scripts | Incremental Scripts |
|--------|-----------------|---------------------|
| **Bronze Load** | `--replace` (deletes all data) | `INSERT` only new months |
| **Silver Processing** | Loads entire Bronze to memory | Queries only new months from Bronze |
| **Gold Build** | `CREATE OR REPLACE` (rebuilds) | `INSERT` only new months |
| **Cost** | Reprocesses everything | Processes only new data |
| **Scalability** | Breaks at ~10M rows (memory) | Scales to billions (SQL-based) |
| **Idempotency** | ❌ Not idempotent | ✅ Idempotent (safe to re-run) |

## How the Incremental Pattern Works

### Month-Level Watermarking

Each layer tracks the **latest month processed** and only loads data from newer months:

```
Bronze: MAX(incident_month) = '2025-12-01'
↓
Staging: Load 2026.csv (contains Jan, Feb, Mar 2026)
↓
Filter: WHERE incident_month > '2025-12-01'
↓
Insert: Only Jan, Feb, Mar 2026 (new data)
```

### Why This Works

**Government data pattern:**
- Data is published in **complete monthly batches**
- February 2026 file contains ALL of January 2026
- March 2026 file contains ALL of January + February 2026
- No partial months, no late-arriving data within a month

**This means:**
- ✅ We can safely filter by `incident_month > latest_month`
- ✅ No need for deduplication or MERGE logic
- ✅ Simple, fast, cost-effective

## Usage

### 1. Initial Load (First Time)

If you haven't run the original pipeline yet:

```bash
# Load historical data (2003-2025)
cd scripts/incremental
sh 01_load_bronze.sh crimedata_csv_AllNeighbourhoods_AllYears.csv
python 02_build_silver.py
bq query --use_legacy_sql=false < 03_build_gold.sql
```

### 2. Monthly Updates

Each month when new data is published:

```bash
# 1. Download 2026.csv from Vancouver Open Data Portal
# 2. Upload to GCS
gsutil cp 2026.csv gs://vancouver_crime_data/

# 3. Run incremental pipeline
cd scripts/incremental
sh 01_load_bronze.sh 2026.csv
python 02_build_silver.py
bq query --use_legacy_sql=false < 03_build_gold.sql
```

### 3. Idempotency Test

Run the pipeline twice with the same file - should insert 0 new records the second time:

```bash
# First run
sh 01_load_bronze.sh 2026.csv
# Output: "New records added: 50000"

# Second run (same file)
sh 01_load_bronze.sh 2026.csv
# Output: "New records added: 0"  ✅ Idempotent!
```

## Script Details

### 01_load_bronze.sh

**What it does:**
1. Loads CSV to staging table (temporary)
2. Adds `incident_month` column
3. Finds latest month in Bronze (`MAX(incident_month)`)
4. Inserts only months > latest_month

**Key SQL:**
```sql
INSERT INTO crime_bronze
SELECT * FROM staging
WHERE incident_month > DATE('2025-12-01')
```

### 02_build_silver.py

**What it does:**
1. Finds latest month in Silver
2. Queries ONLY new months from Bronze (no full table load!)
3. Converts UTM → Lat/Lon for new records only
4. Appends to Silver table

**Key difference:**
```python
# ❌ Original: Loads entire Bronze table
df = client.query("SELECT * FROM bronze").to_dataframe()

# ✅ Incremental: Loads only new months
df = client.query("""
    SELECT * FROM bronze
    WHERE incident_month > '{latest_month}'
""").to_dataframe()
```

### 03_build_gold.sql

**What it does:**
1. Declares watermark variable
2. Inserts only new months from Silver
3. Maintains partitioning by `incident_month`

**Key SQL:**
```sql
INSERT INTO crime_gold
SELECT *, ST_GEOGPOINT(lon, lat) AS geo
FROM crime_silver
WHERE incident_month > latest_month
```

## Cost Comparison

**Original Pipeline (Full Refresh):**
```
Bronze: Process 2M rows (entire table)
Silver: Load 2M rows to memory, transform, write 2M rows
Gold: Rebuild entire table (2M rows)
Cost per run: $X

Monthly cost (4 runs): $4X
```

**Incremental Pipeline:**
```
Bronze: Process 50K rows (1 new month)
Silver: Load 50K rows to memory, transform, write 50K rows
Gold: Insert 50K rows
Cost per run: $Y (where Y << X)

Monthly cost (4 runs): $4Y  💰 ~40x cheaper
```

## Monitoring

After each run, verify the counts:

```sql
-- Check Bronze
SELECT
  incident_month,
  COUNT(*) AS records
FROM `tag-specialist.vancouver_crime_data.crime_bronze`
GROUP BY incident_month
ORDER BY incident_month DESC
LIMIT 12;

-- Check Silver
SELECT
  incident_month,
  COUNT(*) AS records
FROM `tag-specialist.vancouver_crime_data.crime_silver`
GROUP BY incident_month
ORDER BY incident_month DESC
LIMIT 12;

-- Check Gold (should match Silver)
SELECT
  incident_month,
  COUNT(*) AS records
FROM `tag-specialist.vancouver_crime_data.crime_gold`
GROUP BY incident_month
ORDER BY incident_month DESC
LIMIT 12;
```

## Troubleshooting

### "No new data to process"
- ✅ This is normal if you run the pipeline twice with the same file
- Watermark is working correctly

### "Duplicate records in Gold"
- ❌ Check if you accidentally ran original scripts (03_build_gold_geo.sql)
- Run the monitoring queries to find duplicate months
- Delete duplicates and re-run incremental script

### "Script fails with 'table not found'"
- Run the initial load first (step 1 above)
- Scripts expect tables to exist from previous runs

## Next Steps

- [ ] Add data quality tests (ensure new data has no nulls, valid dates, etc.)
- [ ] Set up Cloud Function to trigger on GCS file upload
- [ ] Add alerting for failed pipeline runs
- [ ] Implement dbt for better transformation management
