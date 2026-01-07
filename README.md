# Vancouver Crime Data Pipeline

## Project Overview

This project is an ETL/ELT pipeline that processes crime data from the city of Vancouver. The data is extracted from a raw CSV file, transformed, and loaded into a BigQuery data warehouse. The pipeline follows a medallion architecture (Bronze -> Silver -> Gold) to progressively refine the data.

The goal of this project is to create a clean, analysis-ready dataset that can be used for data analysis, visualization, and building machine learning models.

## Data Source

The crime data is sourced from the [Vancouver Police Department's Open Data Portal](https://geodash.vpd.ca/opendata/). The dataset contains crime incidents reported across various neighbourhoods in Vancouver, including information about:

*   Crime type
*   Date and time of occurrence
*   Location (hundred block, neighbourhood, UTM coordinates)

The raw CSV file (`crimedata_csv_AllNeighbourhoods_AllYears.csv`) should be placed in the project root directory.

## Project Structure

```
.
├── README.md                                    # Project documentation
├── pyproject.toml                               # Python dependencies (uv format)
├── uv.lock                                      # Lock file for reproducible builds
├── Makefile                                     # Build automation tasks
├── .env                                         # Environment variables (not tracked in git)
├── .python-version                              # Python version specification
├── crimedata_csv_AllNeighbourhoods_AllYears.csv # Raw crime data CSV
├── scripts/
│   ├── 01_load_bronze.sh                        # Loads raw data to BigQuery Bronze table
│   ├── 02_build_silver.py                       # Transforms data to Silver table
│   ├── 03_build_gold_geo.sql                    # Creates Gold table with geospatial features
│   └── 03_build_gold_all.sql                    # Alternative Gold table configuration
└── notebook/
    └── main.ipynb                               # Jupyter notebook for analysis
```

## Architecture

The pipeline is built on Google Cloud Platform (GCP) and uses the following services:

*   **Google Cloud Storage (GCS):** For storing the raw CSV data.
*   **BigQuery:** As the data warehouse for the bronze, silver, and gold data layers.

### Architecture Diagram

```
[GCS Bucket] --(01_load_bronze.sh)--> [BigQuery Bronze Table] --(02_build_silver.py)--> [BigQuery Silver Table] --(03_build_gold.sql)--> [BigQuery Gold Table]
```

### Data Layers

*   **Bronze:** Raw, unfiltered data loaded directly from the source CSV.
*   **Silver:** Cleaned and transformed data. This includes:
    *   Coordinate system conversion (UTM to Lat/Lon)
    *   Column renaming
    *   Creation of datetime features
*   **Gold:** Enriched and optimized data, ready for analytics. This includes:
    *   Creation of a `GEOGRAPHY` data type for geospatial analysis.
    *   Partitioning and clustering for query optimization.

## Setup and Installation

### Prerequisites

*   **Python 3.12+**: Ensure Python is installed on your system
*   **uv**: Fast Python package installer ([installation guide](https://github.com/astral-sh/uv))
*   **Google Cloud SDK**: Install `gcloud` CLI ([installation guide](https://cloud.google.com/sdk/docs/install))
*   **Google Cloud Project**: A GCP project with billing enabled
*   **GCS Bucket**: A Google Cloud Storage bucket to store the raw CSV data

### Installation Steps

1.  **Clone the repository:**
    ```bash
    git clone <your-repo-url>
    cd Vancouver_Crime_Data
    ```

2.  **Install uv** (if not already installed):
    ```bash
    curl -LsSf https://astral.sh/uv/install.sh | sh
    ```

3.  **Create and activate a virtual environment using uv:**
    ```bash
    uv venv
    source .venv/bin/activate  # On Windows: .venv\Scripts\activate
    ```

4.  **Install dependencies:**
    ```bash
    uv pip install -e .
    ```

5.  **Authenticate with Google Cloud:**
    ```bash
    gcloud auth login
    gcloud auth application-default login
    gcloud config set project YOUR_PROJECT_ID
    ```

6.  **Download the crime data:**
    *   Visit the [Vancouver Police Department's Open Data Portal](https://geodash.vpd.ca/opendata/)
    *   Download the crime data CSV file
    *   Place it in the project root directory as `crimedata_csv_AllNeighbourhoods_AllYears.csv`

## Configuration

Before running the pipeline, you need to configure your GCP settings:

1.  **Update the scripts with your GCP details:**
    *   Edit `scripts/01_load_bronze.sh`:
        *   `PROJECT_ID`: Your GCP project ID
        *   `DATASET_ID`: Your BigQuery dataset name (e.g., `vancouver_crime_data`)
        *   `BUCKET_NAME`: Your GCS bucket name

    *   Edit `scripts/02_build_silver.py`:
        *   `PROJECT_ID`: Your GCP project ID
        *   `DATASET_ID`: Your BigQuery dataset name
        *   `BUCKET_NAME`: Your GCS bucket name

2.  **Create the BigQuery dataset:**
    ```bash
    bq mk --dataset YOUR_PROJECT_ID:vancouver_crime_data
    ```

3.  **Upload the CSV to GCS:**
    ```bash
    gsutil cp crimedata_csv_AllNeighbourhoods_AllYears.csv gs://YOUR_BUCKET_NAME/
    ```

## How to Run the Pipeline

Execute the scripts in order to build each layer of the medallion architecture:

1.  **Load Bronze layer** (raw data):
    ```bash
    sh scripts/01_load_bronze.sh
    ```

2.  **Build Silver layer** (cleaned and transformed data):
    ```bash
    python scripts/02_build_silver.py
    ```

3.  **Build Gold layer** (analytics-ready data with geospatial features):
    ```bash
    bq query --use_legacy_sql=false < scripts/03_build_gold_geo.sql
    ```

## Data Dictionary (Gold Table)

| Column Name         | Data Type | Description                                                                                              |
| ------------------- | --------- | -------------------------------------------------------------------------------------------------------- |
| `crime_type`        | STRING    | The type of crime reported.                                                                              |
| `year`              | INTEGER   | The year of the incident.                                                                                |
| `month`             | INTEGER   | The month of the incident.                                                                               |
| `day`               | INTEGER   | The day of the incident.                                                                                 |
| `hour`              | INTEGER   | The hour of the incident.                                                                                |
| `minute`            | INTEGER   | The minute of the incident.                                                                              |
| `hundred_block`     | STRING    | The block where the incident occurred.                                                                   |
| `neighbourhood`     | STRING    | The neighbourhood where the incident occurred.                                                           |
| `utm_x`             | FLOAT     | The original X coordinate in UTM Zone 10.                                                                |
| `utm_y`             | FLOAT     | The original Y coordinate in UTM Zone 10.                                                                |
| `latitude`          | FLOAT     | The calculated latitude.                                                                                 |
| `longitude`         | FLOAT     | The calculated longitude.                                                                                |
| `incident_datetime` | DATETIME  | A timestamp constructed from the date and time columns.                                                  |
| `incident_date`     | DATE      | The date of the incident.                                                                                |
| `incident_month`    | DATE      | The first day of the month of the incident (useful for partitioning).                                    |
| `geo`               | GEOGRAPHY | A geography point created from the longitude and latitude, for use in geospatial queries.                |

## Next Steps & Potential Improvements

*   **Orchestration:** Implement an orchestrator like Cloud Composer (Airflow) or Cloud Workflows to manage the pipeline.
*   **Scalability:** Refactor the silver layer script to perform transformations in SQL within BigQuery to handle larger-than-memory datasets.
*   **Testing:** Add data quality tests to validate the pipeline's output.
*   **CI/CD:** Implement a CI/CD pipeline to automate testing and deployment.
*   **Analysis:** Add examples of analysis and visualization in the `notebook/main.ipynb` notebook.
