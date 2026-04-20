-- ============================================================
--  STEP 6 — Evaluate, Explain & Debug Your Models
-- ============================================================

USE DATABASE RESTO_DB;
USE SCHEMA PUBLIC;

-- ── A. Evaluation Metrics ────────────────────────────────────
-- Uses cross-validation on held-out slices of training data
-- Returns: MAPE, SMAPE, MAE, RMSE per series
CALL MODEL_OUTLET_A_FEAT!SHOW_EVALUATION_METRICS();

-- ── B. Feature Importance ────────────────────────────────────
-- Shows relative contribution of each feature column
-- Higher score = stronger influence on the forecast
CALL MODEL_OUTLET_A_FEAT!EXPLAIN_FEATURE_IMPORTANCE();

-- ── C. Training Logs ─────────────────────────────────────────
-- Returns any warnings or errors from the training run
-- Useful when a series fails or produces unexpected results
CALL MODEL_OUTLET_A_FEAT!SHOW_TRAINING_LOGS();

-- ── D. Train WITHOUT evaluation (faster for large datasets) ──
-- Set evaluate => FALSE to skip cross-validation
CREATE OR REPLACE SNOWFLAKE.ML.FORECAST MODEL_OUTLET_A_FAST (
  INPUT_DATA        => TABLE(RESTO_DB.PUBLIC.V_OUTLET_A),
  TIMESTAMP_COLNAME => 'order_date',
  TARGET_COLNAME    => 'orders',
  CONFIG_OBJECT     => {'evaluate': false}
);

CALL MODEL_OUTLET_A_FAST!FORECAST(FORECASTING_PERIODS => 7);

-- ── E. Control cross-validation splits ───────────────────────
-- n_splits: number of CV splits (default 1)
-- gap: rows between train end and test start
-- test_size: rows per test fold
CREATE OR REPLACE SNOWFLAKE.ML.FORECAST MODEL_OUTLET_A_CV (
  INPUT_DATA        => TABLE(RESTO_DB.PUBLIC.V_OUTLET_A),
  TIMESTAMP_COLNAME => 'order_date',
  TARGET_COLNAME    => 'orders',
  CONFIG_OBJECT     => {
    'evaluate': true,
    'n_splits': 2,
    'gap': 0,
    'test_size': 5
  }
);

CALL MODEL_OUTLET_A_CV!SHOW_EVALUATION_METRICS();
