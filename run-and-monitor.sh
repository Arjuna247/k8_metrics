#!/bin/bash

# Colors for output
RED='\033[0;31m'
GREEN='\033[0;32m'
YELLOW='\033[1;33m'
BLUE='\033[0;34m'
NC='\033[0m' # No Color

# Configuration
NAMESPACE="default"
APP_NAME="metrics-app"
PROMETHEUS_NAMESPACE="monitoring"

echo -e "${BLUE}========================================${NC}"
echo -e "${BLUE}  K8s Metrics App Deployment Script${NC}"
echo -e "${BLUE}========================================${NC}\n"

# Function to check if command exists
command_exists() {
    command -v "$1" >/dev/null 2>&1
}

# Function to wait for pod to be ready
wait_for_pod() {
    local label=$1
    local namespace=$2
    local timeout=300
    local elapsed=0

    echo -e "${YELLOW}Waiting for pod with label ${label} in namespace ${namespace}...${NC}"
    while [ $elapsed -lt $timeout ]; do
        status=$(kubectl get pods -l "$label" -n "$namespace" -o jsonpath='{.items[0].status.phase}' 2>/dev/null)
        if [ "$status" = "Running" ]; then
            echo -e "${GREEN}✓ Pod is running${NC}"
            return 0
        fi
        sleep 5
        elapsed=$((elapsed + 5))
        echo -n "."
    done
    echo -e "${RED}✗ Timeout waiting for pod${NC}"
    return 1
}

# Check prerequisites
echo -e "${YELLOW}Checking prerequisites...${NC}"
for cmd in kubectl docker; do
    if ! command_exists "$cmd"; then
        echo -e "${RED}✗ $cmd is not installed${NC}"
        exit 1
    fi
    echo -e "${GREEN}✓ $cmd is installed${NC}"
done

# Check if kubectl can connect to cluster
if ! kubectl cluster-info &>/dev/null; then
    echo -e "${RED}✗ Cannot connect to Kubernetes cluster${NC}"
    echo -e "${YELLOW}Please ensure your cluster is running (minikube start / kind create cluster)${NC}"
    exit 1
fi
echo -e "${GREEN}✓ Connected to Kubernetes cluster${NC}\n"

# Step 1: Build Docker image
echo -e "${BLUE}Step 1: Building Docker image...${NC}"
if docker build -t metrics-app:1 . ; then
    echo -e "${GREEN}✓ Docker image built successfully${NC}\n"
else
    echo -e "${RED}✗ Failed to build Docker image${NC}"
    exit 1
fi

# Load image into cluster (for minikube/kind)
if command_exists minikube && minikube status &>/dev/null; then
    echo -e "${YELLOW}Detected Minikube, loading image...${NC}"
    minikube image load metrics-app:1
    echo -e "${GREEN}✓ Image loaded into Minikube${NC}\n"
elif command_exists kind && kind get clusters 2>/dev/null | grep -q .; then
    CLUSTER=$(kind get clusters | head -n1)
    echo -e "${YELLOW}Detected Kind cluster: $CLUSTER, loading image...${NC}"
    kind load docker-image metrics-app:1 --name "$CLUSTER"
    echo -e "${GREEN}✓ Image loaded into Kind cluster${NC}\n"
fi

# Step 2: Deploy the application
echo -e "${BLUE}Step 2: Deploying application...${NC}"
kubectl apply -f metrics-app.yaml
sleep 5
wait_for_pod "app=metrics-app" "$NAMESPACE"
echo -e "${GREEN}✓ Application deployed${NC}\n"

# Step 3: Create monitoring namespace
echo -e "${BLUE}Step 3: Setting up monitoring namespace...${NC}"
kubectl create namespace "$PROMETHEUS_NAMESPACE" 2>/dev/null || echo "Namespace already exists"
echo -e "${GREEN}✓ Monitoring namespace ready${NC}\n"

# Step 4: Deploy Prometheus using Helm (if available) or manifests
echo -e "${BLUE}Step 4: Deploying Prometheus...${NC}"
if command_exists helm; then
    echo -e "${YELLOW}Using Helm to deploy Prometheus...${NC}"

    # Add Prometheus community Helm repo
    helm repo add prometheus-community https://prometheus-community.github.io/helm-charts 2>/dev/null || true
    helm repo update

    # Check if Prometheus is already installed
    if helm list -n "$PROMETHEUS_NAMESPACE" | grep -q prometheus; then
        echo -e "${YELLOW}Prometheus already installed, upgrading...${NC}"
        helm upgrade prometheus prometheus-community/kube-prometheus-stack \
            --namespace "$PROMETHEUS_NAMESPACE" \
            -f prometheus-values.yaml \
            --set prometheus.prometheusSpec.serviceMonitorSelectorNilUsesHelmValues=false
    else
        helm install prometheus prometheus-community/kube-prometheus-stack \
            --namespace "$PROMETHEUS_NAMESPACE" \
            -f prometheus-values.yaml \
            --set prometheus.prometheusSpec.serviceMonitorSelectorNilUsesHelmValues=false
    fi

    wait_for_pod "app.kubernetes.io/name=prometheus" "$PROMETHEUS_NAMESPACE"
    wait_for_pod "app.kubernetes.io/name=grafana" "$PROMETHEUS_NAMESPACE"
    echo -e "${GREEN}✓ Prometheus and Grafana deployed via Helm${NC}\n"
else
    echo -e "${YELLOW}Helm not found. Please install Helm or manually deploy Prometheus${NC}"
    echo -e "${YELLOW}Visit: https://helm.sh/docs/intro/install/${NC}\n"
fi

# Step 5: Deploy ServiceMonitor
echo -e "${BLUE}Step 5: Deploying ServiceMonitor...${NC}"
kubectl apply -f metrics-app-servicemonitor.yaml
echo -e "${GREEN}✓ ServiceMonitor deployed${NC}\n"

# Step 6: Setup port forwarding
echo -e "${BLUE}Step 6: Setting up port forwarding...${NC}"

# Kill any existing port-forward processes
pkill -f "port-forward" 2>/dev/null || true
sleep 2

# Port forward for metrics app
echo -e "${YELLOW}Starting port-forward for metrics-app on port 3000...${NC}"
kubectl port-forward -n "$NAMESPACE" svc/metrics-app-service 3000:3000 &>/dev/null &
APP_PID=$!

# Port forward for Prometheus
echo -e "${YELLOW}Starting port-forward for Prometheus on port 9090...${NC}"
kubectl port-forward -n "$PROMETHEUS_NAMESPACE" svc/prometheus-kube-prometheus-prometheus 9090:9090 &>/dev/null &
PROM_PID=$!

# Port forward for Grafana
echo -e "${YELLOW}Starting port-forward for Grafana on port 3001 (mapped from 80)...${NC}"
kubectl port-forward -n "$PROMETHEUS_NAMESPACE" svc/prometheus-grafana 3001:80 &>/dev/null &
GRAFANA_PID=$!

sleep 5

# Get Grafana admin password
GRAFANA_PASSWORD=$(kubectl get secret -n "$PROMETHEUS_NAMESPACE" prometheus-grafana -o jsonpath="{.data.admin-password}" 2>/dev/null | base64 --decode)

echo -e "\n${GREEN}========================================${NC}"
echo -e "${GREEN}  Deployment Complete!${NC}"
echo -e "${GREEN}========================================${NC}\n"

echo -e "${BLUE}Application Endpoints:${NC}"
echo -e "  ${GREEN}Metrics App:${NC}     http://localhost:3000"
echo -e "  ${GREEN}Metrics Endpoint:${NC} http://localhost:3000/metrics"
echo -e "\n${BLUE}Monitoring Endpoints:${NC}"
echo -e "  ${GREEN}Prometheus:${NC}       http://localhost:9090"
echo -e "  ${GREEN}Grafana:${NC}          http://localhost:3001"

if [ -n "$GRAFANA_PASSWORD" ]; then
    echo -e "\n${BLUE}Grafana Login Credentials:${NC}"
    echo -e "  ${GREEN}Username:${NC} admin"
    echo -e "  ${GREEN}Password:${NC} $GRAFANA_PASSWORD"
fi

echo -e "\n${YELLOW}Port Forward PIDs:${NC}"
echo -e "  App: $APP_PID | Prometheus: $PROM_PID | Grafana: $GRAFANA_PID"

echo -e "\n${BLUE}Useful Commands:${NC}"
echo -e "  ${GREEN}Generate traffic:${NC}"
echo -e "    for i in {1..10}; do curl http://localhost:3000; done"
echo -e "\n  ${GREEN}View logs:${NC}"
echo -e "    kubectl logs -l app=metrics-app -f"
echo -e "\n  ${GREEN}Stop port forwarding:${NC}"
echo -e "    kill $APP_PID $PROM_PID $GRAFANA_PID"
echo -e "\n  ${GREEN}Clean up deployment:${NC}"
echo -e "    kubectl delete -f metrics-app.yaml"
echo -e "    kubectl delete -f metrics-app-servicemonitor.yaml"
echo -e "    helm uninstall prometheus -n $PROMETHEUS_NAMESPACE"

echo -e "\n${YELLOW}Press Ctrl+C to stop port forwarding and exit${NC}"
echo -e "${YELLOW}Port forwarding is running in the background...${NC}\n"

# Wait for user interrupt
trap "echo -e '\n${YELLOW}Stopping port forwarding...${NC}'; kill $APP_PID $PROM_PID $GRAFANA_PID 2>/dev/null; echo -e '${GREEN}Done!${NC}'; exit 0" INT TERM

# Keep script running
wait
