
set -e

PROJECT_ID="tag-specialist"
DATASET_ID="vancouver_crime_data"
TABLE_ID="crime_bronze"
BUCKET_NAME="vancouver_crime_data"
FILE_NAME="crimedata_csv_AllNeighbourhoods_AllYears.csv"


echo "Loading crime data into BigQuery bronze layer"
bq load --replace --source_format=CSV --autodetect --skip_leading_rows=1 ${PROJECT_ID}:${DATASET_ID}.${TABLE_ID} gs://${BUCKET_NAME}/${FILE_NAME}
echo "Crime data loaded into bronze layer successfully"
bq query 'SELECT Count(*) FROM vancouver_crime_data.crime_bronze '
echo "Query executed successfully"