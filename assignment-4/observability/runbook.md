# Observability Runbook - Prometheus & Grafana

## Overview
This document describes the monitoring and observability stack for the DevOps Assignment 4 CI/CD pipeline.

## Services

### Prometheus
- **Port:** 9090
- **URL:** http://localhost:9090
- **Purpose:** Metrics collection and time-series database

### Grafana
- **Port:** 3000
- **URL:** http://localhost:3000
- **Default Credentials:** admin / admin123
- **Purpose:** Visualization and dashboarding

## Starting the Stack

```bash
cd assignment-4/observability
docker-compose up -d
```

## Accessing Services

### Prometheus UI
1. Navigate to http://localhost:9090
2. Go to Status > Targets to see scrape targets
3. Use the Graph tab to query metrics

### Grafana UI
1. Navigate to http://localhost:3000
2. Login with admin/admin123
3. Add data source: Prometheus at http://prometheus:9090
4. Import dashboards or create custom ones

## Key Metrics to Monitor

### Jenkins Metrics
- `jenkins_builds_last_build_result` - Last build result (0=success, 1=failure)
- `jenkins_builds_last_build_duration_milliseconds` - Last build duration
- `jenkins_builds_total` - Total number of builds
- `jenkins_executors_free` - Free executor slots
- `jenkins_executors_in_use` - Executors in use

### System Metrics
- `node_cpu_seconds_total` - CPU usage
- `node_memory_MemAvailable_bytes` - Available memory
- `node_filesystem_avail_bytes` - Disk space available
- `node_network_receive_bytes_total` - Network receive

## Creating a Custom Dashboard

1. In Grafana, click "Create" > "Dashboard"
2. Add panels with queries like:
   ```
   jenkins_builds_last_build_result{job="jenkins"}
   jenkins_builds_last_build_duration_milliseconds{job="jenkins"}
   rate(jenkins_builds_total[5m])
   ```
3. Save the dashboard
4. Export as JSON and commit to `grafana-dashboard.json`

## Troubleshooting

### Prometheus can't scrape target
- Check target URL is accessible from Prometheus container
- Verify firewall rules allow traffic
- Check container logs: `docker logs prometheus`

### Grafana can't connect to Prometheus
- Use `http://prometheus:9090` (internal Docker network)
- Not `http://localhost:9090` from Grafana container
- Check network connectivity: `docker exec grafana ping prometheus`

### Metrics not appearing
- Wait 1-2 minutes for first scrape
- Check Prometheus Targets page for scrape status
- Increase `scrape_interval` if timeout errors

## Stopping the Stack

```bash
cd assignment-4/observability
docker-compose down

# With volume cleanup:
docker-compose down -v
```

## References
- [Prometheus Documentation](https://prometheus.io/docs/)
- [Grafana Documentation](https://grafana.com/docs/grafana/latest/)
- [Jenkins Prometheus Plugin](https://plugins.jenkins.io/prometheus/)
