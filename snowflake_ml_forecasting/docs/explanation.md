# Snowflake ML Forecasting — Concept Explanation

A deep-dive into what each SQL file does, why it works, and what to watch out for.

---

## 📄 01_create_data.sql — The Dataset

### What it creates

Two tables in `RESTO_DB.PUBLIC`:

| Table | Rows | Purpose |
|---|---|---|
| `RESTAURANT_ORDERS` | 99 | Historical daily orders — training data |
| `RESTAURANT_FUTURE_FEATURES` | 15 | Future values of feature columns for inference |

### Why these 3 outlets?

The outlets are designed to represent distinct real-world traffic tiers:

| Outlet | Name | Type | Avg Daily Orders |
|---|---|---|---|
| A | The Spice Garden | City centre, high-traffic | ~270 weekday / ~345 weekend |
| B | Coastal Bites | Suburb, mid-traffic | ~157 weekday / ~220 weekend |
| C | Urban Grille | Airport kiosk, low-traffic | ~83 weekday / ~112 weekend |

### Patterns baked into the data

- **Weekend spike**: Saturdays and Sundays are 25–30% higher than weekdays across all outlets
- **Rain effect**: Days with `rainfall_mm > 3` show ~8–10% fewer orders (people stay home)
- **Promotions**: `weekend_special` and `happy_hour` add ~15% lift on top of the weekend baseline
- **New Year's Day**: Jan 1 is elevated across all outlets due to the `new_year` promo flag
- **Valentine's week** (Feb 3–4): Included in the future features table with a `valentines_week` promo — the model can use this to adjust its forecast upward

### Why `TIMESTAMP_NTZ`?

`TIMESTAMP_NTZ` (No Time Zone) is Snowflake's recommended type for ML forecasting inputs. It avoids ambiguity caused by daylight saving shifts when working with daily data.

---

## 📄 02_single_series.sql — Single Series Forecast

### What it does

Trains a model on **one outlet** (Outlet A) using just two columns: `order_date` and `orders`. Then calls `FORECAST()` to predict the next 7 days.

### The two-step pattern

```sql
-- Step 1: Train
CREATE SNOWFLAKE.ML.FORECAST model_name (
  INPUT_DATA        => TABLE(your_view),
  TIMESTAMP_COLNAME => 'date_column',
  TARGET_COLNAME    => 'numeric_column'
);

-- Step 2: Predict
CALL model_name!FORECAST(FORECASTING_PERIODS => 7);
```

### Output columns explained

| Column | Meaning |
|---|---|
| `SERIES` | Series identifier — NULL for single series |
| `TS` | The predicted timestamp |
| `FORECAST` | Point estimate — the model's best guess |
| `LOWER_BOUND` | Lower edge of the prediction interval |
| `UPPER_BOUND` | Upper edge of the prediction interval |

### Prediction interval

By default, bounds represent a **95% confidence interval** — the model believes the true value will fall between `LOWER_BOUND` and `UPPER_BOUND` 95% of the time. You can change this:

```sql
CALL model_name!FORECAST(
  FORECASTING_PERIODS => 7,
  CONFIG_OBJECT => {'prediction_interval': 0.8}  -- 80% interval
);
```

A narrower interval (e.g. 0.8) gives tighter bounds but is "wrong" more often. A wider interval (e.g. 0.99) is safer but less useful for planning.

---

## 📄 03_multi_series.sql — Multi-Series Forecast

### What it does

Trains a **single model** that handles all 3 outlets simultaneously, using `SERIES_COLNAME` to identify which rows belong to which series.

### Why multi-series?

In retail/restaurant analytics, you often have dozens or hundreds of locations. Training one model per outlet doesn't scale. The `SERIES_COLNAME` approach:
- Trains one model object that internally learns patterns per series
- Produces forecasts for all series in a single `CALL`
- Is significantly more operationally efficient than managing many individual models

### Forecasting one series efficiently

```sql
-- ❌ Slow — generates all series, then you filter
SELECT * FROM TABLE(MODEL_ALL_OUTLETS!FORECAST(FORECASTING_PERIODS => 7))
WHERE SERIES = 'B';

-- ✅ Fast — only generates the series you asked for
CALL MODEL_ALL_OUTLETS!FORECAST(
  SERIES_VALUE => TO_VARIANT('B'),
  FORECASTING_PERIODS => 7
);
```

### Combined series keys

If your series is identified by multiple columns (e.g. `store_id` + `item`), combine them into an ARRAY:

```sql
SELECT [store_id, item] AS store_item, date, sales FROM my_table;
-- Then use SERIES_COLNAME => 'store_item'
```

---

## 📄 04_features_forecast.sql — Exogenous Features

### What it does

Trains a model that incorporates **external signals** (temperature, rainfall, weekends, promotions) alongside the historical order counts. This typically improves forecast accuracy because the model can learn that rainy days → fewer orders, and promo days → more orders.

### How Snowflake detects features

Any column in your training view that is **not** the timestamp column and **not** the target column is automatically treated as a feature. No special declaration needed.

```sql
-- This view has 6 columns: order_date (timestamp), orders (target),
-- and 4 features auto-detected: temperature, rainfall_mm, is_weekend, promotion
CREATE VIEW v_outlet_a_features AS
  SELECT order_date, orders, temperature, rainfall_mm, is_weekend, promotion ...
```

### Why future values are required

Unlike the target (`orders`), the model cannot predict features for you — it has no way to know tomorrow's temperature or whether you're running a promotion. You must supply these yourself via a separate table or view.

```sql
-- At inference time, supply the future feature values
CALL model!FORECAST(
  INPUT_DATA        => TABLE(future_features_view),
  TIMESTAMP_COLNAME => 'order_date'
  -- Note: no FORECASTING_PERIODS — the timestamps come from the input view
);
```

### Feature types supported

| Type | Example | Notes |
|---|---|---|
| Numeric | `temperature`, `rainfall_mm` | Used directly |
| Boolean | `is_weekend` | Cast to numeric internally |
| Categorical (VARCHAR) | `promotion` | One-hot encoded automatically — NULL treated as its own category |

---

## 📄 05_save_results.sql — Persisting Forecasts

### What it does

Uses `CREATE TABLE AS SELECT` with the forecast method inside a `TABLE()` wrapper to save predictions into a permanent Snowflake table.

### The pattern

```sql
CREATE OR REPLACE TABLE RESTO_DB.PUBLIC.FORECAST_RESULTS AS
  SELECT * FROM TABLE(
    model_name!FORECAST(FORECASTING_PERIODS => 7)
  );
```

Note: When using `SELECT * FROM TABLE(...)`, omit the `CALL` keyword — it's only used for standalone procedure calls.

### Why save results?

- Connect to BI tools (Tableau, Looker, Snowsight) without re-running the model on every dashboard load
- Share forecasts with downstream teams via standard SQL access
- Track forecast history over time by adding a `generated_at TIMESTAMP` column

---

## 📄 06_evaluate_model.sql — Model Assessment

### SHOW_EVALUATION_METRICS()

Returns cross-validation accuracy scores. Snowflake internally trains sub-models on subsets of your data and compares predictions to held-out actuals.

Key metrics returned:

| Metric | What it means | Lower is better |
|---|---|---|
| `MAPE` | Mean Absolute Percentage Error — % off on average | ✅ |
| `SMAPE` | Symmetric MAPE — handles near-zero values better | ✅ |
| `MAE` | Mean Absolute Error — average absolute order count error | ✅ |
| `RMSE` | Root Mean Squared Error — penalises large errors more | ✅ |

### EXPLAIN_FEATURE_IMPORTANCE()

Shows which features the model leaned on most. A high `importance` score for `promotion` means promotions had a large effect on the forecast — useful for validating the model makes business sense.

### SHOW_TRAINING_LOGS()

Returns any warnings from training. Common things to look out for:
- Missing timestamp gaps (model will note these)
- Series with very few rows (model may warn about reliability)
- Columns dropped due to insufficient variance

### Skipping evaluation for speed

```sql
CONFIG_OBJECT => {'evaluate': false}
```

Useful for large multi-series datasets where cross-validation would significantly increase training time.

### Controlling cross-validation

```sql
CONFIG_OBJECT => {
  'n_splits': 2,    -- run 2 CV folds instead of 1
  'gap': 0,         -- no gap between train and test
  'test_size': 5    -- 5 rows per test fold
}
```

More splits give more reliable accuracy estimates but increase training time proportionally.

---

## 🧠 Key Concepts Summary

| Concept | What to remember |
|---|---|
| **Model object** | Created with `CREATE SNOWFLAKE.ML.FORECAST` — reusable, callable |
| **FORECASTING_PERIODS** | Number of future steps — interval inferred from training data |
| **SERIES_COLNAME** | Enables multi-series training in one model |
| **SERIES_VALUE** | Single-series inference — much faster than filtering all-series output |
| **Features** | Any non-timestamp, non-target column — auto-detected, no declaration needed |
| **Future features** | Must be supplied at inference time when the model was trained with features |
| **Prediction interval** | Default 95% — customise with `CONFIG_OBJECT => {'prediction_interval': 0.8}` |
| **evaluate: false** | Skips cross-validation — faster training, no accuracy metrics |
| **TABLE() wrapper** | Required when using forecast output in `SELECT` or `CREATE TABLE AS` |
