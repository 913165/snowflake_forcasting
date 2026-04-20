-- ============================================================
--  STEP 2 — Single Series Forecast
--  Forecast daily orders for Outlet A (The Spice Garden) only
-- ============================================================

USE DATABASE RESTO_DB;
USE SCHEMA PUBLIC;

-- ── Create a view for Outlet A ───────────────────────────────
CREATE OR REPLACE VIEW RESTO_DB.PUBLIC.V_OUTLET_A AS
  SELECT order_date, orders
  FROM RESTO_DB.PUBLIC.RESTAURANT_ORDERS
  WHERE outlet_id = 'A';

SELECT * FROM RESTO_DB.PUBLIC.V_OUTLET_A ORDER BY order_date;

-- ── Train the model ──────────────────────────────────────────
CREATE OR REPLACE SNOWFLAKE.ML.FORECAST MODEL_OUTLET_A (
  INPUT_DATA        => TABLE(RESTO_DB.PUBLIC.V_OUTLET_A),
  TIMESTAMP_COLNAME => 'order_date',
  TARGET_COLNAME    => 'orders'
);

-- ── Forecast next 7 days ─────────────────────────────────────
-- Output: SERIES | TS | FORECAST | LOWER_BOUND | UPPER_BOUND
CALL MODEL_OUTLET_A!FORECAST(FORECASTING_PERIODS => 7);

-- ── Forecast with custom 80% prediction interval ─────────────
CALL MODEL_OUTLET_A!FORECAST(
  FORECASTING_PERIODS => 7,
  CONFIG_OBJECT => {'prediction_interval': 0.8}
);
