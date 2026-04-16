# DataWave Industries SQL Federation Architecture Case

This repository contains a complete solution for the Staff Data Reliability Engineer technical case.

The submission includes:

- A local, runnable SQL federation platform built with Docker Compose.
- A Trino-based federation layer over PostgreSQL and MySQL.
- Seeded datasets that support single-source and cross-source SQL queries.
- A lightweight FastAPI query service with Swagger UI for demonstration.
- A production-grade Azure architecture proposal with security, reliability, and operational guidance.
- Architecture diagrams and example queries.

---

## 1. Solution Summary

### Local implementation

The local proof-of-concept uses the following components:

- **Trino** as the SQL federation engine
- **PostgreSQL** as the analytics system of record for shipment facts
- **MySQL** as the operational system of record for carrier reference data
- **FastAPI** as a simple API endpoint for query execution and demonstration
- **Docker Compose** to orchestrate the environment

This design keeps the local implementation reliable, understandable, and fast to validate while still demonstrating true federated query execution.

### Azure production target

The production recommendation uses:

- **AKS** for container orchestration
- **Azure Database for PostgreSQL Flexible Server**
- **Azure Database for MySQL Flexible Server**
- **ADLS Gen2** for object/lake storage
- **Application Gateway with WAF** for ingress
- **Azure Key Vault** and **Managed Identity** for secretless access patterns
- **Azure Monitor / Log Analytics / Application Insights / Managed Prometheus / Managed Grafana** for observability
- **Terraform** for infrastructure as code
- **GitHub Actions** for CI/CD

---

## 2. Repository Structure

```text
.
├── docker-compose.yml
├── .env.example
├── README.md
├── api/
│   ├── Dockerfile
│   ├── requirements.txt
│   └── app/main.py
├── trino/
│   └── etc/
│       ├── config.properties
│       ├── jvm.config
│       ├── node.properties
│       └── catalog/
│           ├── mysql.properties
│           └── postgresql.properties
├── postgres/
│   └── init/01_init.sql
├── mysql/
│   └── init/01_init.sql
├── scripts/
│   ├── query-examples.sql
│   └── validate.sh
├── docs/
│   ├── azure-architecture.md
│   ├── local-implementation.md
│   └── diagrams/
│       ├── local-architecture.mmd
│       ├── local-architecture.png
│       ├── azure-architecture.mmd
│       └── azure-architecture.png
└── infra/
    └── terraform/
        └── main.tf
```

---

## 3. Architecture Overview

### 3.1 Local Architecture

![Local architecture](docs/diagrams/local-architecture.png)

**Flow**

1. Seeded business data is loaded into PostgreSQL and MySQL.
2. Trino exposes both systems through independent catalogs.
3. Users can submit SQL through Trino directly or via the FastAPI service.
4. Queries can access one source or join across both sources from one SQL endpoint.

### 3.2 Azure Target Architecture

![Azure architecture](docs/diagrams/azure-architecture.png)

The cloud target extends the local pattern into a production-ready Azure deployment with private networking, HA, observability, DR posture, and CI/CD.

---

## 4. Local Working Implementation

### 4.1 Components implemented

Mandatory requirements covered:

- SQL federation engine: **Trino**
- Two connectors: **PostgreSQL** and **MySQL**
- UI or simple API endpoint: **FastAPI with Swagger UI**
- Containerized environment: **Docker Compose**

### 4.2 Data model

#### PostgreSQL catalog: `postgresql.analytics.shipments`

Shipment facts and financial metrics:

- shipment_id
- order_id
- carrier_code
- origin_city
- destination_city
- shipment_status
- revenue_usd
- event_ts

#### MySQL catalog: `mysql.ops.carriers`

Carrier operational reference data:

- carrier_code
- carrier_name
- region
- sla_tier
- support_email

This schema supports meaningful federation because the shipment facts live in PostgreSQL and the lookup dimensions live in MySQL.

### 4.3 Example federated capabilities

- Query a single backend system through Trino.
- Join data between PostgreSQL and MySQL through Trino.
- Run aggregations over the federated result set.

---

## 5. Setup Instructions

### 5.1 Prerequisites

Install the following locally:

- Docker Engine 24+
- Docker Compose v2+
- Optional: `curl` and `jq`

### 5.2 Clone and start

```bash
git clone <your-public-repo-url>
cd sql-federation-case-solution
cp .env.example .env
docker compose up -d --build
```

### 5.3 Validate services

Check running services:

```bash
docker compose ps
```

Expected services:

- postgres
- mysql
- trino
- api

View logs:

```bash
docker compose logs -f trino api
```

API health:

```bash
curl http://localhost:8000/health
```

FastAPI Swagger UI:

- `http://localhost:8000/docs`

Trino UI:

- `http://localhost:8080/ui/`

---

## 6. Usage Guide

### 6.1 Run sample queries via API

```bash
curl -X POST http://localhost:8000/query       -H 'Content-Type: application/json'       -d '{
        "sql": "SELECT * FROM postgresql.analytics.shipments ORDER BY shipment_id LIMIT 5"
      }'
```

### 6.2 Example single-source query

```sql
SELECT shipment_id, order_id, carrier_code, shipment_status, revenue_usd
FROM postgresql.analytics.shipments
ORDER BY shipment_id;
```

### 6.3 Example cross-source join

```sql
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
```

### 6.4 Example aggregation on federated data

```sql
SELECT
    c.region,
    c.sla_tier,
    COUNT(*) AS shipment_count,
    ROUND(SUM(s.revenue_usd), 2) AS total_revenue_usd
FROM postgresql.analytics.shipments s
JOIN mysql.ops.carriers c
  ON s.carrier_code = c.carrier_code
GROUP BY 1, 2
ORDER BY total_revenue_usd DESC;
```

### 6.5 Validate quickly with included script

```bash
chmod +x scripts/validate.sh
./scripts/validate.sh
```

---

## 7. How to Add New Connectors

Trino uses catalog property files to define connectors.

To add a new connector:

1. Add a new file under `trino/etc/catalog/`, for example `sqlserver.properties`.
2. Set the connector type and connection properties.
3. Restart Trino.

Example pattern:

```properties
connector.name=sqlserver
connection-url=jdbc:sqlserver://sqlserver:1433;databaseName=warehouse
connection-user=warehouse_user
connection-password=${ENV:SQLSERVER_PASSWORD}
```

---

## 8. Reliability Notes for the Local PoC

This local environment intentionally stays lightweight, but still applies good reliability patterns:

- Persistent named volumes for both databases
- Seed data loaded at initialization for deterministic validation
- Service dependency ordering in Compose
- API service isolated from backend databases through the Trino abstraction layer
- Query endpoint with clear health check behavior

For production, the Azure architecture adds HA, autoscaling, WAF, private endpoints, backups, zone redundancy, observability, and controlled deployment workflows.

---

## 9. Azure Production Architecture Proposal

The detailed proposal is documented here:

- [Azure architecture design](docs/azure-architecture.md)

Highlights:

- AKS hosts the Trino coordinator, workers, and query API.
- Managed databases reduce operational burden.
- Private Endpoints keep data plane traffic off the public internet.
- Key Vault and Managed Identity eliminate hardcoded credentials.
- Azure Monitor, Log Analytics, Application Insights, Managed Prometheus, and Managed Grafana deliver full-stack observability.
- Environment separation and Terraform support repeatable delivery.

---

## 10. Operational Ownership Model

Recommended ownership split:

- **Platform team**: AKS, networking, ingress, observability baseline, Key Vault, policy, IaC
- **Data platform team**: Trino configuration, connector lifecycle, query tuning, metadata governance
- **Application team**: API, dashboards, data product usage, contract testing
- **Security team**: RBAC, private access validation, vulnerability management, logging policy

---

## 11. Trade-offs

### Why Trino

- Strong federation model
- Mature connector ecosystem
- Clean separation between compute and sources
- Good fit for cross-domain SQL without copying all data first

### Why AKS instead of Container Apps

- Better control for worker sizing, node pools, scheduling, scaling, security boundaries, and future platform growth
- Stronger fit for a state-light but performance-sensitive distributed query engine

### Why managed databases

- Reduced patching and backup burden
- Built-in HA and operational controls
- Better alignment with reliability engineering goals

---

## 12. Optional Enhancements

These are recommended next steps beyond the mandatory baseline:

- Add OpenID Connect using Microsoft Entra ID or Keycloak
- Add object storage federation using ADLS Gen2 / Iceberg / Hive Metastore
- Add dbt or query validation tests
- Add workload isolation with separate Trino worker pools
- Add cost-based query governance and resource groups
- Add canary releases and progressive delivery in AKS

---

## 13. Troubleshooting

### Trino cannot reach PostgreSQL or MySQL

- Verify both databases are healthy with `docker compose ps`
- Check connector property files under `trino/etc/catalog/`
- Review Trino logs with `docker compose logs trino`

### API returns query errors

- Confirm Trino is reachable at `http://localhost:8080/v1/info`
- Ensure SQL uses fully qualified catalog.schema.table names

### MySQL initialization errors

- Delete local volumes and recreate the stack if the schema was changed after first boot:

```bash
docker compose down -v
docker compose up -d --build
```

---

## 14. Submission Checklist

- [x] Docker Compose environment
- [x] Federation engine
- [x] Two source connectors
- [x] Simple API endpoint
- [x] Example SQL queries
- [x] Architecture documentation
- [x] Azure target design
- [x] Architecture diagrams
- [x] IaC direction included

---

## 15. Notes for Reviewers

This implementation prioritizes clarity, correctness, and operational realism.

The local environment proves the federation pattern end to end with a minimal but representative topology. The Azure proposal then elevates that pattern into a production-ready architecture with clear decisions around availability, security, observability, and controlled delivery.
