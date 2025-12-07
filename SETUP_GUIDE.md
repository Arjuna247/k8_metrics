# Quick Setup Guide for New Systems

This guide ensures consistent deployment across different systems/devices.

## Prerequisites

Install these tools before starting:
- **kubectl** - Kubernetes CLI
- **docker** - Container runtime
- **helm** - Kubernetes package manager
- **minikube/kind/Docker Desktop** - Local Kubernetes cluster

## One-Command Setup

```bash
./run-and-monitor.sh
```

This automated script handles everything and uses the [prometheus-values.yaml](prometheus-values.yaml) configuration file.

## What Gets Deployed

1. **Metrics App** - Your Node.js application
2. **Prometheus** - Metrics collection and monitoring
3. **Grafana** - Metrics visualization and dashboards

## Access Your Services

After running the script, you'll see output like this:

```
Application Endpoints:
  Metrics App:     http://localhost:3000
  Metrics Endpoint: http://localhost:3000/metrics

Monitoring Endpoints:
  Prometheus:       http://localhost:9090
  Grafana:          http://localhost:3001

Grafana Login Credentials:
  Username: admin
  Password: admin
```

## Grafana Login

- **URL**: http://localhost:3001
- **Username**: `admin`
- **Password**: `admin` (configured in [prometheus-values.yaml](prometheus-values.yaml#L33))

### Why Consistent Passwords?

The [run-and-monitor.sh](run-and-monitor.sh) script now uses the `-f prometheus-values.yaml` flag when installing Helm charts. This ensures:
- Same password on every installation
- No random password generation
- Predictable credentials across all systems

## Customizing the Password

To change the Grafana admin password:

1. Edit [prometheus-values.yaml](prometheus-values.yaml#L33):
   ```yaml
   grafana:
     adminPassword: "your-new-password"
   ```

2. Run the setup script or manually upgrade:
   ```bash
   helm upgrade prom prometheus-community/kube-prometheus-stack \
     -n monitoring -f prometheus-values.yaml
   ```

## Manual Deployment (Alternative)

If you prefer step-by-step manual setup:

### 1. Build and Deploy App
```bash
docker build -t metrics-app:1 .
kubectl apply -f metrics-app.yaml
```

### 2. Install Prometheus/Grafana
```bash
helm repo add prometheus-community https://prometheus-community.github.io/helm-charts
helm repo update

helm install prom prometheus-community/kube-prometheus-stack \
  -n monitoring --create-namespace \
  -f prometheus-values.yaml \
  --set prometheus.prometheusSpec.serviceMonitorSelectorNilUsesHelmValues=false
```

### 3. Deploy ServiceMonitor
```bash
kubectl apply -f metrics-app-servicemonitor.yaml
```

### 4. Port Forward
```bash
kubectl port-forward -n default svc/metrics-app-service 3000:3000 &
kubectl port-forward -n monitoring svc/prom-kube-prometheus-prometheus 9090:9090 &
kubectl port-forward -n monitoring svc/prom-grafana 3001:80 &
```

## Troubleshooting on New Systems

### Can't Login to Grafana?

**Option 1**: Check what password is configured
```bash
cat prometheus-values.yaml | grep adminPassword
```

**Option 2**: Retrieve the actual password from Kubernetes
```bash
kubectl get secret prom-grafana -n monitoring \
  -o jsonpath="{.data.admin-password}" | base64 --decode && echo
```

**Option 3**: Force password update
```bash
helm upgrade prom prometheus-community/kube-prometheus-stack \
  -n monitoring -f prometheus-values.yaml
```

### Cluster-Specific Setup

**Minikube**:
```bash
minikube start
eval $(minikube docker-env)  # Use minikube's Docker
./run-and-monitor.sh
```

**Kind**:
```bash
kind create cluster --name k8s-metrics
./run-and-monitor.sh
```

**Docker Desktop**:
```bash
# Enable Kubernetes in Docker Desktop settings
./run-and-monitor.sh
```

## Clean Up

To remove everything:
```bash
kubectl delete -f metrics-app.yaml
kubectl delete -f metrics-app-servicemonitor.yaml
helm uninstall prom -n monitoring
kubectl delete namespace monitoring
```

## Version Control

This repository includes:
- [prometheus-values.yaml](prometheus-values.yaml) - Grafana/Prometheus configuration
- [run-and-monitor.sh](run-and-monitor.sh) - Automated deployment script
- All Kubernetes manifests

**Commit these files** to ensure anyone cloning the repo gets the same setup!

## Summary

The key to reproducibility:
1. **Use the values file**: `-f prometheus-values.yaml` ensures consistent configuration
2. **Version control everything**: All configs are in git
3. **Use the automation script**: [run-and-monitor.sh](run-and-monitor.sh) handles everything correctly
4. **Document credentials**: Password is clearly documented in [prometheus-values.yaml](prometheus-values.yaml#L33)

Now you can clone this repo on any system and get identical results!
