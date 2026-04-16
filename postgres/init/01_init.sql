CREATE SCHEMA IF NOT EXISTS analytics;

CREATE TABLE IF NOT EXISTS analytics.shipments (
    shipment_id      INTEGER PRIMARY KEY,
    order_id         VARCHAR(50) NOT NULL,
    carrier_code     VARCHAR(20) NOT NULL,
    origin_city      VARCHAR(100) NOT NULL,
    destination_city VARCHAR(100) NOT NULL,
    shipment_status  VARCHAR(30) NOT NULL,
    revenue_usd      NUMERIC(10,2) NOT NULL,
    event_ts         TIMESTAMP NOT NULL
);

INSERT INTO analytics.shipments (shipment_id, order_id, carrier_code, origin_city, destination_city, shipment_status, revenue_usd, event_ts)
VALUES
    (1001, 'ORD-1001', 'DHL',   'Chicago',      'Dallas',       'IN_TRANSIT',  425.50, '2026-04-01 08:00:00'),
    (1002, 'ORD-1002', 'FDX',   'Atlanta',      'Seattle',      'DELIVERED',   612.75, '2026-04-01 09:15:00'),
    (1003, 'ORD-1003', 'UPS',   'New York',     'Miami',        'DELAYED',     355.10, '2026-04-01 10:30:00'),
    (1004, 'ORD-1004', 'MAER',  'Los Angeles',  'Tokyo',        'IN_TRANSIT', 1825.00, '2026-04-01 11:45:00'),
    (1005, 'ORD-1005', 'CMA',   'Rotterdam',    'Singapore',    'BOOKED',     2210.40, '2026-04-01 12:00:00'),
    (1006, 'ORD-1006', 'FDX',   'Boston',       'Denver',       'DELIVERED',   287.99, '2026-04-01 13:20:00'),
    (1007, 'ORD-1007', 'UPS',   'Phoenix',      'San Diego',    'IN_TRANSIT',  199.49, '2026-04-01 14:35:00'),
    (1008, 'ORD-1008', 'DHL',   'Charlotte',    'Mexico City',  'CUSTOMS',     978.60, '2026-04-01 15:10:00')
ON CONFLICT (shipment_id) DO NOTHING;
