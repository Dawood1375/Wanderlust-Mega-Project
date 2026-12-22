# Wanderlust Mega Project — Local DevSecOps & GitOps Implementation

A containerized three-tier MERN application deployed locally on a multi-node Kubernetes cluster using **kind**, with an automated CI/CD and GitOps workflow.

This repository documents a local implementation. It does **not** require AWS, EKS, EC2 instances, `eksctl`, or cloud infrastructure.

## Project Overview

Wanderlust is a travel-blog application built with the MERN stack. This project focuses on automating the application delivery lifecycle:

1. Developers push application changes to GitHub.
2. Jenkins CI builds the frontend and backend Docker images.
3. Security and code-quality checks run as part of the CI pipeline.
4. Successful images are pushed to Docker Hub.
5. Jenkins CD updates the image tags in the Kubernetes manifests stored in GitHub.
6. Argo CD detects the Git change and reconciles the Kubernetes cluster.
7. Kubernetes performs the rolling update of the application.

The Kubernetes environment runs locally through **Docker Desktop, WSL2, and kind**.

## Architecture

```mermaid
flowchart TD
    A[Developer pushes code to GitHub] --> B[Jenkins CI]
    B --> C[OWASP Dependency-Check]
    B --> D[SonarQube analysis]
    C --> E[Build frontend and backend images]
    D --> E
    E --> F[Push images to Docker Hub]
    F --> G[Jenkins CD updates image tags in Git]
    G --> H[GitHub Kubernetes manifests]
    H --> I[Argo CD]
    I --> J[Local kind Kubernetes cluster]
    J --> K[Traefik Ingress]
    K --> L[Wanderlust Frontend]
    L --> M[Wanderlust Backend]
    M --> N[MongoDB]
    M --> O[Redis]
```

## Technology Stack

| Area | Technology | Purpose |
|---|---|---|
| Source control | Git and GitHub | Application source code and Kubernetes configuration |
| Containerization | Docker | Build and run application containers |
| CI | Jenkins | Automate build, scan, and image-publishing stages |
| Dependency security | OWASP Dependency-Check | Identify vulnerable project dependencies |
| Code quality | SonarQube | Static code analysis and quality checks |
| Container registry | Docker Hub | Store frontend and backend images |
| Orchestration | Kubernetes with kind | Run a local multi-node Kubernetes cluster |
| GitOps / CD | Argo CD | Reconcile cluster resources from Git |
| Ingress | Traefik | Route browser traffic to the application |
| Application cache | Redis | Caching service used by the application |
| Database | MongoDB | Application database |
| Packaging | Helm | Install and manage Kubernetes charts |
| Monitoring (optional) | Prometheus and Grafana | Metrics collection and visualization |

## Local Environment

The implementation was built and tested in the following local environment:

- Windows host with Docker Desktop.
- WSL2 running Ubuntu.
- A local kind cluster named `my-cluster`.
- Kubernetes context: `kind-my-cluster`.
- Four Kubernetes nodes:
  - `my-cluster-control-plane`
  - `my-cluster-worker`
  - `my-cluster-worker2`
  - `my-cluster-worker3`
- Docker Hub namespace: `dawoodashraf`.

The cluster is local to the machine. It is not an AWS EKS cluster.

### Application workloads

The application runs in the `wanderlust` namespace:

- `frontend-deployment`
- `backend-deployment`
- `mongo-deployment`
- `redis-deployment`

The MongoDB data is backed by a Kubernetes PersistentVolumeClaim (`mongo-pvc`). Do not delete that PVC or its volume if you need to preserve the database.

## Prerequisites

Install or configure the following on the local machine:

- Docker Desktop with WSL2 integration enabled.
- WSL2 with Ubuntu.
- Git.
- `kubectl`.
- kind.
- Helm.
- A GitHub account and access to this repository.
- A Docker Hub account.
- Jenkins with the required plugins, credentials, and pipeline configuration.
- SonarQube configured for Jenkins integration.

Check the local Kubernetes context and cluster:

```bash
kubectl config current-context
kubectl get nodes -o wide
```

The expected context for this implementation is:

```text
kind-my-cluster
```

## Repository Layout

The key project areas include:

```text
Wanderlust-Mega-Project/
├── frontend/                 # Frontend application
├── backend/                  # Backend application
├── kubernetes/               # Kubernetes application manifests
├── GitOps/                   # Argo CD application definitions and GitOps config
├── Jenkinsfile               # Pipeline definition (if maintained at repository root)
└── README.md
```

The exact files may evolve as the project changes. The `kubernetes/` directory is the application path monitored by the `wanderlust` Argo CD application. The `GitOps/` directory contains separate Argo CD application configuration, including the Traefik deployment configuration.

## CI/CD Workflow

### 1. Jenkins CI — `Wanderlust-CI`

The CI pipeline automates the application build and validation process.

Its main responsibilities are:

- Check out the latest source code from GitHub.
- Install project dependencies as required by the pipeline.
- Run OWASP Dependency-Check.
- Run SonarQube code analysis.
- Build frontend and backend Docker images.
- Tag the images.
- Push the images to Docker Hub.

The image repositories used by this project are:

```text
dawoodashraf/wanderlust-frontend-beta
dawoodashraf/wanderlust-backend-beta
```

Use Jenkins credentials for GitHub, Docker Hub, and SonarQube. Do not store access tokens, passwords, or other secrets in the repository.

### 2. Jenkins CD — `Wanderlust-CD`

The CD pipeline updates the frontend and backend image tags in the Kubernetes configuration stored in GitHub.

This keeps the desired application version in Git rather than relying on manual changes to the live cluster.

### 3. Argo CD — GitOps deployment

Argo CD watches the GitHub repository and the `kubernetes/` directory on the `main` branch for the `wanderlust` application.

The application is configured for automated synchronization and self-healing. When Jenkins CD pushes updated image tags to Git, Argo CD reconciles the cluster to match the repository.

Check the application:

```bash
kubectl get applications -n argocd
```

Check the application resources:

```bash
kubectl get all -n wanderlust
```

Check deployment rollout status:

```bash
kubectl rollout status deployment/frontend-deployment -n wanderlust
kubectl rollout status deployment/backend-deployment -n wanderlust
```

## Accessing the Application

Traefik is used as the ingress controller.

The local application hostname used in this setup is:

```text
http://wanderlust.local
```

On the Windows host, add this entry to the hosts file if it is not already present:

```text
127.0.0.1 wanderlust.local
```

Hosts file location:

```text
C:\Windows\System32\drivers\etc\hosts
```

The kind cluster and Traefik configuration must be running for this address to work.

### Accessing Argo CD

Forward the Argo CD server service to localhost:

```bash
kubectl port-forward svc/argocd-server -n argocd 8081:443 --address 0.0.0.0
```

Then open:

```text
https://localhost:8081
```

Keep the port-forward command running in its terminal while using the dashboard.

### Accessing SonarQube

If the SonarQube container is running with port `9000` published, open:

```text
http://localhost:9000
```

Check its container status with:

```bash
docker ps --filter name=sonarqube
```

## Monitoring — Prometheus and Grafana (Optional)

Prometheus and Grafana were explored and configured as an optional monitoring stack using the Prometheus Community `kube-prometheus-stack` Helm chart through a separate Argo CD Application.

The configuration was intended to provide:

- Prometheus metrics collection.
- Grafana dashboards and visualization.
- Kubernetes node metrics through Node Exporter.
- Kubernetes workload metrics through kube-state-metrics.
- Prometheus Operator-managed monitoring resources.

**Important implementation note:** The monitoring stack was not kept running in the final local environment because it placed too much load on the available machine resources. Its Kubernetes namespace and Argo CD Application were removed to keep the local environment lightweight. Prometheus and Grafana should therefore be considered an optional, configured extension—not a currently running or validated part of the deployment.

On a machine with sufficient CPU and RAM, the monitoring configuration can be reviewed and deployed separately. Do not install it automatically as part of every application CI build; monitoring is infrastructure managed independently from application releases.

## Useful Kubernetes Commands

```bash
# View cluster nodes
kubectl get nodes -o wide

# View namespaces
kubectl get namespaces

# View application workloads
kubectl get pods -n wanderlust -o wide

# View application services
kubectl get services -n wanderlust

# View ingress resources
kubectl get ingress -A

# View Argo CD applications
kubectl get applications -n argocd

# Follow application pod changes
kubectl get pods -n wanderlust -w

# Inspect a deployment
kubectl describe deployment frontend-deployment -n wanderlust

# Check recent events
kubectl get events -n wanderlust --sort-by=.metadata.creationTimestamp
```

## Troubleshooting

### Application changes are not appearing

Check the image configured in the deployment:

```bash
kubectl get deployment frontend-deployment -n wanderlust \
  -o jsonpath='{.spec.template.spec.containers[*].image}'; echo
```

Check the rollout:

```bash
kubectl rollout status deployment/frontend-deployment -n wanderlust
kubectl get pods -n wanderlust
```

Then verify that Jenkins CD updated the image tag in Git and that the Argo CD application is synchronized.

### Argo CD application status

```bash
kubectl get applications -n argocd
kubectl describe application wanderlust -n argocd
```

### Pod troubleshooting

```bash
kubectl describe pod <pod-name> -n wanderlust
kubectl logs <pod-name> -n wanderlust
```

For a container that has restarted, inspect its previous logs:

```bash
kubectl logs <pod-name> -n wanderlust --previous
```

## Data and Cleanup Warning

This is a local development and portfolio environment. Stopping Docker Desktop or shutting down WSL can make the local application temporarily unavailable.

Before removing Kubernetes resources, inspect what they own and what data they store.

**Do not casually delete:**

- The `wanderlust` namespace.
- The `mongo-pvc` PersistentVolumeClaim.
- The MongoDB PersistentVolume.
- Docker volumes used by MongoDB, SonarQube, or other services.

Deleting a PVC or Docker volume can permanently remove application or database data.

To inspect persistent storage:

```bash
kubectl get pvc -A
kubectl get pv
docker volume ls
```

To inspect Docker disk usage:

```bash
docker system df
```

Avoid broad cleanup commands such as `docker system prune --volumes` unless you have identified and backed up every volume that may be affected.

## Future Improvements

- Reintroduce Prometheus and Grafana on a machine with adequate resources.
- Add a lightweight root Argo CD application (App of Apps) to bootstrap and manage the GitOps applications from one entry point.
- Add alerting and application-specific dashboards when monitoring is enabled.
- Improve automated test coverage and pipeline quality gates.
- Add documented backup and restore procedures for MongoDB.

## Project Status

| Component | Implementation status |
|---|---|
| MERN application | Deployed locally on Kubernetes |
| Docker images | Built and pushed to Docker Hub |
| Jenkins CI | Configured for build, scanning, and image publishing |
| Jenkins CD | Configured to update Kubernetes image tags in Git |
| OWASP Dependency-Check | Integrated into CI |
| SonarQube | Integrated into CI |
| kind Kubernetes cluster | Running locally with four nodes |
| Argo CD | Managing application deployment through GitOps |
| Traefik | Configured for local ingress |
| MongoDB and Redis | Deployed in the application namespace |
| Prometheus and Grafana | Optional configuration explored; not currently running |

---

**Note:** This README describes the local implementation and its current state. It intentionally removes the original AWS EC2, EKS, `eksctl`, IAM, security-group, and cloud NodePort deployment instructions because they do not apply to this setup.
