# Dashboard Customization Guide

This guide covers how to customize the Dexcom dashboard to suit your needs.

## Editing the Dashboard

### In Grafana UI

1. Open Grafana: `http://localhost:3000`
2. Click on the dashboard title
3. Click the **pencil/edit icon** next to dashboard name
4. Enter edit mode and make changes
5. Click **Save dashboard**

### Dashboard Settings

1. Click the **dashboard dropdown** (top left, next to dashboard name)
2. Select **Dashboard settings**
3. Customize:
   - Title and description
   - Tags
   - Timezone
   - Refresh rate (default: 30s)
   - Time range
   - Templating (variables for filtering)

## Modifying Panels

### Edit Existing Panel

1. Click on panel title or hover and click gear icon
2. Select **Edit**
3. Make changes to:
   - **Title and Description**
   - **Data source** (queries)
   - **Panel type** (chart type)
   - **Field options** (display settings)
   - **Visualization options** (colors, legends, etc.)

### Add New Panel

1. Click **+ Add panel** button
2. Choose panel type (Graph, Stat, Gauge, Pie, Bar, Table, etc.)
3. Configure:
   - Select InfluxDB datasource
   - Write query to fetch glucose data
   - Configure visualization options
4. Click **Save** to add to dashboard

## Writing InfluxDB Queries

### Basic Glucose Query

Get last 24 hours of glucose readings:

```sql
SELECT "glucose_value", "trend_arrow" 
FROM "dexcom" 
WHERE time > now() - 24h
```

### Time-Bucketed Aggregation

Get hourly average:

```sql
SELECT mean("glucose_value") as "average_glucose"
FROM "dexcom"
WHERE time > now() - 7d
GROUP BY time(1h)
```

### Glucose Range Counts

Count readings below 70 mg/dL:

```sql
SELECT count("glucose_value") as "very_low_count"
FROM "dexcom"
WHERE "glucose_value" < 70 
  AND time > now() - 24h
```

### Using Dashboard Variables

If you add a time range variable:

```sql
SELECT "glucose_value"
FROM "dexcom"
WHERE time > $__from and time < $__to
```

### Common Query Patterns

**Min/Max/Average:**
```sql
SELECT min("glucose_value"), max("glucose_value"), mean("glucose_value")
FROM "dexcom"
WHERE time > now() - 24h
```

**Standard Deviation (glucose variability):**
```sql
SELECT stddev("glucose_value") as "glucose_variability"
FROM "dexcom"
WHERE time > now() - 7d
GROUP BY time(1d)
```

**Readings above target:**
```sql
SELECT count("glucose_value") as "high_readings"
FROM "dexcom"
WHERE "glucose_value" > 180
  AND time > now() - 24h
```

**Trend Arrow Statistics:**
```sql
SELECT "trend_arrow", count("glucose_value") as count
FROM "dexcom"
WHERE time > now() - 24h
GROUP BY "trend_arrow"
```

## Changing Visualization Types

### Glucose Trend (Time Series)

Best for: Seeing glucose patterns over time

1. Edit panel
2. Panel type: **Graph** or **Time Series**
3. Configure axes:
   - X-axis: Time
   - Y-axis: Glucose value
4. Set Y-axis range (e.g., 0-400 mg/dL) for better context

### Time in Range Distribution (Pie Chart)

Best for: Showing percentage of time in each glucose range

Current implementation:
- Multiple range queries (VL, Low, In Range, High, VH)
- Transformation: reduce → merge → rowsToFields
- Pie chart with legend showing percentages

### Statistical Summary (Gauge)

Best for: Highlighting a single important metric

Example: Average glucose in last 24h

1. Query: `SELECT mean("glucose_value") FROM "dexcom" WHERE time > now() - 24h`
2. Panel type: **Gauge**
3. Configure:
   - Unit: `short` or `mg/dL`
   - Threshold colors (green for good, red for high/low)
   - Min/Max values for gauge range

### Reading Count (Bar Chart)

Best for: Comparing counts across categories

1. Query: Count readings in each range
2. Panel type: **Bar Chart**
3. Set X/Y axes appropriately
4. Color code by range

### Statistics Table (Table)

Best for: Displaying multiple metrics

Example shows: Count, Min, Max, Average, Std Dev for each glucose range

1. Panel type: **Table**
2. Multiple queries (one per glucose range)
3. Configure columns and formatting

## Customizing Colors

### Set Panel Colors

1. Edit panel
2. Go to **Field options** or **Visualization options**
3. Configure color scheme:
   - **Preset schemes**: Classic Palette, Grafana, Grafana Dark, etc.
   - **Custom colors**: Map specific values to colors
   
Example for glucose ranges:
- Very Low (< 70): Red
- Low (70-110): Orange
- In Range (110-180): Green
- High (180-250): Orange
- Very High (> 250): Red

### Pie Chart Colors

1. Edit Time in Range pie chart
2. Go to **Standard options**
3. Set **Color scheme**
4. Customize individual slice colors if needed

## Adding Alerts

### Email Alerts (Requires SMTP Configuration)

1. Edit panel
2. Go to **Alert** tab
3. Click **Create Alert**
4. Configure:
   - **Condition**: When glucose > 250 for 5 minutes
   - **No data/Error handling**: How to handle missing data
5. Click **Create**
6. Go to **Alerting** → **Notification channels** to set up email

### Example Alert Rules

**High Alert:**
```
Glucose > 250 mg/dL for 5 minutes → Send email
```

**Low Alert:**
```
Glucose < 70 mg/dL for 3 minutes → Send email
```

**No Data Alert:**
```
No reading in last 15 minutes → Send warning
```

## Adding Dashboard Variables

Dashboard variables allow filtering and reusable selections.

### Add Time Range Variable

1. Click **gear icon** (dashboard settings)
2. Go to **Variables**
3. Click **Add variable**
4. Configure:
   - Name: `time_range`
   - Type: `Interval`
   - Values: `1h, 6h, 24h, 7d, 30d`
5. Save

Use in queries: `WHERE time > now() - $time_range`

### Add Glucose Target Variable

1. Create new variable
2. Name: `target_glucose`
3. Type: `Custom`
4. Values: `70, 110, 180, 250`
5. Current value: `180`

Use in queries:
```sql
SELECT count("glucose_value") as count
FROM "dexcom"
WHERE "glucose_value" < $target_glucose
  AND time > now() - 24h
```

## Exporting and Importing

### Export Dashboard JSON

1. Click **dashboard dropdown**
2. Select **Export**
3. Choose **Save to file**
4. Share `dexcom-dashboard.json` file

### Import Dashboard

1. In Grafana, click **+** icon
2. Select **Import**
3. Upload `.json` file or paste JSON
4. Select datasource
5. Click **Import**

## Advanced Customizations

### Custom Field Display

For any panel field:

1. Edit panel
2. Go to **Field options**
3. Click on specific field (e.g., "glucose_value")
4. Customize:
   - **Display name**: Show custom name
   - **Unit**: `mg/dL`, `percent`, etc.
   - **Number of decimals**: 0-10
   - **Min/Max**: Set value range
   - **Thresholds**: Color-code based on value
   - **Custom formatting**: Use units and value mapping

### Threshold Colors

Set colors for value ranges (for Gauge, Stat, Pie):

1. Click **Thresholds**
2. Configure:
   - Base threshold (green): 0 - 180 (normal range)
   - Warning (orange): 180 - 250 (high)
   - Critical (red): > 250 (very high)

### Panel Transparency

1. Edit panel
2. Go to **Visualization options**
3. Adjust **Transparency** slider
4. Use for layered/overlapping panels

### Custom Tooltip

1. Edit panel
2. Go to **Tooltip** options
3. Customize what shows on hover
4. Include glucose value, trend, timestamp, etc.

## Collection Interval Adjustment

Modify how often glucose readings are collected:

### Docker Deployment

Edit `.env` file:
```bash
COLLECTOR_INTERVAL=300  # seconds (5 minutes)
```

Then restart:
```bash
docker-compose restart dexcom-collector
```

### Bare Metal

Edit `/etc/sysconfig/dexcom-collector`:
```bash
COLLECTOR_INTERVAL=600  # 10 minutes
```

Restart service:
```bash
sudo systemctl restart dexcom-collector
```

## Data Retention Customization

### Modify InfluxDB Retention

```bash
# Access InfluxDB
docker-compose exec influxdb influx
# or: influx (if bare metal)

# Use dexcom database
> use dexcom

# Set retention policy to keep data for 90 days
> ALTER RETENTION POLICY "autogen" ON "dexcom" DURATION 90d

# Or create new policy
> CREATE RETENTION POLICY "90days" ON "dexcom" DURATION 90d REPLICATION 1
> ALTER RETENTION POLICY "autogen" ON "dexcom" DURATION 90d REPLICATION 1
```

### Auto-Archive Old Data

For long-term storage, export old data:

```bash
# Export data older than 90 days
influx backup -database dexcom -since "2024-01-01" -retention autogen /backups/dexcom

# Restore later if needed
influx restore -db dexcom /backups/dexcom
```

## Creating Additional Dashboards

You can create multiple dashboards for different purposes:

### Activity Dashboard
- Heatmap of readings by hour (when do highs occur?)
- Glucose variability trends
- Meal impact analysis

### Compliance Dashboard
- Time in range percentage
- Number of high/low events
- Trend arrow frequency
- Monthly comparison

### Clinical Dashboard
- A1C estimation from readings
- Statistical measures for endocrinologist review
- Exportable report view

### Quick Stats Dashboard
- Current glucose with large number
- Status indicator (good, warning, critical)
- Recent trend arrow
- Last sync time

## Sharing Dashboards

### Share with Grafana User

1. Click **dashboard dropdown**
2. Select **Share**
3. Under **Share**, add user/team
4. Set permissions (view only, edit, etc.)

### Make Public (NOT Recommended)

⚠️ **WARNING**: Do not make this dashboard publicly accessible without authentication, as it contains personal health data.

If you must share:
1. Set dashboard to **Public** (share → public)
2. Protect with nginx reverse proxy + authentication
3. Or use Grafana authentication + share link
4. **Never** expose to untrusted networks

### Export as Report

1. Install Grafana plugin: `grafana-pie-chart-panel`
2. Use PDF export feature
3. Share with healthcare provider

## Performance Optimization

### Reduce Query Frequency

1. Increase panel refresh interval
2. Click **dashboard dropdown** → **Settings**
3. Set **Refresh rate** to 1m or 5m instead of 30s

### Simplify Queries

- Use specific time ranges instead of very large ranges
- Avoid expensive aggregations (stddev, percentile)
- Group by hour instead of minute for large datasets

### Downsample Old Data

```bash
# Create downsampled continuous query for data > 30 days
influx
> use dexcom
> CREATE CONTINUOUS QUERY cq_daily ON dexcom
  BEGIN
    SELECT mean("glucose_value") INTO "dexcom_downsampled"
    FROM "dexcom"
    WHERE time < now() - 30d
    GROUP BY time(1h)
  END
```

## Backing Up Dashboard Configuration

### Export Dashboard JSON

```bash
# Grafana API call
curl -H "Authorization: Bearer YOUR_API_TOKEN" \
  http://localhost:3000/api/dashboards/uid/dexcom \
  > dashboard-backup.json
```

### Export All Dashboards

```bash
# Backup script
for id in $(curl -s http://localhost:3000/api/search | jq -r '.[].id'); do
  curl -s http://localhost:3000/api/dashboards/id/$id > dashboard-$id.json
done
```

### Version Control

```bash
# Add to git (already in .gitignore)
git add dexcom-dashboard.json
git commit -m "Update dashboard configuration"
git push
```

## Troubleshooting Customizations

**Panel not updating:**
- Increase refresh interval
- Check datasource configuration
- Verify query syntax

**Colors not showing correctly:**
- Check threshold values match your glucose targets
- Verify color scheme is applied to all fields
- Test with sample data

**Alerts not triggering:**
- Verify notification channel is configured
- Check alert condition syntax
- Review alert state history

**Performance degraded:**
- Reduce time range in queries
- Simplify transformations
- Check InfluxDB disk usage

For more help, see `docs/troubleshooting.md`.
