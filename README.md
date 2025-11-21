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

## Troubleshooting

### Pods not starting
```bash
kubectl logs -l app=metrics-app
kubectl describe pod -l app=metrics-app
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
