-- ============================================================
--  STEP 5 — Save Forecast Results to a Table
--  Persist predictions for downstream reporting or dashboards
-- ============================================================

USE DATABASE RESTO_DB;
USE SCHEMA PUBLIC;

-- ── Save multi-series forecast to a table ────────────────────
CREATE OR REPLACE TABLE RESTO_DB.PUBLIC.FORECAST_RESULTS AS
  SELECT * FROM TABLE(
    MODEL_ALL_OUTLETS!FORECAST(FORECASTING_PERIODS => 7)
  );

-- ── Preview results ──────────────────────────────────────────
SELECT
  SERIES      AS outlet_id,
  TS          AS forecast_date,
  ROUND(FORECAST, 0)     AS predicted_orders,
  ROUND(LOWER_BOUND, 0)  AS lower_bound,
  ROUND(UPPER_BOUND, 0)  AS upper_bound
FROM RESTO_DB.PUBLIC.FORECAST_RESULTS
ORDER BY outlet_id, forecast_date;

-- ── Save feature-based forecast for Outlet A separately ──────
CREATE OR REPLACE TABLE RESTO_DB.PUBLIC.FORECAST_RESULTS_FEAT AS
  SELECT * FROM TABLE(
    MODEL_OUTLET_A_FEAT!FORECAST(
      INPUT_DATA        => TABLE(RESTO_DB.PUBLIC.V_OUTLET_A_FUTURE),
      TIMESTAMP_COLNAME => 'order_date'
    )
  );

SELECT
  TS                     AS forecast_date,
  ROUND(FORECAST, 0)     AS predicted_orders,
  ROUND(LOWER_BOUND, 0)  AS lower_bound,
  ROUND(UPPER_BOUND, 0)  AS upper_bound
FROM RESTO_DB.PUBLIC.FORECAST_RESULTS_FEAT
ORDER BY forecast_date;
