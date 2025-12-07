# Sample K8s Metrics App

A sample Node.js application that exposes Prometheus metrics for monitoring in Kubernetes environments.

## Overview

This application demonstrates how to:
- Create a simple Express.js web server
- Expose Prometheus metrics using `prom-client`
- Deploy the application to Kubernetes
- Configure Prometheus monitoring with ServiceMonitor

## Features

- **Health Endpoint**: Simple root endpoint (`/`) that tracks request counts
- **Metrics Endpoint**: Prometheus-compatible metrics endpoint (`/metrics`)
- **Default Metrics**: CPU and memory usage of the application
- **Custom Metrics**: Counter for total requests received

## Prerequisites

- Node.js 18 or higher
- Docker
- Kubernetes cluster (minikube, kind, or cloud provider)
- Prometheus Operator (for ServiceMonitor support)

## Windows Setup

### 1. Install Prerequisites

#### Node.js
1. Download Node.js 18+ from [nodejs.org](https://nodejs.org/)
2. Run the installer and follow the setup wizard
3. Verify installation:
```powershell
node --version
npm --version
```

#### Docker Desktop
1. Download Docker Desktop for Windows from [docker.com](https://www.docker.com/products/docker-desktop)
2. Install and enable WSL 2 backend during setup
3. Start Docker Desktop
4. Verify installation:
```powershell
docker --version
docker ps
```

#### Kubernetes (Choose one option)

**Option A: Docker Desktop Kubernetes (Recommended for beginners)**
1. Open Docker Desktop
2. Go to Settings → Kubernetes
3. Check "Enable Kubernetes"
4. Click "Apply & Restart"
5. Verify installation:
```powershell
kubectl version --client
kubectl cluster-info
```

**Option B: Minikube**
1. Install using Chocolatey:
```powershell
choco install minikube
```
   Or download installer from [minikube.sigs.k8s.io](https://minikube.sigs.k8s.io/docs/start/)

2. Start minikube:
```powershell
minikube start --driver=docker
```

3. Verify installation:
```powershell
kubectl get nodes
```

**Option C: Kind (Kubernetes in Docker)**
1. Download kind from [GitHub releases](https://github.com/kubernetes-sigs/kind/releases)
2. Add kind.exe to your PATH
3. Create a cluster:
```powershell
kind create cluster --name metrics-cluster
```

### 2. Clone or Navigate to Project

```powershell
cd C:\path\to\sample_k8
```

### 3. Local Development on Windows

Install dependencies:
```powershell
npm install
```

Start the server:
```powershell
npm start
```

Access the application:
- Main endpoint: http://localhost:3000
- Metrics endpoint: http://localhost:3000/metrics

### 4. Docker Build on Windows

Build the Docker image:
```powershell
docker build -t metrics-app:1 .
```

Run locally with Docker:
```powershell
docker run -p 3000:3000 metrics-app:1
```

### 5. Deploy to Kubernetes on Windows

**If using Docker Desktop Kubernetes:**
```powershell
kubectl apply -f metrics-app.yaml
```

**If using Minikube:**
```powershell
# Use minikube's Docker daemon
minikube docker-env | Invoke-Expression
docker build -t metrics-app:1 .

# Deploy
kubectl apply -f metrics-app.yaml
```

**If using Kind:**
```powershell
# Build image
docker build -t metrics-app:1 .

# Load image into kind cluster
kind load docker-image metrics-app:1 --name metrics-cluster

# Deploy
kubectl apply -f metrics-app.yaml
```

### 6. Windows-Specific Commands

**Port forwarding:**
```powershell
kubectl port-forward svc/metrics-app-service 3000:3000
```

**Generate traffic (PowerShell):**
```powershell
1..10 | ForEach-Object { Invoke-WebRequest http://localhost:3000 }
```

**View logs:**
```powershell
kubectl logs -l app=metrics-app --tail=50
```

### Windows Troubleshooting

**Issue: "docker: command not found"**
- Ensure Docker Desktop is running
- Restart your terminal after Docker installation

**Issue: "kubectl: command not found"**
- Add kubectl to PATH: `C:\Program Files\Docker\Docker\resources\bin`
- Or install separately via Chocolatey: `choco install kubernetes-cli`

**Issue: Minikube won't start**
```powershell
# Check Hyper-V or Docker driver status
minikube delete
minikube start --driver=docker --alsologtostderr
```

**Issue: Port already in use**
```powershell
# Find process using port 3000
netstat -ano | findstr :3000

# Kill process by PID
taskkill /PID <PID> /F
```

**Issue: WSL 2 installation required**
1. Open PowerShell as Administrator
2. Run:
```powershell
wsl --install
```
3. Restart computer
4. Reinstall Docker Desktop

## Project Structure

```
sample_k8/
├── server.js                           # Main application server
├── package.json                        # Node.js dependencies
├── Dockerfile                          # Container image definition
├── metrics-app.yaml                    # Kubernetes Deployment and Service
└── metrics-app-servicemonitor.yaml     # Prometheus ServiceMonitor config
```

## Local Development

1. Install dependencies:
```bash
npm install
```

2. Start the server:
```bash
npm start
```

3. Access the application:
- Main endpoint: http://localhost:3000
- Metrics endpoint: http://localhost:3000/metrics

## Docker Build

Build the Docker image:
```bash
docker build -t metrics-app:1 .
```

Run locally with Docker:
```bash
docker run -p 3000:3000 metrics-app:1
```

## Kubernetes Deployment

### 1. Deploy the Application

Apply the Kubernetes manifests:
```bash
kubectl apply -f metrics-app.yaml
```

This creates:
- **Deployment**: Runs the metrics-app container
- **Service**: Exposes the app on port 3000 (ClusterIP)

### 2. Verify Deployment

Check the pods:
```bash
kubectl get pods -l app=metrics-app
```

Check the service:
```bash
kubectl get svc metrics-app-service
```

### 3. Set Up Prometheus Monitoring

Apply the ServiceMonitor (requires Prometheus Operator):
```bash
kubectl apply -f metrics-app-servicemonitor.yaml
```

**Important**: The ServiceMonitor requires the label `release: prom` to match your Prometheus Helm release name. Update this label in [metrics-app-servicemonitor.yaml](metrics-app-servicemonitor.yaml#L6) if your release has a different name.

## Metrics Exposed

### Default Metrics
- `process_cpu_user_seconds_total`
- `process_cpu_system_seconds_total`
- `nodejs_heap_size_total_bytes`
- `nodejs_heap_size_used_bytes`
- And more Node.js runtime metrics

### Custom Metrics
- `sample_app_requests_total`: Total number of requests received by the root endpoint

## Testing

### Access the Application

Port-forward to access locally:
```bash
kubectl port-forward svc/metrics-app-service 3000:3000
```

Then visit:
- http://localhost:3000 - Main endpoint
- http://localhost:3000/metrics - Metrics endpoint

### Generate Traffic

Generate some requests to see metrics change:
```bash
for i in {1..10}; do curl http://localhost:3000; done
```

### View in Prometheus

Once ServiceMonitor is configured:
1. Access your Prometheus UI
2. Query for `sample_app_requests_total`
3. View the request count metrics

## Configuration

### Changing the Port

To change the default port (3000), update:
1. [server.js:29](server.js#L29) - Application listen port
2. [Dockerfile:6](Dockerfile#L6) - EXPOSE directive
3. [metrics-app.yaml:19](metrics-app.yaml#L19) - containerPort
4. [metrics-app.yaml:33](metrics-app.yaml#L33) - Service port and targetPort

### Scaling

Scale the deployment:
```bash
kubectl scale deployment metrics-app --replicas=3
```

## Quick Start with Automation Script

For a fully automated deployment, use the provided script:
```bash
chmod +x run-and-monitor.sh
./run-and-monitor.sh
```

This script will:
1. Build the Docker image
2. Deploy the application
3. Install Prometheus and Grafana using the [prometheus-values.yaml](prometheus-values.yaml) configuration
4. Set up port forwarding
5. Display Grafana credentials automatically

### Grafana Login
After running the script, Grafana will be available at http://localhost:3001

**Default credentials (configured in [prometheus-values.yaml](prometheus-values.yaml#L33)):**
- Username: `admin`
- Password: `admin`

**Note**: The password is set in [prometheus-values.yaml](prometheus-values.yaml#L33). When deploying on a new system, the script automatically uses this file, ensuring consistent credentials across deployments.

## Manual Prometheus/Grafana Setup

If you prefer manual installation:

```bash
# Add Helm repository
helm repo add prometheus-community https://prometheus-community.github.io/helm-charts
helm repo update

# Install with custom values
helm install prom prometheus-community/kube-prometheus-stack \
  -n monitoring --create-namespace \
  -f prometheus-values.yaml \
  --set prometheus.prometheusSpec.serviceMonitorSelectorNilUsesHelmValues=false

# Port forward Grafana
kubectl port-forward -n monitoring svc/prom-grafana 3001:80
```

Access Grafana at http://localhost:3001 with credentials from [prometheus-values.yaml](prometheus-values.yaml#L33).

### Retrieving Grafana Password

If you forgot the password or need to retrieve it from a Kubernetes secret:
```bash
kubectl get secret prom-grafana -n monitoring -o jsonpath="{.data.admin-password}" | base64 --decode && echo
```

## Troubleshooting

### Pods not starting
```bash
kubectl logs -l app=metrics-app
kubectl describe pod -l app=metrics-app
```

### Grafana password not working
1. Check the configured password in [prometheus-values.yaml](prometheus-values.yaml#L33)
2. Retrieve the actual password from the secret:
   ```bash
   kubectl get secret prom-grafana -n monitoring -o jsonpath="{.data.admin-password}" | base64 --decode && echo
   ```
3. If passwords don't match, upgrade the Helm release:
   ```bash
   helm upgrade prom prometheus-community/kube-prometheus-stack -n monitoring -f prometheus-values.yaml
   ```

### Metrics not appearing in Prometheus
- Verify ServiceMonitor label matches Prometheus release name
- Check Prometheus logs for scraping errors
- Ensure the Service has the correct label selector

### Image not found
If using local images with minikube/kind:
```bash
# For minikube
eval $(minikube docker-env)
docker build -t metrics-app:1 .

# For kind
kind load docker-image metrics-app:1
```

## License

ISC

## Author

Sample application for Kubernetes metrics demonstration
