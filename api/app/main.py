from __future__ import annotations

import os
import time
from typing import Any

import requests
from fastapi import FastAPI, HTTPException
from pydantic import BaseModel, Field

TRINO_URL = os.getenv("TRINO_URL", "http://trino:8080")
TRINO_USER = os.getenv("TRINO_USER", "api_user")
REQUEST_TIMEOUT = float(os.getenv("REQUEST_TIMEOUT", "30"))

app = FastAPI(
    title="DataWave SQL Federation Demo API",
    version="1.0.0",
    description="Simple API wrapper around Trino for the technical case exercise.",
)


class QueryRequest(BaseModel):
    sql: str = Field(..., min_length=1, description="SQL statement to execute against Trino")


class QueryResponse(BaseModel):
    query_id: str | None
    columns: list[str]
    rows: list[dict[str, Any]]
    row_count: int
    stats: dict[str, Any] | None = None


def _headers() -> dict[str, str]:
    return {
        "X-Trino-User": TRINO_USER,
        "X-Trino-Source": "fastapi-demo",
    }


def _execute_trino_query(sql: str) -> dict[str, Any]:
    response = requests.post(
        f"{TRINO_URL}/v1/statement",
        data=sql.encode("utf-8"),
        headers=_headers(),
        timeout=REQUEST_TIMEOUT,
    )
    response.raise_for_status()
    payload = response.json()

    all_rows: list[list[Any]] = []
    columns_meta = payload.get("columns")
    query_id = payload.get("id")

    if payload.get("data"):
        all_rows.extend(payload["data"])

    next_uri = payload.get("nextUri")
    terminal_payload = payload

    while next_uri:
        poll = requests.get(next_uri, headers=_headers(), timeout=REQUEST_TIMEOUT)
        poll.raise_for_status()
        terminal_payload = poll.json()
        if terminal_payload.get("columns") and not columns_meta:
            columns_meta = terminal_payload.get("columns")
        if terminal_payload.get("data"):
            all_rows.extend(terminal_payload["data"])
        next_uri = terminal_payload.get("nextUri")
        time.sleep(0.05)

    if terminal_payload.get("error"):
        error = terminal_payload["error"]
        raise HTTPException(
            status_code=400,
            detail={
                "message": error.get("message", "Query failed"),
                "errorName": error.get("errorName"),
                "errorType": error.get("errorType"),
            },
        )

    columns = [c["name"] for c in (columns_meta or [])]
    rows = [dict(zip(columns, row)) for row in all_rows] if columns else []

    return {
        "query_id": query_id,
        "columns": columns,
        "rows": rows,
        "row_count": len(rows),
        "stats": terminal_payload.get("stats"),
    }


@app.get("/health")
def health() -> dict[str, Any]:
    try:
        response = requests.get(f"{TRINO_URL}/v1/info", timeout=5)
        response.raise_for_status()
        return {"status": "ok", "trino": response.json()}
    except Exception as exc:  # pragma: no cover
        raise HTTPException(status_code=503, detail=f"Trino unavailable: {exc}")


@app.get("/sample-queries")
def sample_queries() -> dict[str, list[str]]:
    return {
        "queries": [
            "SELECT * FROM postgresql.analytics.shipments ORDER BY shipment_id LIMIT 5",
            "SELECT * FROM mysql.ops.carriers ORDER BY carrier_code",
            "SELECT s.shipment_id, s.order_id, c.carrier_name, c.region, c.sla_tier, s.revenue_usd FROM postgresql.analytics.shipments s JOIN mysql.ops.carriers c ON s.carrier_code = c.carrier_code ORDER BY s.shipment_id",
        ]
    }


@app.post("/query", response_model=QueryResponse)
def query(request: QueryRequest) -> QueryResponse:
    try:
        result = _execute_trino_query(request.sql)
        return QueryResponse(**result)
    except HTTPException:
        raise
    except requests.HTTPError as exc:
        message = exc.response.text if exc.response is not None else str(exc)
        raise HTTPException(status_code=502, detail=message)
    except Exception as exc:  # pragma: no cover
        raise HTTPException(status_code=500, detail=str(exc))
