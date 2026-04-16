# Troubleshooting Guide

This guide covers common issues and their solutions.

## Docker Deployment Issues

### Container fails to start

**Symptoms:**
- `docker-compose up` shows errors
- Containers keep restarting

**Solutions:**

1. **Check logs:**
   ```bash
   docker-compose logs influxdb
   docker-compose logs grafana
   docker-compose logs dexcom-collector
   ```

2. **Verify .env file exists:**
   ```bash
   ls -la .env
   # Should show the .env file
   ```

3. **Check for port conflicts:**
   ```bash
   # InfluxDB needs port 8086
   lsof -i :8086
   
   # Grafana needs port 3000
   lsof -i :3000
   ```

4. **Verify Docker daemon is running:**
   ```bash
   docker ps
   # Should list running containers
   ```

### Services can't communicate

**Symptoms:**
- Grafana shows "InfluxDB connection failed"
- Collector can't write to InfluxDB

**Solutions:**

1. **Verify network was created:**
   ```bash
   docker network ls | grep dexcom
   ```

2. **Check container connectivity:**
   ```bash
   # Test from grafana to influxdb
   docker-compose exec grafana curl -v http://influxdb:8086/ping
   
   # Test from collector to influxdb
   docker-compose exec dexcom-collector curl -v http://influxdb:8086/ping
   ```

3. **Check DNS resolution:**
   ```bash
   docker-compose exec dexcom-collector getent hosts influxdb
   ```

### Collector not writing data

**Symptoms:**
- No glucose readings appear in Grafana
- Collector logs show errors

**Solutions:**

1. **Check collector logs:**
   ```bash
   docker-compose logs -f dexcom-collector
   ```

2. **Verify credentials:**
   - Confirm `.env` has correct `DEXCOM_USERNAME` and `DEXCOM_PASSWORD`
   - Check Dexcom app to ensure Share is enabled
   - Test credentials with the test script from `docs/dexcom-api-setup.md`

3. **Verify InfluxDB database exists:**
   ```bash
   # Access InfluxDB CLI
   docker-compose exec influxdb influx
   
   # Inside influx CLI:
   > show databases
   > use dexcom
   > show measurements
   ```

4. **Check for authentication errors:**
   ```bash
   # If InfluxDB auth is enabled, verify credentials
   docker-compose exec influxdb influx -username admin -password changeme
   ```

## Grafana Dashboard Issues

### Dashboard not loading

**Symptoms:**
- Blank dashboard
- "No data" on all panels

**Solutions:**

1. **Verify datasource connection:**
   - Grafana UI → Configuration → Data Sources
   - Click "influxdb-dexcom"
   - Click "Test" button
   - Should show "Data source is working"

2. **Check for data in InfluxDB:**
   ```bash
   docker-compose exec influxdb influx
   > use dexcom
   > SELECT * FROM dexcom LIMIT 10
   # Should return recent readings
   ```

3. **Verify dashboard provisioning:**
   - Check that `dexcom-dashboard.json` exists
   - Verify path in `docker-compose.yml` volumes section
   - Restart Grafana: `docker-compose restart grafana`

### Panels showing "No Data"

**Symptoms:**
- Individual panels are empty
- Error message in panel

**Solutions:**

1. **Check panel query:**
   - Click on panel → Edit
   - Verify query syntax for your InfluxDB version
   - Click "Run Query" button
   - Should show results in table below

2. **Verify time range:**
   - Click time picker in top right
   - Ensure range includes data points
   - Try "Last 24 hours" first
   - Check that data exists in this range

3. **Check InfluxDB retention policy:**
   ```bash
   docker-compose exec influxdb influx
   > use dexcom
   > show retention policies
   ```

### Dashboard panels overlap or display incorrectly

**Symptoms:**
- Text overlapping in panels
- Charts appearing cut off
- Labels unreadable

**Solutions:**

1. **Refresh dashboard:**
   - Press F5 or Cmd+R
   - Click refresh icon in top right

2. **Zoom to fit:**
   - Use browser zoom controls (Ctrl+0 / Cmd+0)
   - Or adjust Grafana panel size

3. **Edit panel layout:**
   - Click gear icon → Edit
   - Resize panel grid
   - Check field display options

## Data Not Appearing in Dashboard

### No glucose readings yet

**Symptoms:**
- Charts are empty
- Pie chart shows no data

**Timeline:**
- Readings appear 5-10 minutes after service starts (default collection interval)
- Dashboard may need refresh (F5)

**Verification:**

1. **Check collector is running:**
   ```bash
   docker-compose ps
   # dexcom-collector should be "Up"
   ```

2. **Monitor collector logs:**
   ```bash
   docker-compose logs -f dexcom-collector
   # Should show "Wrote glucose reading" messages every 5 minutes
   ```

3. **Check data written to InfluxDB:**
   ```bash
   docker-compose exec influxdb influx
   > use dexcom
   > SELECT COUNT(*) FROM dexcom
   # Should increase every 5 minutes
   ```

### Old data disappeared

**Possible causes:**
- Retention policy expired data
- InfluxDB database was cleared
- Wrong database being queried

**Solutions:**

1. **Check retention policies:**
   ```bash
   docker-compose exec influxdb influx
   > use dexcom
   > show retention policies
   ```

2. **Verify you're querying correct database:**
   - In Grafana panel edit, check datasource
   - Verify database name in datasource config

3. **Create longer retention policy:**
   ```bash
   docker-compose exec influxdb influx
   > use dexcom
   > ALTER RETENTION POLICY "autogen" ON "dexcom" DURATION 365d REPLICATION 1
   ```

## InfluxDB Issues

### InfluxDB won't start

**Symptoms:**
- Container keeps exiting
- Error in logs about corrupted data

**Solutions:**

1. **Check disk space:**
   ```bash
   df -h
   # Need at least 1GB free space
   ```

2. **Verify volume permissions:**
   ```bash
   ls -la influxdb_data/
   # Should be writable by docker
   ```

3. **Reset InfluxDB (warning: deletes data):**
   ```bash
   # Stop containers
   docker-compose down
   
   # Remove volume
   docker volume rm dexcom-grafana-dashboard_influxdb_data
   
   # Restart
   docker-compose up -d
   ```

### High disk usage

**Symptoms:**
- Disk fills up quickly
- `df -h` shows influxdb_data using GB of space

**Solutions:**

1. **Check retention policy:**
   ```bash
   docker-compose exec influxdb influx
   > use dexcom
   > show retention policies
   > show continuous queries
   ```

2. **Implement retention policy:**
   ```bash
   > CREATE RETENTION POLICY "30days" ON "dexcom" DURATION 30d REPLICATION 1
   > ALTER RETENTION POLICY "autogen" ON "dexcom" DURATION 30d
   ```

3. **Force compaction:**
   ```bash
   docker-compose exec influxdb influx
   > show stats
   # Check for "tsm_files_compact" operation
   ```

## Bare Metal Installation Issues

### Systemd service won't start

**Symptoms:**
- `systemctl start dexcom-collector` fails
- `journalctl -u dexcom-collector` shows errors

**Solutions:**

1. **Check service file syntax:**
   ```bash
   sudo systemd-analyze verify dexcom-collector.service
   ```

2. **Verify environment file exists:**
   ```bash
   sudo cat /etc/sysconfig/dexcom-collector
   # Should contain DEXCOM_USERNAME, DEXCOM_PASSWORD, etc.
   ```

3. **Check Python installation:**
   ```bash
   python3 --version
   pip3 list | grep -i influxdb
   pip3 list | grep -i pydexcom
   ```

4. **View full error:**
   ```bash
   sudo journalctl -u dexcom-collector -n 50
   ```

### Collector running but no data in InfluxDB

**Symptoms:**
- Service shows "active (running)"
- But no readings in InfluxDB

**Solutions:**

1. **Check logs:**
   ```bash
   sudo journalctl -u dexcom-collector -f
   # Follow live logs
   ```

2. **Verify InfluxDB is accessible:**
   ```bash
   curl -v http://localhost:8086/ping
   # Should get 204 response
   ```

3. **Test collector script manually:**
   ```bash
   sudo su - dexcom
   source /etc/sysconfig/dexcom-collector
   cd /opt/dexcom-collector
   python3 collector.py
   # Run once manually to see errors
   ```

### Grafana not starting

**Symptoms:**
- Port 3000 not responding
- Service fails to start

**Solutions:**

1. **Check port is available:**
   ```bash
   sudo lsof -i :3000
   # Kill conflicting process if needed
   ```

2. **Verify Grafana installed correctly:**
   ```bash
   grafana-server --version
   ```

3. **Check permissions:**
   ```bash
   sudo chown -R grafana:grafana /var/lib/grafana
   sudo chown -R grafana:grafana /etc/grafana
   ```

4. **Start and monitor:**
   ```bash
   sudo systemctl start grafana-server
   sudo journalctl -u grafana-server -f
   ```

## Performance Issues

### High CPU usage

**Symptoms:**
- Collector using 50%+ CPU
- System becomes sluggish

**Solutions:**

1. **Increase collection interval:**
   - Modify `COLLECTOR_INTERVAL` environment variable
   - Default is 300 seconds (5 minutes)
   - Increase to 600 (10 minutes) if faster interval isn't needed

2. **Check for query issues:**
   - Monitor InfluxDB logs for slow queries
   - Review panel query complexity

3. **Check for polling loops:**
   ```bash
   # See if there's a tight loop
   docker-compose logs dexcom-collector | head -50
   ```

### Grafana slow or unresponsive

**Symptoms:**
- Dashboard takes 10+ seconds to load
- Panels refresh slowly

**Solutions:**

1. **Check InfluxDB query performance:**
   - Simplify time ranges in panels
   - Add time series downsampling
   - Review query syntax

2. **Check browser cache:**
   - Hard refresh: Ctrl+Shift+R (Cmd+Shift+R on Mac)
   - Clear browser cache

3. **Check system resources:**
   ```bash
   docker stats
   # See CPU and memory usage
   ```

4. **Increase Grafana memory:**
   ```bash
   # In docker-compose.yml, add to grafana service:
   deploy:
     resources:
       limits:
         memory: 1G
   ```

## Upgrading Components

### Upgrade Grafana

```bash
# In docker-compose.yml, update image version
# grafana/grafana:12.4.2 → grafana/grafana:12.5.0

# Stop, remove, and restart
docker-compose down
docker-compose up -d

# Volumes persist, no data loss
```

### Upgrade InfluxDB (1.x to 1.x)

```bash
# Same process as Grafana
# influxdb:1.8-alpine → influxdb:1.9-alpine

docker-compose down
docker-compose up -d
```

### Downgrade (if issues occur)

```bash
# Restore previous version in docker-compose.yml
docker-compose down
docker-compose up -d
# Data persists in volumes
```

## Getting Help

If issues persist:

1. **Collect diagnostic information:**
   ```bash
   # Docker deployment
   docker-compose ps
   docker-compose logs
   docker volume ls
   
   # Bare metal
   systemctl status influxdb grafana-server dexcom-collector
   journalctl -u dexcom-collector -n 100
   ```

2. **Check GitHub Issues:** Search for similar problems

3. **Create detailed issue report:**
   - Describe symptoms clearly
   - Include error messages
   - Attach relevant logs
   - Note your setup (Docker/bare metal, OS version, etc.)

## Common Error Messages

### "authentication failed"
→ Check Dexcom credentials in `.env` or systemd config

### "connection refused"
→ Service not running or port blocked

### "invalid query"
→ Check InfluxDB query syntax for your version (1.x uses InfluxQL)

### "database not found"
→ Database needs to be created (usually auto-created on first write)

### "permission denied"
→ Check file permissions and systemd user

### "timeout"
→ Network issue or service unresponsive; check connectivity

### "no such file or directory"
→ Check file paths in configuration and volume mounts
