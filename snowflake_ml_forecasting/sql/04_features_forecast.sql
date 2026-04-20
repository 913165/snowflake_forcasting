-- ============================================================
--  STEP 4 — Feature-Based Forecast
--  Include temperature, rainfall, weekend flag & promotions
--  to improve forecast accuracy for Outlet A
-- ============================================================

USE DATABASE RESTO_DB;
USE SCHEMA PUBLIC;

-- ── Training view — includes all feature columns ─────────────
-- Any column beyond timestamp + target is auto-detected as a feature
CREATE OR REPLACE VIEW RESTO_DB.PUBLIC.V_OUTLET_A_FEATURES AS
  SELECT order_date, orders, temperature, rainfall_mm, is_weekend, promotion
  FROM RESTO_DB.PUBLIC.RESTAURANT_ORDERS
  WHERE outlet_id = 'A';

SELECT * FROM RESTO_DB.PUBLIC.V_OUTLET_A_FEATURES ORDER BY order_date;

-- ── Train model with features ────────────────────────────────
CREATE OR REPLACE SNOWFLAKE.ML.FORECAST MODEL_OUTLET_A_FEAT (
  INPUT_DATA        => TABLE(RESTO_DB.PUBLIC.V_OUTLET_A_FEATURES),
  TIMESTAMP_COLNAME => 'order_date',
  TARGET_COLNAME    => 'orders'
  -- temperature, rainfall_mm, is_weekend, promotion auto-used as features
);

-- ── Future feature values view (Feb 3–7, valentines_week promo) ─
CREATE OR REPLACE VIEW RESTO_DB.PUBLIC.V_OUTLET_A_FUTURE AS
  SELECT order_date, temperature, rainfall_mm, is_weekend, promotion
  FROM RESTO_DB.PUBLIC.RESTAURANT_FUTURE_FEATURES
  WHERE outlet_id = 'A';

SELECT * FROM RESTO_DB.PUBLIC.V_OUTLET_A_FUTURE;

-- ── Forecast using future feature values ─────────────────────
-- Timestamps come from the future view, not FORECASTING_PERIODS
CALL MODEL_OUTLET_A_FEAT!FORECAST(
  INPUT_DATA        => TABLE(RESTO_DB.PUBLIC.V_OUTLET_A_FUTURE),
  TIMESTAMP_COLNAME => 'order_date'
);
