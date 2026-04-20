-- ============================================================
--  STEP 3 — Multi-Series Forecast
--  Train one model to forecast ALL 3 outlets simultaneously
-- ============================================================

USE DATABASE RESTO_DB;
USE SCHEMA PUBLIC;

-- ── Create a view with all outlets ───────────────────────────
CREATE OR REPLACE VIEW RESTO_DB.PUBLIC.V_ALL_OUTLETS AS
  SELECT outlet_id, order_date, orders
  FROM RESTO_DB.PUBLIC.RESTAURANT_ORDERS;

SELECT * FROM RESTO_DB.PUBLIC.V_ALL_OUTLETS ORDER BY outlet_id, order_date;

-- ── Train one model across all series ───────────────────────
-- SERIES_COLNAME tells Snowflake which column identifies each series
CREATE OR REPLACE SNOWFLAKE.ML.FORECAST MODEL_ALL_OUTLETS (
  INPUT_DATA        => TABLE(RESTO_DB.PUBLIC.V_ALL_OUTLETS),
  SERIES_COLNAME    => 'outlet_id',
  TIMESTAMP_COLNAME => 'order_date',
  TARGET_COLNAME    => 'orders'
);

-- ── Forecast all 3 outlets — next 7 days ─────────────────────
CALL MODEL_ALL_OUTLETS!FORECAST(FORECASTING_PERIODS => 7);

-- ── Forecast only Coastal Bites (Outlet B) ───────────────────
-- More efficient than filtering all-series output
CALL MODEL_ALL_OUTLETS!FORECAST(
  SERIES_VALUE        => TO_VARIANT('B'),
  FORECASTING_PERIODS => 7
);

-- ── Forecast only Urban Grille (Outlet C) ────────────────────
CALL MODEL_ALL_OUTLETS!FORECAST(
  SERIES_VALUE        => TO_VARIANT('C'),
  FORECASTING_PERIODS => 7
);
