# System Architecture

## Overview

The Dexcom Grafana Dashboard is a three-tier application that continuously fetches glucose readings from the Dexcom Share API and visualizes them in a comprehensive Grafana dashboard.

```
┌─────────────────────────────────────────────────────────────────┐
│                      Dexcom Share API                           │
│                  (Real-time CGM readings)                       │
└────────────────────────┬────────────────────────────────────────┘
                         │
                         ▼
┌─────────────────────────────────────────────────────────────────┐
│                 Dexcom Collector Service                         │
│              (Python + pydexcom library)                         │
│   - Polls Dexcom Share API every 5 minutes (configurable)       │
│   - Parses glucose readings and trend arrows                    │
│   - Maintains state for last successful fetch                   │
│   - Handles authentication and errors gracefully                │
└────────────────────────┬────────────────────────────────────────┘
                         │
                         ▼
┌─────────────────────────────────────────────────────────────────┐
│                InfluxDB Time-Series Database                     │
│                    (Port 8086)                                  │
│   - Stores glucose measurements with timestamps                 │
│   - Measurement: "dexcom"                                       │
│   - Fields: glucose_value, trend_arrow                          │
│   - Retention policies for data lifecycle management            │
└────────────────────────┬────────────────────────────────────────┘
                         │
                         ▼
┌─────────────────────────────────────────────────────────────────┐
│                 Grafana Dashboard (Port 3000)                    │
│   - Real-time glucose trend visualization                       │
│   - Time in range distribution pie chart                        │
│   - Automatic provisioning via YAML configs                     │
│   - Dynamic filtering and date range selection                  │
└─────────────────────────────────────────────────────────────────┘
```

## Components

### 1. Dexcom Collector (`collector-configs/collector.py`)

**Responsibilities:**
- Authenticates with Dexcom Share API using pydexcom library
- Fetches current glucose reading every 5 minutes (configurable)
- Parses API response and extracts glucose value and trend arrow
- Writes data points to InfluxDB with proper timestamp and tags
- Maintains state to track last successful fetch
- Logs all operations with structured logging

**Configuration:**
- Environment variables: `DEXCOM_USERNAME`, `DEXCOM_PASSWORD`
- InfluxDB connection: `INFLUXDB_HOST`, `INFLUXDB_PORT`, `INFLUXDB_DATABASE`
- Collection interval: `COLLECTOR_INTERVAL` (default: 300 seconds)

**Data Model:**
```
Measurement: dexcom
Time: ISO 8601 timestamp from API
Tags:
  - source: "dexcom_share"
Fields:
  - glucose_value: float (mg/dL)
  - trend_arrow: string (NONE, DOUBLE_UP, SINGLE_UP, FORTY_FIVE_UP, FLAT, FORTY_FIVE_DOWN, SINGLE_DOWN, DOUBLE_DOWN)
```

### 2. InfluxDB Time-Series Database

**Responsibilities:**
- Stores all glucose readings with high precision timestamps
- Provides efficient time-range queries for dashboard visualization
- Manages data retention policies
- Serves as the source of truth for glucose data

**Configuration:**
- Version: 1.8 (Alpine Linux)
- Port: 8086 (HTTP API)
- Database: `dexcom`
- Data retention: Configurable (default: infinite)

**Queries Used:**
- Range-based aggregation (glucose value ranges)
- Time-based grouping (hourly, daily trends)
- Continuous downsampling for historical data

### 3. Grafana Dashboard

**Responsibilities:**
- Provides user-friendly visualization of glucose data
- Displays real-time and historical trends
- Shows time-in-range distribution for compliance with clinical targets
- Allows interactive filtering and date range selection

**Key Panels:**
1. **Current Glucose Reading** - Latest value with trend arrow
2. **Glucose Trend Chart** - 24-hour line chart showing glucose pattern
3. **Statistics** - Min, Max, Average, Std Dev for selected period
4. **Time in Range Distribution** - Pie chart showing percentage of readings in each range:
   - Very Low (< 70 mg/dL)
   - Low (70-110 mg/dL)
   - In Range (110-180 mg/dL)
   - High (180-250 mg/dL)
   - Very High (> 250 mg/dL)

## Data Flow

### Real-Time Collection

```
1. Dexcom Collector wakes up (every 5 min)
2. Call: dexcom.get_current_glucose() via pydexcom
3. Parse response: {Value: 145, DateTime: "2024-01-15T14:30:45.000Z", Trend: "FLAT"}
4. Format as InfluxDB point with measurement, time, tags, fields
5. Write to InfluxDB: client.write_points([point])
6. Log success/failure
7. Save state with last_fetched timestamp
8. Sleep 300 seconds
```

### Query Flow

```
1. User opens Grafana dashboard
2. Dashboard loads with date range (default: last 24 hours)
3. Each panel executes InfluxQL query against InfluxDB
4. InfluxDB aggregates data by glucose ranges
5. Grafana receives result set and applies transformations
6. Transformation: reduce → merge → rowsToFields
7. Pie chart renders with calculated percentages
8. User can interact: change date range, zoom, hover for details
```

## Deployment Models

### Docker Compose (Recommended for Initial Setup)

**Advantages:**
- Single command deployment: `docker-compose up -d`
- Automatic container orchestration
- Volume-based persistence
- Easy environment variable management
- Built-in networking between services
- Health checks with automatic restart

**File: `docker-compose.yml`**
```
Services:
- influxdb:1.8-alpine
- grafana/grafana:12.4.2
- dexcom-collector (built from Dockerfile.collector)

Networks: dexcom-network (bridge)
Volumes: influxdb_data, grafana_data, collector_data
```

### Bare Metal (Linux)

**Advantages:**
- Full system control
- Lower overhead for production servers
- Native systemd integration
- Easier debugging and monitoring
- Can leverage existing infrastructure

**Components:**
- InfluxDB installed via package manager
- Grafana installed via package manager
- Python collector as systemd service
- Manual provisioning configuration

## Security Considerations

### Credentials Management

- **Dexcom Credentials**: Passed via environment variables only, never hardcoded
- **InfluxDB**: In development, auth disabled; enable `INFLUXDB_HTTP_AUTH_ENABLED=true` in production
- **Grafana Admin**: Default password should be changed immediately in production

### Network Security

- Services communicate over Docker network (isolated from host)
- Grafana and InfluxDB ports exposed to host only
- Collector has no exposed ports (internal only)
- HTTPS/TLS recommended for production deployment

### Data Privacy

- Glucose readings are personal health data
- Ensure dashboard is not publicly accessible without authentication
- Consider encrypting storage at rest for HIPAA compliance
- Implement backup and retention policies appropriate for your jurisdiction

## Monitoring and Maintenance

### Health Checks

All services include health checks:
- **InfluxDB**: `/ping` endpoint (HTTP 204)
- **Grafana**: `/api/health` endpoint (HTTP 200)
- **Collector**: Monitors logs for errors

### Logging

- **Docker**: `json-file` driver with 10MB max size, 3 files rotation
- **Systemd**: Journal accessible via `journalctl -u dexcom-collector`
- **Application**: Structured logs with timestamps and log levels

### Troubleshooting

Common issues and solutions documented in `docs/troubleshooting.md`

## Performance Characteristics

- **Collection frequency**: Every 5 minutes (300 seconds) by default
- **API response time**: Typically < 1 second
- **InfluxDB write latency**: < 100ms
- **Dashboard load time**: Typically < 2 seconds (with proper indices)
- **Storage per reading**: ~200 bytes
- **Monthly storage**: ~8.6 MB (for 1 reading every 5 minutes)

## Future Enhancements

Potential improvements:
- Dexcom Share API v3 support when available
- Export to standard formats (CSV, PDF reports)
- Mobile-friendly dashboard responsive design
- Alert integrations (email, SMS, webhooks)
- Multi-user support with role-based access
- Predictive glucose alerts
- A1C estimation from readings
- Integration with other CGM providers
