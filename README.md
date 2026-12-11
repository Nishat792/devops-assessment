# DevOps Engineer Assessment

A Python FastAPI application packaged with Docker and monitored using Prometheus, Grafana, Loki, Grafana Alloy, Node Exporter, and cAdvisor.

## 1. Project Overview

This project demonstrates:
- FastAPI web service with health and metrics endpoints.
- Structured JSON application logging.
- Unit testing and Python linting.
- Multi-stage Docker image with a non-root application user.
- Docker Compose deployment.
- GitHub Actions CI pipeline.
- Host, container, application metrics and centralized logs.
- Bash system health monitoring script.

## 2. Architecture

```mermaid
flowchart TD
    U[User] --> API[FastAPI Application]
    API --> H[/health]
    API --> M[/metrics]
    M --> P[Prometheus]
    NE[Node Exporter] --> P
    CA[cAdvisor] --> P
    P --> G[Grafana]
    API --> A[Grafana Alloy]
    A --> L[Loki]
    L --> G
```

## 3. Project Structure

```text
devops-assessment/
├── app/
│   └── main.py
├── tests/
│   └── test_main.py
├── scripts/
│   └── system_health.sh
├── monitoring/
│   ├── alloy/
│   ├── grafana/
│   ├── loki/
│   └── prometheus/
├── .github/workflows/
│   └── ci-cd.yml
├── Dockerfile
├── docker-compose.yml
├── requirements.txt
└── README.md
```

## 4. Prerequisites

- Ubuntu Linux or another Linux environment
- Python 3.12+
- Docker Engine
- Docker Compose plugin
- Git
- Internet access to download container images

## 5. Run the Application Locally

Clone the repository:

```bash
git clone git@github.com:Nishat792/devops-assessment.git
cd devops-assessment
```

Create and activate a virtual environment:

```bash
python3 -m venv venv
source venv/bin/activate
```

Install dependencies:

```bash
pip install -r requirements.txt
pip install pytest httpx pytest-cov ruff
```

Run the application:

```bash
uvicorn app.main:app --host 0.0.0.0 --port 8081
```

Available endpoints:

| Endpoint | Purpose |
|---|---|
| `/` | Application information |
| `/health` | Health check |
| `/metrics` | Prometheus metrics |

Example:

```bash
curl http://localhost:8081/
curl http://localhost:8081/health
curl http://localhost:8081/metrics
```

## 6. Run Tests

```bash
ruff check app tests
python -m pytest --cov=app --cov-report=term-missing
```

The CI workflow enforces an 80% minimum test coverage threshold.

## 7. Docker Deployment

Build the image:

```bash
sudo docker build -t devops-assessment-api:1.0.0 .
```

Start the application:

```bash
sudo docker compose up -d --build api
```

Check container status:

```bash
sudo docker compose ps
```

The application is exposed on:

```text
http://localhost:8081
```

Port 8081 is used on the host because port 8080 may already be occupied by another service.

Stop the application:

```bash
sudo docker compose down
```

## 8. Monitoring Stack

Start all services:

```bash
sudo docker compose up -d
```

Access Grafana:

```text
http://localhost:3000
```

Grafana login:
- Username: `admin`
- Password: Set using `GRAFANA_ADMIN_PASSWORD` in the local `.env` file.

Monitoring components:

| Component | Responsibility |
|---|---|
| Prometheus | Scrapes and stores metrics |
| Grafana | Dashboards and visualization |
| Loki | Log aggregation |
| Grafana Alloy | Collects Docker application logs |
| Node Exporter | Host-level metrics |
| cAdvisor | Container resource metrics |

Prometheus scrapes the FastAPI application, Node Exporter, and cAdvisor.

Grafana uses provisioned Prometheus and Loki data sources and file-based dashboards.

Loki retention is configured for 7 days. Prometheus retention is configured for 15 days.

### Alert Rules

Configured alert rules include:
- Application error rate above 5%.
- Application p95 latency above 500 ms.
- Host CPU usage above 80%.
- Host memory usage above 85%.
- Host disk usage above 85%.

These are demonstration thresholds and should be tuned using production workload baselines.

Alert rules are evaluated by Prometheus. Alertmanager notification delivery is not configured.

## 9. System Health Script

The Bash script is located at:

```text
scripts/system_health.sh
```

Run it:

```bash
chmod +x scripts/system_health.sh
./scripts/system_health.sh
```

Display help:

```bash
./scripts/system_health.sh --help
```

The script checks CPU, memory, filesystem usage, load average, and top memory-consuming processes. It supports configurable thresholds, JSON output, timestamped logging, and log rotation.

ShellCheck validation:

```bash
shellcheck scripts/system_health.sh
```

Exit codes:
- `0`: Healthy
- `1`: Warning threshold exceeded
- `2`: Invalid usage or required command unavailable

Scheduled cron/systemd execution is not configured yet.

## 10. CI Pipeline

Workflow:

```text
.github/workflows/ci-cd.yml
```

The current GitHub Actions workflow runs:
- Python linting with Ruff.
- Unit tests with coverage enforcement.
- ShellCheck validation.
- Hadolint Dockerfile checks.
- Trivy filesystem security scanning for critical findings.

The workflow currently provides CI validation. Multi-architecture image publishing, AWS deployment, deployment smoke tests, and automated rollback are not configured yet.

## 11. Security Considerations

- The application runs as a non-root user inside the Docker image.
- `.env` and other secret files must not be committed to Git.
- Grafana signup is disabled.
- Prometheus and Loki are not published directly to host ports in the Compose configuration.
- Monitoring images use explicit version tags.
- Docker socket access by Alloy and privileged cAdvisor access increase host-level security risk. Restrict access and review these permissions before production use.
- Use a secret manager or protected CI/CD secrets for production credentials.

## 12. Deployment and Rollback

Local deployment:

```bash
sudo docker compose up -d --build
```

Check status:

```bash
sudo docker compose ps
```

View logs:

```bash
sudo docker compose logs --tail=100 api
```

Rollback locally to a previous image requires restoring the previous image tag in the Compose configuration and recreating the API service.

Automated AWS deployment and rollback are not implemented yet.

## 13. AWS Cost Considerations

No AWS infrastructure has been provisioned by this project yet, so there is no measured monthly AWS cost.

Actual cost will depend on:
- EC2 instance type and running hours.
- EBS storage.
- Data transfer.
- CloudWatch log ingestion and retention.
- S3 state storage.
- Region and applicable pricing.

Use the AWS Pricing Calculator before deploying resources.

## 14. Kubernetes and Terraform Status

Terraform infrastructure provisioning and Kubernetes manifests are planned assessment components but are not included in the current implementation.

Production deployment should additionally include:
- AWS VPC, EC2, security groups, IAM, and remote Terraform state.
- Kubernetes Deployment, Service, ConfigMap, Secret, and HPA.
- Readiness and liveness probes.
- Resource requests and limits.
- Non-root containers and restricted filesystem access.

## 15. Future Improvements

- Complete Terraform AWS infrastructure provisioning.
- Add Kubernetes manifests and validate with a local cluster.
- Publish multi-architecture Docker images to a container registry.
- Add secure automated EC2 deployment and rollback.
- Configure Alertmanager notifications.
- Add scheduled execution for the system health script.
- Add SBOM generation and image signing.
- Add distributed tracing.

## 16. AI Usage Note

AI assistance was used for learning, troubleshooting, reviewing configuration, and understanding DevOps concepts during development. Commands, configurations, and application behavior were tested in the local Ubuntu environment where applicable. The implementation and its limitations are documented honestly.

---

**Repository:** https://github.com/Nishat792/devops-assessment

## Kubernetes Deployment Status

- Local Kubernetes cluster tested using Minikube.
- Deployment configured with 2 replicas and RollingUpdate strategy.
- Readiness and liveness probes use `/health`.
- ConfigMap and Kubernetes Secret are configured.
- CPU and memory requests and limits are configured.
- Containers run as non-root with read-only root filesystem.
- Service uses ClusterIP; local access tested using kubectl port-forward.
- HPA configured with minimum 2 and maximum 5 replicas, targeting 70% CPU.
- Metrics Server enabled and Pod metrics verified.
- Rolling update from image 1.0.0 to 1.0.1 tested.
- Rollback to image 1.0.0 tested successfully.

## Implementation Limitations

- Terraform and AWS/EC2 deployment were intentionally skipped. No AWS resources were created.
- Kubernetes was tested locally on Minikube, not on a production cluster or EKS.
- GitHub Actions currently performs CI validation; automated registry publishing and EC2 deployment are not configured.
- Cron scheduling is configured for the system health script, but cron execution was not independently verified.
- Prometheus alert rules are configured, but Alertmanager notifications are not configured.
- The Kubernetes Secret contains a demonstration placeholder, not a production secret.

## Future Improvements

- Implement Terraform infrastructure and remote state management.
- Deploy to AWS using a secure CI/CD pipeline.
- Add container image publishing, multi-platform builds and vulnerability scanning in the release workflow.
- Configure Alertmanager notifications.
- Add production Kubernetes ingress, secret management and monitoring.
