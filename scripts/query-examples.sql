-- 1) Single-source query against PostgreSQL through Trino
SELECT shipment_id, order_id, carrier_code, shipment_status, revenue_usd
FROM postgresql.analytics.shipments
ORDER BY shipment_id;

-- 2) Single-source query against MySQL through Trino
SELECT carrier_code, carrier_name, region, sla_tier
FROM mysql.ops.carriers
ORDER BY carrier_code;

-- 3) Cross-source join through the federated layer
SELECT
    s.shipment_id,
    s.order_id,
    c.carrier_name,
    c.region,
    c.sla_tier,
    s.origin_city,
    s.destination_city,
    s.shipment_status,
    s.revenue_usd
FROM postgresql.analytics.shipments s
JOIN mysql.ops.carriers c
  ON s.carrier_code = c.carrier_code
ORDER BY s.shipment_id;

-- 4) Federated aggregate
SELECT
    c.region,
    c.sla_tier,
    COUNT(*) AS shipment_count,
    ROUND(SUM(s.revenue_usd), 2) AS total_revenue_usd,
    ROUND(AVG(s.revenue_usd), 2) AS avg_revenue_usd
FROM postgresql.analytics.shipments s
JOIN mysql.ops.carriers c
  ON s.carrier_code = c.carrier_code
GROUP BY 1, 2
ORDER BY total_revenue_usd DESC;
