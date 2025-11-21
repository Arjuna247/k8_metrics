const express = require('express');
const client = require('prom-client');

const app = express();
const register = new client.Registry();

// Default metrics (CPU, memory usage of the app)
client.collectDefaultMetrics({ register });

// Custom counter
const requestCount = new client.Counter({
  name: 'sample_app_requests_total',
  help: 'Total number of requests received',
});

register.registerMetric(requestCount);

app.get('/', (req, res) => {
  requestCount.inc();
  res.send("Hello from metrics app!");
});

// Prometheus metrics endpoint
app.get('/metrics', async (req, res) => {
  res.set('Content-Type', register.contentType);
  res.send(await register.metrics());
});

app.listen(3000, () => console.log("App running on port 3000"));