# Quick Reference Guide

## Docker Commands

### Start/Stop Services
```bash
# Start all services
docker-compose up -d

# Stop all services
docker-compose down

# Stop but keep data
docker-compose down -v  # Remove volumes too (warning: deletes data!)

# Restart services
docker-compose restart

# View running services
docker-compose ps
```

### View Logs
```bash
# All services
docker-compose logs

# Follow live logs
docker-compose logs -f

# Specific service (collector)
docker-compose logs -f dexcom-collector

# Last 20 lines
docker-compose logs --tail=20
```

### Configuration
```bash
# Edit environment variables
nano .env

# Rebuild images (after code changes)
docker-compose build --no-cache

# Pull latest images
docker-compose pull

# Execute command in container
docker-compose exec dexcom-collector python3 collector.py
```

### Data Management
```bash
# Backup InfluxDB data
docker-compose exec influxdb influx backup -database dexcom /backup

# Access InfluxDB CLI
docker-compose exec influxdb influx

# Inside influx CLI:
# > USE dexcom
# > SELECT * FROM dexcom LIMIT 10
# > SHOW MEASUREMENTS
# > SHOW RETENTION POLICIES
```

## Bare Metal Commands

### Service Management
```bash
# Start service
sudo systemctl start dexcom-collector

# Stop service
sudo systemctl stop dexcom-collector

# Restart service
sudo systemctl restart dexcom-collector

# Check status
sudo systemctl status dexcom-collector

# View logs
sudo journalctl -u dexcom-collector -f

# View last 50 lines
sudo journalctl -u dexcom-collector -n 50

# Enable at startup
sudo systemctl enable dexcom-collector

# Disable from startup
sudo systemctl disable dexcom-collector
```

### Configuration
```bash
# Edit environment file
sudo nano /etc/default/dexcom-collector
# or: sudo nano /etc/sysconfig/dexcom-collector

# After editing:
sudo systemctl restart dexcom-collector

# View service file
sudo cat /etc/systemd/system/dexcom-collector.service

# Edit service file
sudo systemctl edit dexcom-collector
# Then reload:
sudo systemctl daemon-reload
```

### InfluxDB Commands
```bash
# Access InfluxDB CLI
influx

# Inside influx CLI:
# > SHOW DATABASES
# > USE dexcom
# > SELECT COUNT(*) FROM dexcom
# > SHOW RETENTION POLICIES
# > SELECT * FROM dexcom LIMIT 10

# View InfluxDB status
systemctl status influxdb

# InfluxDB logs
journalctl -u influxdb -f
```

### Grafana Commands
```bash
# View status
systemctl status grafana-server

# View logs
journalctl -u grafana-server -f

# Grafana data directory
ls -la /var/lib/grafana/

# Configuration file
cat /etc/grafana/grafana.ini
```

## Grafana Web Interface

### Access
```
URL: http://localhost:3000
Username: admin
Password: (from .env or setup script)
```

### Common Tasks
1. **Change Admin Password**
   - Click profile icon (top right)
   - "Change password"

2. **Access Dashboard**
   - Home → Dashboards
   - Select "Dexcom"

3. **Edit Dashboard**
   - Click dashboard dropdown
   - "Edit"
   - Modify panels
   - Save

4. **View Data Source**
   - Configuration → Data Sources
   - Click "influxdb-dexcom"
   - "Test" button to verify

5. **Create Alert**
   - Edit panel → Alert tab
   - Click "Create Alert"
   - Set condition and notification

## Troubleshooting Quick Commands

### Check Data is Being Written
```bash
# Docker
docker-compose exec influxdb influx -database dexcom -execute "SELECT COUNT(*) FROM dexcom"

# Bare metal
influx -database dexcom -execute "SELECT COUNT(*) FROM dexcom"
```

### Check Collector is Running
```bash
# Docker
docker-compose ps | grep dexcom-collector

# Bare metal
systemctl is-active dexcom-collector
```

### View Recent Data
```bash
# Docker
docker-compose exec influxdb influx -database dexcom -execute "SELECT * FROM dexcom LIMIT 5"

# Bare metal
influx -database dexcom -execute "SELECT * FROM dexcom LIMIT 5"
```

### Test Dexcom Credentials
```bash
python3 << 'EOF'
from pydexcom import Dexcom
dexcom = Dexcom("your@email.com", "password", use_us=True)
reading = dexcom.get_current_glucose()
print(f"Glucose: {reading['Value']} mg/dL")
EOF
```

### View Collector Logs
```bash
# Docker - last 30 lines
docker-compose logs --tail=30 dexcom-collector

# Bare metal - live
sudo journalctl -u dexcom-collector -f

# Bare metal - last 100 lines
sudo journalctl -u dexcom-collector -n 100
```

### Check InfluxDB Connection
```bash
# Docker
docker-compose exec dexcom-collector curl -v http://influxdb:8086/ping

# Bare metal
curl -v http://localhost:8086/ping
```

### Check Grafana Connection
```bash
# Docker
docker-compose exec dexcom-collector curl -v http://grafana:3000/api/health

# Bare metal
curl -v http://localhost:3000/api/health
```

## Common Issues & Quick Fixes

| Issue | Solution |
|-------|----------|
| "No data in dashboard" | Wait 5-10 minutes, check logs, verify credentials |
| "Can't connect to InfluxDB" | Check if services running: `docker-compose ps` |
| "Grafana won't start" | Check port 3000 not in use: `lsof -i :3000` |
| "High disk usage" | Check InfluxDB retention: `influx -database dexcom -execute "SHOW RETENTION POLICIES"` |
| "Dashboard not loading" | Refresh browser (F5), check datasource connection |
| "Collector keeps restarting" | Check credentials, view logs: `docker-compose logs dexcom-collector` |

## Configuration Changes

### Change Collection Interval
```bash
# Docker
nano .env  # Change COLLECTOR_INTERVAL
docker-compose restart dexcom-collector

# Bare metal
sudo nano /etc/default/dexcom-collector  # Change COLLECTOR_INTERVAL
sudo systemctl restart dexcom-collector
```

### Change Data Retention
```bash
# Docker/Bare metal
influx -database dexcom

# Inside influx:
ALTER RETENTION POLICY "autogen" ON "dexcom" DURATION 90d
# or
ALTER RETENTION POLICY "30days" ON "dexcom" DURATION 30d
```

### Change Grafana Password
```bash
# Web UI:
# 1. Login as admin
# 2. Profile icon → Change password
# 3. Enter new password
```

### Change InfluxDB Password
```bash
# Docker: Edit docker-compose.yml
# Bare metal: Configure in /etc/influxdb/influxdb.conf
# Then restart services
```

## File Locations

### Docker
- Environment: `./.env`
- Data: `./influxdb_data/` and `./grafana_data/`
- Collector state: `./collector_data/`
- Logs: `docker-compose logs`

### Bare Metal (Ubuntu/Debian)
- Collector config: `/etc/default/dexcom-collector`
- Collector service: `/etc/systemd/system/dexcom-collector.service`
- InfluxDB data: `/var/lib/influxdb/`
- Grafana data: `/var/lib/grafana/`
- Grafana config: `/etc/grafana/grafana.ini`
- InfluxDB config: `/etc/influxdb/influxdb.conf`
- Systemd logs: `journalctl`

### Bare Metal (CentOS/RHEL)
- Collector config: `/etc/sysconfig/dexcom-collector`
- InfluxDB data: `/var/lib/influxdb/`
- Grafana data: `/var/lib/grafana/`

## Useful URLs

| Service | URL | Default Login |
|---------|-----|----------------|
| Grafana | http://localhost:3000 | admin/admin |
| InfluxDB API | http://localhost:8086 | None (if auth disabled) |
| InfluxDB CLI | `influx` command | N/A |

## Performance Monitoring

```bash
# Docker - resource usage
docker-compose stats

# Bare metal - system resources
top -u dexcom          # Collector process
top -u grafana         # Grafana process
top -u influxdb        # InfluxDB process

# InfluxDB stats
influx -execute "SHOW STATS"

# View InfluxDB disk usage
du -sh /var/lib/influxdb/
```

## Backup Commands

```bash
# Docker - backup InfluxDB
docker-compose exec influxdb influx backup -database dexcom ./backup

# Bare metal - backup InfluxDB
influx backup -database dexcom /tmp/dexcom-backup

# Docker - backup Grafana
docker cp dexcom-grafana:/var/lib/grafana ./grafana-backup

# Bare metal - backup Grafana
cp -r /var/lib/grafana ./grafana-backup

# Restore InfluxDB
docker-compose exec influxdb influx restore ./backup  # Docker
influx restore /tmp/dexcom-backup  # Bare metal
```

## Reset/Cleanup

```bash
# Docker - WARNING: Deletes all data!
docker-compose down -v
docker volume rm dexcom-grafana-dashboard_*

# Docker - Start fresh
docker-compose up -d

# Bare metal - Stop all services
sudo systemctl stop influxdb grafana-server dexcom-collector

# Bare metal - Reset InfluxDB (WARNING: Deletes data!)
sudo systemctl stop influxdb
sudo rm -rf /var/lib/influxdb/*
sudo systemctl start influxdb
sudo bash scripts/setup-influxdb.sh

# Bare metal - Reset Grafana (WARNING: Deletes data!)
sudo systemctl stop grafana-server
sudo rm -rf /var/lib/grafana/*
sudo systemctl start grafana-server
```

## Getting Help

1. **Check Logs First**
   - Docker: `docker-compose logs -f`
   - Bare metal: `journalctl -u dexcom-collector -f`

2. **Read Documentation**
   - [Troubleshooting](docs/troubleshooting.md)
   - [Customization](docs/customization.md)
   - [Architecture](ARCHITECTURE.md)

3. **Search Issues**
   - GitHub Issues

4. **Ask for Help**
   - GitHub Discussions
   - Include: OS, deployment type, error messages, relevant logs
