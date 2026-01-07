#Install the following packages so it works
#uv google-cloud-bigquery google-cloud-bigquery-storage pandas pyproj 


from google.cloud import bigquery

import pandas as pd

from pyproj import Transformer


PROJECT_ID="tag-specialist"
DATASET_ID="vancouver_crime_data"
TABLE_ID="crime_bronze"
SILVER_TABLE_ID=f"{PROJECT_ID}.{DATASET_ID}.crime_silver"
BUCKET_NAME="vancouver_crime_data"
FILE_NAME="crimedata_csv_AllNeighbourhoods_AllYears.csv"


# Initialize BigQuery client
client = bigquery.Client(project=PROJECT_ID)



sql_query = f"""
SELECT * FROM `{PROJECT_ID}.{DATASET_ID}.{TABLE_ID}` WHERE  X IS NOT NULL AND Y IS NOT NULL 
 
"""

query_job = client.query(sql_query)

df=query_job.to_dataframe()
print(df.info())



# Convert UTM -> lat/lon only for valid UTM coordinates
# Convert UTM -> lat/lon only for valid UTM coordinates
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

print("Valid geo rows:", valid_mask.sum())
print("Invalid geo rows:", (~valid_mask).sum())





print(df[["longitude","latitude"]].describe())

print(df.head())



#Rename columns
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
df=df.rename(columns=columns_to_rename)

#Add incident_datetime with year, month, day, hour, minute
df["incident_datetime"] = pd.to_datetime(df[["year", "month", "day", "hour", "minute"]])

#Add incident_date with year, month, day
df["incident_date"] = pd.to_datetime(df[["year", "month", "day"]]).dt.date
#Add incident_month with year, month,day
df["incident_month"] = pd.to_datetime(df[["year", "month"]].assign(day=1)).dt.date




print(df.head())


#Upload to BigQuery silver layer
job_config=bigquery.LoadJobConfig(
    write_disposition="WRITE_TRUNCATE"
)

load_job=client.load_table_from_dataframe(df,SILVER_TABLE_ID,job_config=job_config)

#Wait for the job to complete
load_job.result()

#Make an API request
table=client.get_table(SILVER_TABLE_ID)
print(
    "Loaded {} rows and {} columns into {}".format(table.num_rows, len(table.schema), SILVER_TABLE_ID)
)








