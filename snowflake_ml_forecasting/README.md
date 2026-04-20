# ❄️ Snowflake ML Forecasting — Restaurant Demo

A complete, self-contained demo of **Snowflake ML Time-Series Forecasting** using a realistic restaurant dataset — 3 outlets, 99 rows of daily orders, weather & promotion features.

> 📊 Open `docs/slides.html` in any browser for a visual walkthrough. Navigate with ← → arrow keys.

---

## 📁 Folder Structure

```
snowflake_ml_forecasting/
│
├── README.md                          ← Setup steps (you are here)
│
├── sql/
│   ├── 01_create_data.sql             ← Create RESTO_DB + load 99 rows
│   ├── 02_single_series.sql           ← Forecast one outlet (Outlet A)
│   ├── 03_multi_series.sql            ← Forecast all 3 outlets at once
│   ├── 04_features_forecast.sql       ← Forecast with weather & promo features
│   ├── 05_save_results.sql            ← Save forecast output to a table
│   └── 06_evaluate_model.sql          ← Metrics, feature importance, logs
│
└── docs/
    ├── explanation.md                 ← Deep-dive concept explainer
    └── slides.html                    ← Visual slide deck (open in browser)
```

---

## ⚡ Quickstart — Run Files in Order

### Prerequisites
- A Snowflake account (free trial works)
- A virtual warehouse (XS is sufficient for this demo)
- `SYSADMIN` role or `CREATE DATABASE` privilege

---

### Step 1 — Set your warehouse context
Before running any SQL, select your warehouse in the Snowsight UI or run:
```sql
USE WAREHOUSE your_warehouse_name;
```

---

### Step 2 — Create database & load data
**Run:** `sql/01_create_data.sql`

- Creates `RESTO_DB` database with `PUBLIC` schema
- Creates `RESTO_DB.PUBLIC.RESTAURANT_ORDERS` — 99 rows across 3 outlets
- Creates `RESTO_DB.PUBLIC.RESTAURANT_FUTURE_FEATURES` — 15 rows of future feature values
- Verify with: `SELECT outlet_id, COUNT(*) FROM RESTO_DB.PUBLIC.RESTAURANT_ORDERS GROUP BY outlet_id;`

---

### Step 3 — Single series forecast
**Run:** `sql/02_single_series.sql`

- Creates a view for Outlet A (The Spice Garden)
- Trains `MODEL_OUTLET_A` on order history
- Forecasts the next **7 days**
- Demonstrates customising the prediction interval to 80%

---

### Step 4 — Multi-series forecast
**Run:** `sql/03_multi_series.sql`

- Creates a view with all 3 outlets
- Trains `MODEL_ALL_OUTLETS` using `SERIES_COLNAME => 'outlet_id'`
- Forecasts all outlets at once
- Shows how to forecast a single outlet efficiently using `SERIES_VALUE`

---

### Step 5 — Feature-based forecast
**Run:** `sql/04_features_forecast.sql`

- Trains `MODEL_OUTLET_A_FEAT` with exogenous features: `temperature`, `rainfall_mm`, `is_weekend`, `promotion`
- Extra columns are auto-detected as features — no special config needed
- Forecasts Feb 3–7 using future weather + Valentine's week promo

---

### Step 6 — Save results
**Run:** `sql/05_save_results.sql`

- Saves multi-series forecast to `RESTO_DB.PUBLIC.FORECAST_RESULTS`
- Saves feature-based forecast to `RESTO_DB.PUBLIC.FORECAST_RESULTS_FEAT`
- Ready for BI tools, Snowsight dashboards, or downstream SQL

---

### Step 7 — Evaluate & explain
**Run:** `sql/06_evaluate_model.sql`

| Method | What it returns |
|---|---|
| `SHOW_EVALUATION_METRICS()` | MAPE, SMAPE, MAE, RMSE from cross-validation |
| `EXPLAIN_FEATURE_IMPORTANCE()` | Which features influenced the forecast most |
| `SHOW_TRAINING_LOGS()` | Warnings and errors from the training run |

---

## 🗂 Dataset Overview

| Column | Type | Description |
|---|---|---|
| `outlet_id` | VARCHAR | A, B, or C |
| `outlet_name` | VARCHAR | The Spice Garden / Coastal Bites / Urban Grille |
| `order_date` | TIMESTAMP_NTZ | Daily — Jan 1 to Feb 2, 2024 |
| `orders` | FLOAT | Target — number of orders that day |
| `temperature` | NUMBER | Temperature in °C |
| `rainfall_mm` | FLOAT | Rainfall in mm |
| `is_weekend` | BOOLEAN | TRUE for Saturday / Sunday |
| `promotion` | VARCHAR | Promo name or NULL |

### Outlet Profiles

| ID | Name | Location | Weekday Avg | Weekend Avg |
|---|---|---|---|---|
| A | The Spice Garden | City centre | ~265 orders | ~345 orders |
| B | Coastal Bites | Suburb | ~155 orders | ~220 orders |
| C | Urban Grille | Airport kiosk | ~83 orders | ~112 orders |

### Data Patterns
- **Weekends** → ~25–30% order spike
- **Rain (>3mm)** → ~8–10% order drop
- **Promotions** → ~15% lift (`new_year`, `weekend_special`, `happy_hour`, `valentines_week`)

---

## 🔗 References

- [Snowflake ML Forecasting Docs](https://docs.snowflake.com/en/user-guide/ml-functions/forecasting)
- [FORECAST SQL Reference](https://docs.snowflake.com/en/sql-reference/classes/forecast)
- [SHOW_EVALUATION_METRICS](https://docs.snowflake.com/en/sql-reference/classes/forecast/methods/show_evaluation_metrics)
- [EXPLAIN_FEATURE_IMPORTANCE](https://docs.snowflake.com/en/sql-reference/classes/forecast/methods/explain_feature_importance)
- [Dealing with real-world time-series data](https://docs.snowflake.com/en/user-guide/ml-functions/preprocessing)
