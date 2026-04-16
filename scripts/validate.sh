#!/usr/bin/env bash
set -euo pipefail

API_URL="${API_URL:-http://localhost:8000}"

echo "[1/3] Checking API health..."
curl -fsS "$API_URL/health" >/dev/null
echo "API is healthy."

echo "[2/3] Running single-source query..."
curl -fsS -X POST "$API_URL/query"       -H 'Content-Type: application/json'       -d '{"sql":"SELECT COUNT(*) AS shipment_count FROM postgresql.analytics.shipments"}'
echo

echo "[3/3] Running cross-source query..."
curl -fsS -X POST "$API_URL/query"       -H 'Content-Type: application/json'       -d '{"sql":"SELECT c.region, COUNT(*) AS shipment_count FROM postgresql.analytics.shipments s JOIN mysql.ops.carriers c ON s.carrier_code = c.carrier_code GROUP BY 1 ORDER BY 2 DESC"}'
echo

echo "Validation complete."
