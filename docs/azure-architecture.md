# Azure Production Architecture Proposal

## 1. Executive Summary

The recommended production architecture runs the SQL federation platform on Azure Kubernetes Service (AKS) with private connectivity to managed relational databases and object storage. The design favors reliability, private networking, operational simplicity, and future extensibility.

The platform is split into the following layers:

- Ingress and edge security
- Federation compute plane
- Managed data services
- Identity and secrets
- Observability and SRE tooling
- CI/CD and infrastructure as code

## 2. Core Azure Services Selection

### Compute and orchestration

**Primary recommendation: AKS**

Use AKS for Trino coordinator, Trino workers, and the query API.

Why:

- best fit for a distributed compute layer
- supports node pools for workload isolation
- supports autoscaling and rolling upgrades
- supports advanced networking and private ingress patterns

**Alternatives considered**

- Azure Container Apps: simpler operations but less control for worker-class tuning and cluster topology
- Azure Container Instances: acceptable for isolated components, not ideal for a production federation plane
- VMs: highest operational burden and weakest fit for cloud-native lifecycle controls

### Storage

- **ADLS Gen2** for object/lake storage and future Iceberg or Hive-backed datasets
- **Azure Container Registry (ACR)** for container images

### Databases

- **Azure Database for PostgreSQL Flexible Server** for shipment facts or analytical relational domains
- **Azure Database for MySQL Flexible Server** for operational or reference domains

### Networking

- Hub-and-spoke VNet model
- Dedicated subnets for AKS system nodes, AKS user nodes, ingress, and private endpoints
- **Application Gateway with WAF** for north-south ingress
- **Private Endpoints** for PostgreSQL, MySQL, Storage, Key Vault, and ACR where applicable
- NSGs and UDRs as needed for traffic policy
- Optional Azure Firewall in the hub for egress governance

### Secrets and configuration

- **Azure Key Vault** for secrets, certificates, and encryption material
- **Managed Identity / Workload Identity** for pod-to-service authentication
- **Azure App Configuration** for non-secret runtime configuration if configuration grows beyond environment variables and Helm values

### Monitoring and observability

- **Azure Monitor** for the unified monitoring backbone
- **Log Analytics** for centralized logs and queryable operational data
- **Application Insights** for API telemetry and traces
- **Azure Monitor managed service for Prometheus** for AKS and app metrics
- **Azure Managed Grafana** for dashboards and operational visualization

### CI/CD and IaC

- **Terraform** for repeatable infrastructure provisioning
- **GitHub Actions** for build, test, scan, deploy, and promotion workflows
- Optional Azure DevOps if organizational standards require it

## 3. Target Deployment Topology

### AKS layout

Recommended node pools:

- **system pool**: critical platform pods only
- **trino-coordinator pool**: small, stable, isolated from bursty workers
- **trino-worker pool**: autoscaled worker nodes for federation workloads
- **tools pool**: optional pool for supporting services or jobs

### Workloads in AKS

- Trino coordinator deployment
- Trino worker deployment or StatefulSet depending on tuning preference
- Query API deployment
- Ingress controller if not using AGIC pattern directly
- Optional metrics exporters and sidecars

### Data plane

- PostgreSQL Flexible Server via private endpoint
- MySQL Flexible Server via private endpoint
- ADLS Gen2 via private endpoint

## 4. Reliability and Operational Design

### High availability

- Use multi-zone AKS where region support exists
- Spread system and worker node pools across availability zones
- Run multiple Trino workers and at least two API replicas
- Use zone-redundant HA for PostgreSQL and MySQL where required by workload criticality

### Scaling strategy

- Cluster autoscaler for AKS worker pools
- HPA for API pods
- Trino worker scale based on concurrency, memory pressure, and queue time
- Right-size coordinator separately from workers

### Failure isolation

- Separate coordinator from workers using taints/tolerations or dedicated pools
- Use namespaces and resource quotas
- Prevent noisy-neighbor effects with requests/limits and pod disruption budgets

### Backup and recovery

- Use native managed backups for PostgreSQL and MySQL
- Enable geo-redundant backup where business requirements justify regional recovery
- Store configuration and IaC in Git
- Version container images in ACR
- Export critical dashboards and alert rules as code where possible

### Disaster recovery

- Warm-standby or pilot-light recovery pattern in paired Azure region
- Restore databases from geo-redundant backups
- Recreate AKS and application stack from Terraform and GitOps pipeline
- Replicate ACR images or rebuild from source in secondary region

### Upgrade and rollback strategy

- Blue/green or canary deployment for API changes
- Rolling node pool upgrade for AKS
- Trino version upgrades first in dev, then test, then prod with connector compatibility checks
- Roll back by image tag and Helm release version if regression is detected

### Capacity management

Track:

- queued queries
- worker CPU and memory pressure
- JVM heap usage
- backend database concurrency
- API latency and error rate
- cost by environment and workload class

## 5. Security Design

### Identity and access management

- Microsoft Entra ID for user authentication
- Kubernetes RBAC for cluster access
- Workload Identity / Managed Identity for application-to-Azure authentication
- Least-privilege RBAC on databases, storage, ACR, and Key Vault

### Authentication and authorization

- User authentication through Entra ID at the API and optionally Trino UI layer
- Service authentication through Managed Identity or Workload Identity
- Distinct service principals or identities per environment

### Secret management

- Store database secrets, certificates, and signing material in Key Vault
- Prefer secretless access where supported
- Mount or inject secrets at runtime only when unavoidable

### Network isolation

- Private cluster or private API endpoint for AKS where possible
- Application Gateway/WAF as the only public entry point if public exposure is required
- Private Endpoints for all managed data services
- Deny public network access on databases and storage unless explicitly needed

### Encryption

- TLS in transit for ingress and service connections
- Encryption at rest on all Azure managed services
- Customer-managed keys can be added if compliance requires them

## 6. Data Platform Design

The SQL federation layer connects to:

- Azure-hosted PostgreSQL domains
- Azure-hosted MySQL domains
- ADLS Gen2 for lake or external-table workloads
- Future data sources such as Azure SQL, Cosmos DB analytical surfaces, Event Hubs landing zones, or external SaaS systems through additional connectors

### Metadata and catalog services

Recommended expansion path:

- Start with direct relational connectors for fastest delivery
- Add Iceberg/Hive-compatible catalog for object storage governance as the platform matures
- Consider Microsoft Purview for data catalog and governance overlay if enterprise metadata requirements increase

## 7. Deployment Model

### Environment strategy

Use at minimum:

- dev
- test
- prod

Prefer separate subscriptions or at least separate resource groups and isolated data services per environment.

### IaC approach

Terraform modules should be separated by concern:

- networking
- AKS
- databases
- observability
- security
- DNS and ingress

### Release process

1. pull request validation
2. unit and lint checks
3. container build
4. vulnerability scan
5. deploy to dev
6. integration and smoke tests
7. manual approval to higher environments
8. progressive rollout to prod

### Operational ownership model

- Platform engineering owns AKS, ingress, observability baseline, Terraform, and policy
- Data platform owns Trino, connectors, query governance, and metadata strategy
- SRE owns reliability targets, alerting, runbooks, and incident response patterns

## 8. SLO-Oriented Recommendations

Example early SLOs:

- API availability: 99.9%
- Trino query service availability: 99.9%
- P95 API query submission latency: under 1 second for request acceptance
- P95 standard federated query completion: workload-specific target agreed by product and data stakeholders

Supporting SLIs:

- request success rate
- query queue time
- query failure rate
- worker restart rate
- database connection saturation

## 9. Cost and Complexity Trade-offs

### Lower-cost option

- smaller AKS cluster
- no secondary region until adoption grows
- single worker pool
- native Azure dashboards before broader observability expansion

### Higher-resilience option

- zone-spread node pools
- geo-redundant database backup
- regional DR posture
- dedicated observability workspace
- stricter private-only access model

## 10. Future Improvements

- Entra ID SSO for API and Trino UI
- Iceberg catalogs on ADLS Gen2
- query admission control and resource groups
- lineage and governance integration with Purview
- chargeback/showback by team or workload
- synthetic availability tests and chaos drills
