# Local Implementation Design Notes

## Objective

Build a compact, working SQL federation environment that demonstrates:

- one SQL endpoint
- multiple backend systems
- cross-source joins
- clear setup and operational validation

## Design decisions

### Trino as the federation layer

Trino is used because it is purpose-built for distributed and federated SQL workloads. It allows the solution to expose multiple backends through one query engine without building a custom translation layer.

### PostgreSQL and MySQL as source systems

The assignment required at least two data sources. PostgreSQL and MySQL were chosen because:

- they are common enterprise systems
- they are easy to bootstrap locally
- they make the federation pattern easy to demonstrate

### FastAPI as the demonstration interface

The technical case requires a UI or API endpoint. FastAPI satisfies this cleanly:

- `/health` proves service reachability
- `/query` executes SQL through Trino
- `/docs` provides interactive Swagger UI without additional frontend work

## Validation plan

- start the stack with Docker Compose
- confirm all services are healthy
- query PostgreSQL through Trino
- query MySQL through Trino
- perform a cross-source join

## Why not overbuild the local stack

The local proof-of-concept deliberately avoids unnecessary complexity such as a full metastore-backed object lake because the core requirement is to prove SQL federation reliably. The Azure architecture proposal documents how to expand this pattern for lakehouse and future-source growth.
