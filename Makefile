# -----------------------------
# Config (edit these once)
# -----------------------------
PROJECT_ID=tag-specialist
DATASET_ID=vancouver_crime_data

BRONZE_TABLE=crime_bronze
SILVER_TABLE=crime_silver
GOLD_ALL_TABLE=crime_gold_all
GOLD_GEO_TABLE=crime_gold_geo

# Script paths
BRONZE_SCRIPT=scripts/01_load_bronze.sh
SILVER_SCRIPT=scripts/02_build_silver.py
GOLD_ALL_SQL=scripts/03_build_gold_all.sql
GOLD_GEO_SQL=scripts/03_build_gold_geo.sql


# -----------------------------
# Targets
# -----------------------------

help:
	@echo "Available commands:"
	@echo "  make bronze     -> Load Bronze table from GCS to BigQuery"
	@echo "  make silver     -> Build Silver table (Python transform)"
	@echo "  make gold_all   -> Build Gold ALL table (includes all crimes)"
	@echo "  make gold_geo   -> Build Gold GEO table (geo-valid crimes only)"
	@echo "  make validate   -> Run validation queries"
	@echo "  make all        -> Run full pipeline (bronze -> silver -> gold_all -> gold_geo -> validate)"


bronze:
	@echo "🚀 Running Bronze ingestion..."
	bash $(BRONZE_SCRIPT)


silver:
	@echo "🚀 Running Silver transformation..."
	uv run python $(SILVER_SCRIPT)


gold_all:
	@echo "🚀 Running Gold ALL build..."
	bq query --use_legacy_sql=false < $(GOLD_ALL_SQL)


gold_geo:
	@echo "🚀 Running Gold GEO build..."
	bq query --use_legacy_sql=false < $(GOLD_GEO_SQL)


validate:
	@echo "🔎 Validating row counts..."
	bq query --use_legacy_sql=false --nouse_cache \
	"SELECT COUNT(*) AS bronze_rows FROM \`$(PROJECT_ID).$(DATASET_ID).$(BRONZE_TABLE)\`"
	bq query --use_legacy_sql=false --nouse_cache \
	"SELECT COUNT(*) AS silver_rows FROM \`$(PROJECT_ID).$(DATASET_ID).$(SILVER_TABLE)\`"
	bq query --use_legacy_sql=false --nouse_cache \
	"SELECT COUNT(*) AS gold_all_rows FROM \`$(PROJECT_ID).$(DATASET_ID).$(GOLD_ALL_TABLE)\`"
	bq query --use_legacy_sql=false --nouse_cache \
	"SELECT COUNT(*) AS gold_geo_rows FROM \`$(PROJECT_ID).$(DATASET_ID).$(GOLD_GEO_TABLE)\`"


all: bronze silver gold_all gold_geo validate
	@echo "✅ Pipeline completed: bronze -> silver -> gold_all -> gold_geo"
