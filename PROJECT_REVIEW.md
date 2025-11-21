# Project Review: Kubernetes Metrics Application

## 4-Member Presentation Guide

---

## **Member 1: Project Overview & Application Code**
**Duration: ~3-4 minutes**

### Topics to Cover:

#### Project Introduction
- **Purpose:** Node.js metrics application for Kubernetes monitoring
- **Tech Stack:** Express.js + Prometheus + Kubernetes
- **Goal:** Demonstrate cloud-native observability patterns

#### Application Code Analysis (server.js)
- **Express.js web server setup**
  - Lines 1-5: Import dependencies and create Express app with Prometheus registry

- **Prometheus client integration**
  - Line 8: `client.collectDefaultMetrics({ register })` - Automatic system metrics

- **Custom counter metric**
  - Lines 11-14: `sample_app_requests_total` counter
  - Tracks total number of requests to the application

- **Two Endpoints:**
  1. **GET /** (Lines 18-21)
     - Main application endpoint
     - Returns "Hello from metrics app!"
     - Increments request counter (Line 19)

  2. **GET /metrics** (Lines 24-27)
     - Prometheus scraping endpoint
     - Returns all collected metrics in Prometheus format
     - Sets proper content-type headers

#### Dependencies (package.json)
- **express** v4.21.2 - Web framework
- **prom-client** v15.1.3 - Prometheus client for metrics

### Key Points:
- Application exposes metrics in Prometheus format
- Tracks both system metrics (CPU, memory) and custom business metrics
- Simple, production-ready design pattern
- Port 3000 for all communication

---

## **Member 2: Containerization & Docker**
**Duration: ~3-4 minutes**

### Topics to Cover:

#### Dockerfile Analysis
```dockerfile
FROM node:18           # Base image: Node.js 18
WORKDIR /app          # Set working directory
COPY package*.json ./ # Copy package files first
RUN npm install       # Install dependencies
COPY . .              # Copy application code
EXPOSE 3000           # Document port
CMD ["node", "server.js"] # Startup command
```

#### Build Process Explanation:
1. **Line 1:** Uses official Node.js 18 image as base
2. **Line 2:** Sets `/app` as working directory
3. **Line 3:** Copies `package.json` and `package-lock.json` first
4. **Line 4:** Installs npm dependencies
5. **Line 5:** Copies rest of application code
6. **Line 6:** Exposes port 3000 (documentation only)
7. **Line 7:** Defines container startup command

#### Docker Best Practices Implemented:
- ✓ Using official Node.js image
- ✓ Proper WORKDIR setup
- ✓ Layer caching optimization (package files copied before source code)
- ✓ EXPOSE declaration for port documentation
- ✓ Explicit CMD for container startup

#### Build & Run Commands:
```bash
# Build the image
docker build -t metrics-app:1 .

# Run locally for testing
docker run -p 3000:3000 metrics-app:1

# Test the application
curl http://localhost:3000
curl http://localhost:3000/metrics
```

### Why Containerization?
- **Consistency:** Same environment in dev, test, and production
- **Portability:** Runs anywhere Docker runs
- **Isolation:** Dependencies contained within image
- **Cloud-Ready:** Required for Kubernetes deployment
- **Version Control:** Entire runtime environment is versioned

### Key Points:
- Container makes app portable and cloud-ready
- Image can be pushed to container registry for Kubernetes
- Follows container best practices with layer caching
- Single image contains all dependencies

---

## **Member 3: Kubernetes Deployment & Service**
**Duration: ~3-4 minutes**

### Topics to Cover:

#### Deployment Resource (metrics-app.yaml Lines 1-19)

```yaml
apiVersion: apps/v1
kind: Deployment
metadata:
  name: metrics-app
spec:
  replicas: 1  # Number of pod copies to run
  selector:
    matchLabels:
      app: metrics-app  # How Deployment finds its pods
  template:
    metadata:
      labels:
        app: metrics-app  # Label applied to pods
    spec:
      containers:
        - name: metrics-app
          image: metrics-app:1  # Docker image to use
          ports:
            - containerPort: 3000  # Port container listens on
```

**Deployment Responsibilities:**
- Creates and manages pod replicas
- Currently configured for 1 replica
- Ensures desired state (self-healing)
- Uses selector `app: metrics-app` for pod management
- Defines pod template with container specification

#### Service Resource (metrics-app.yaml Lines 21-35)

```yaml
apiVersion: v1
kind: Service
metadata:
  name: metrics-app-service
  labels:
    app: metrics-app
spec:
  selector:
    app: metrics-app  # Routes to pods with this label
  ports:
    - name: http  # Named port (important for Prometheus)
      port: 3000
      targetPort: 3000
  type: ClusterIP  # Internal cluster access only
```

**Service Responsibilities:**
- Provides stable endpoint for accessing pods
- Type: ClusterIP (only accessible within cluster)
- Creates internal DNS name: `metrics-app-service.default.svc.cluster.local`
- Named port "http" used by ServiceMonitor
- Load balances across all matching pods

#### Kubernetes Concepts Explained:

1. **Deployment**
   - Manages desired state of application
   - Handles scaling, updates, rollbacks
   - Self-healing (restarts failed pods)

2. **Service**
   - Stable network endpoint for ephemeral pods
   - Pods can be destroyed/recreated, Service IP stays same
   - Service discovery via DNS

3. **Labels & Selectors**
   - Labels: Key-value pairs attached to resources
   - Selectors: Query mechanism to find resources
   - Critical for connecting Deployments → Pods → Services

#### Deployment Commands:
```bash
# Apply the configuration
kubectl apply -f metrics-app.yaml

# Verify deployment
kubectl get deployments
kubectl get pods -l app=metrics-app
kubectl get services

# Check pod logs
kubectl logs -l app=metrics-app

# Test service internally (from another pod)
kubectl run -it --rm debug --image=curlimages/curl --restart=Never \
  -- curl http://metrics-app-service:3000
```

### Key Points:
- Deployment ensures desired number of pods are always running
- Service provides stable networking for ephemeral pods
- Labels are the glue connecting Kubernetes resources
- ClusterIP means internal-only access (secure by default)
- This creates a self-healing, scalable application

---

## **Member 4: Prometheus Integration & Monitoring**
**Duration: ~3-4 minutes**

### Topics to Cover:

#### ServiceMonitor Resource (metrics-app-servicemonitor.yaml)

```yaml
apiVersion: monitoring.coreos.com/v1
kind: ServiceMonitor
metadata:
  name: metrics-app-sm
  labels:
    release: prom  # CRITICAL: Must match Prometheus Helm release
spec:
  selector:
    matchLabels:
      app: metrics-app  # Finds Services with this label
  endpoints:
    - port: http  # Must match Service port name
      path: /metrics
      interval: 10s  # Scrape every 10 seconds
  namespaceSelector:
    matchNames:
      - default  # Monitor services in default namespace
```

#### What is ServiceMonitor?
- **Custom Resource Definition (CRD)** provided by Prometheus Operator
- Declarative way to configure Prometheus monitoring targets
- Bridges Kubernetes Services and Prometheus
- Implements Kubernetes-native service discovery

#### Configuration Breakdown:

1. **Critical Label (Line 6)**
   ```yaml
   release: prom
   ```
   - **MUST match** your Prometheus Helm release name
   - This is how Prometheus discovers this ServiceMonitor
   - Without correct label, Prometheus won't find it

2. **Selector (Lines 8-10)**
   ```yaml
   selector:
     matchLabels:
       app: metrics-app
   ```
   - Finds Kubernetes Services with label `app: metrics-app`
   - Connects to our Service from metrics-app.yaml

3. **Endpoints Configuration (Lines 11-14)**
   ```yaml
   endpoints:
     - port: http        # Matches named port in Service
       path: /metrics    # Endpoint to scrape
       interval: 10s     # How often to collect metrics
   ```
   - Port name "http" must match Service port name
   - Path points to our metrics endpoint
   - 10-second interval balances freshness vs load

4. **Namespace Selector (Lines 15-17)**
   ```yaml
   namespaceSelector:
     matchNames:
       - default
   ```
   - Limits monitoring to specific namespaces
   - Currently monitors "default" namespace only

#### Complete Monitoring Flow:

```
┌─────────────────────────────────────────────────────┐
│ 1. Application exposes metrics at /metrics          │
│    (server.js GET /metrics endpoint)                │
└─────────────────┬───────────────────────────────────┘
                  │
┌─────────────────▼───────────────────────────────────┐
│ 2. Service provides stable endpoint                 │
│    (metrics-app-service on port 3000)               │
└─────────────────┬───────────────────────────────────┘
                  │
┌─────────────────▼───────────────────────────────────┐
│ 3. ServiceMonitor defines scraping config           │
│    (scrape /metrics every 10s)                      │
└─────────────────┬───────────────────────────────────┘
                  │
┌─────────────────▼───────────────────────────────────┐
│ 4. Prometheus discovers ServiceMonitor              │
│    (via release: prom label match)                  │
└─────────────────┬───────────────────────────────────┘
                  │
┌─────────────────▼───────────────────────────────────┐
│ 5. Prometheus scrapes metrics every 10 seconds      │
│    (HTTP GET to service endpoint)                   │
└─────────────────┬───────────────────────────────────┘
                  │
┌─────────────────▼───────────────────────────────────┐
│ 6. Metrics stored in time-series database           │
│    (Prometheus TSDB)                                │
└─────────────────┬───────────────────────────────────┘
                  │
┌─────────────────▼───────────────────────────────────┐
│ 7. Available for querying, alerting, visualization  │
│    (Grafana, PromQL queries, Alert Manager)         │
└─────────────────────────────────────────────────────┘
```

#### Metrics Available:

**Default Metrics (from prom-client):**
- `process_cpu_user_seconds_total` - CPU usage
- `process_resident_memory_bytes` - Memory usage
- `nodejs_eventloop_lag_seconds` - Event loop performance
- `nodejs_active_handles_total` - Active Node.js handles
- `nodejs_heap_size_total_bytes` - Heap memory
- And many more...

**Custom Metrics:**
- `sample_app_requests_total` - Total requests to root endpoint
  - Type: Counter (always increases)
  - Increments on each GET / request

#### Deployment Commands:
```bash
# Apply ServiceMonitor
kubectl apply -f metrics-app-servicemonitor.yaml

# Verify ServiceMonitor created
kubectl get servicemonitor

# Check if Prometheus picked it up
kubectl get servicemonitor metrics-app-sm -o yaml

# Access Prometheus UI (if port-forwarded)
# Search for: sample_app_requests_total
```

#### Why This Monitoring Pattern?

- **Pull-based:** Prometheus scrapes metrics (industry best practice)
- **Service Discovery:** Automatic target discovery via Kubernetes API
- **Declarative:** Configuration as code (GitOps ready)
- **Scalable:** Works with 1 or 1000 pods automatically
- **Cloud-Native:** Kubernetes-native monitoring approach

### Key Points:
- ServiceMonitor is the bridge between Kubernetes and Prometheus
- Label matching is critical at every level
- Pull-based monitoring is more reliable than push-based
- Enables complete observability for production systems
- Foundation for alerting, dashboards, and SRE practices

---

## Project Architecture Summary

### Complete Flow Diagram:

```
Developer → Code (server.js)
              ↓
           Dockerfile
              ↓
         Docker Image (metrics-app:1)
              ↓
    Kubernetes Deployment (creates pods)
              ↓
    Kubernetes Service (stable endpoint)
              ↓
      ServiceMonitor (tells Prometheus what to scrape)
              ↓
        Prometheus (collects & stores metrics)
              ↓
       Grafana/Alerts (visualization & monitoring)
```

### Technology Stack:

| Layer | Technology | Purpose |
|-------|-----------|---------|
| Application | Node.js + Express | Web server |
| Metrics | prom-client | Prometheus metrics library |
| Containerization | Docker | Package application |
| Orchestration | Kubernetes | Deploy & manage containers |
| Monitoring | Prometheus + ServiceMonitor | Collect & store metrics |
| Service Discovery | Kubernetes Labels | Connect components |

### Key Design Patterns:

1. **12-Factor App**
   - Port binding (EXPOSE 3000)
   - Stateless processes
   - Config via environment
   - Logs to stdout

2. **Observability**
   - Metrics exposure at /metrics
   - Prometheus integration
   - Custom + default metrics

3. **Cloud-Native**
   - Containerized
   - Declarative configuration
   - Self-healing via Kubernetes
   - Horizontal scalability ready

4. **Infrastructure as Code**
   - All configs in YAML
   - Version controlled
   - Reproducible deployments

---

## Demo Commands (Optional)

### Complete Deployment Walkthrough:

```bash
# 1. Build Docker image (Member 2)
docker build -t metrics-app:1 .

# 2. Load image to Kubernetes (if using kind/minikube)
kind load docker-image metrics-app:1

# 3. Deploy application (Member 3)
kubectl apply -f metrics-app.yaml

# 4. Verify deployment
kubectl get pods -l app=metrics-app
kubectl get svc metrics-app-service

# 5. Deploy ServiceMonitor (Member 4)
kubectl apply -f metrics-app-servicemonitor.yaml

# 6. Verify ServiceMonitor
kubectl get servicemonitor

# 7. Test metrics endpoint
kubectl port-forward svc/metrics-app-service 3000:3000
# In another terminal:
curl http://localhost:3000
curl http://localhost:3000/metrics

# 8. Check Prometheus targets (if Prometheus deployed)
kubectl port-forward -n monitoring svc/prometheus-operated 9090:9090
# Visit: http://localhost:9090/targets
# Look for: serviceMonitor/default/metrics-app-sm/0
```

---

## Presentation Tips

### For Each Member:

**Member 1:**
- Start with the big picture (what problem are we solving?)
- Show actual code snippets
- Explain the two endpoints clearly
- Emphasize how easy prom-client makes metrics

**Member 2:**
- Explain why containerization matters
- Walk through Dockerfile line by line
- Mention layer caching as optimization
- Show quick build demo if possible

**Member 3:**
- Draw the connection: Deployment → Pods → Service
- Emphasize labels as the "glue"
- Explain why we need both Deployment AND Service
- Mention scalability (can change replicas)

**Member 4:**
- This is the "wow" moment - show complete monitoring integration
- Walk through the monitoring flow diagram
- Explain pull-based vs push-based
- Show actual metrics output if possible

### Common Questions to Prepare For:

1. **Why Prometheus instead of other monitoring tools?**
   - Industry standard for Kubernetes
   - Pull-based is more reliable
   - Powerful query language (PromQL)
   - Native Kubernetes integration

2. **What happens if a pod crashes?**
   - Deployment controller restarts it automatically
   - Service continues routing to healthy pods
   - Prometheus continues scraping (may show gaps)

3. **How do you scale this application?**
   - Change `replicas: 1` to `replicas: 3` in Deployment
   - Service automatically load balances
   - Prometheus scrapes all pods automatically

4. **Is this production-ready?**
   - Core pattern: Yes
   - Would add: Resource limits, health checks, multiple replicas, ingress, persistent storage for Prometheus, proper image registry

5. **What metrics are most important?**
   - Default: Memory, CPU (for autoscaling)
   - Custom: Request counts, error rates, latency percentiles
   - RED method: Rate, Errors, Duration

---

## Conclusion

This project demonstrates:
- ✓ Modern application development (Node.js + Express)
- ✓ Containerization best practices (Docker)
- ✓ Cloud-native deployment (Kubernetes)
- ✓ Production observability (Prometheus)
- ✓ Infrastructure as Code (declarative YAML)
- ✓ Service discovery and networking (Kubernetes Services)
- ✓ Automated monitoring (ServiceMonitor)

**Result:** A complete, observable, production-ready microservice pattern for Kubernetes environments.
