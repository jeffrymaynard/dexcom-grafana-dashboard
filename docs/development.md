# Development and Contributing Guide

This guide is for developers who want to contribute to this project or customize it for their specific needs.

## Project Structure

```
dexcom-grafana-dashboard/
├── README.md                          # Main documentation
├── ARCHITECTURE.md                    # System design and data flow
├── LICENSE                            # MIT License
├── .gitignore                         # Git ignore rules
├── docker-compose.yml                 # Docker Compose configuration
├── Dockerfile.collector               # Collector service container image
├── dexcom-dashboard.json              # Grafana dashboard export
│
├── collector-configs/
│   └── collector.py                   # Dexcom Share API collector service
│
├── provisioning/
│   ├── dashboards/
│   │   └── dashboards.yml             # Grafana dashboard provisioning
│   └── datasources/
│       └── datasources.yml            # Grafana datasource provisioning
│
├── docs/
│   ├── dexcom-api-setup.md           # Dexcom API credentials guide
│   ├── troubleshooting.md            # Common issues and solutions
│   ├── customization.md              # Dashboard customization guide
│   └── development.md                # This file
│
└── scripts/
    ├── setup.sh                       # Interactive setup script
    ├── setup-bare-metal.sh           # Bare metal installation
    ├── setup-influxdb.sh             # InfluxDB initialization
    └── setup-dexcom-collector.sh     # Systemd service setup
```

## Setting Up Development Environment

### Prerequisites

- Docker & Docker Compose (for Docker development)
- Python 3.9+ (for local testing)
- Git
- Text editor or IDE

### Clone Repository

```bash
git clone https://github.com/your-username/dexcom-grafana-dashboard.git
cd dexcom-grafana-dashboard
```

### Local Development with Docker

```bash
# Create .env file with test credentials
cp .env.example .env
# Edit .env with your credentials

# Start services
docker-compose up -d

# View logs
docker-compose logs -f

# Stop services
docker-compose down
```

### Local Development without Docker

```bash
# Install InfluxDB
# macOS: brew install influxdb
# Ubuntu: apt-get install influxdb
# CentOS: yum install influxdb

# Start InfluxDB
influxd

# Create database
influx
> CREATE DATABASE dexcom

# Install Grafana
# See: https://grafana.com/grafana/download

# Install Python dependencies
pip install -r requirements.txt
# (Note: requires requirements.txt file)

# Run collector manually
python3 collector-configs/collector.py
```

## Code Style and Standards

### Python Code Style

Follow PEP 8:
```bash
# Install tools
pip install black flake8 pylint

# Format code
black collector-configs/collector.py

# Check style
flake8 collector-configs/collector.py
pylint collector-configs/collector.py
```

### Commit Messages

Format: `<type>: <description>`

Types:
- `feat:` New feature
- `fix:` Bug fix
- `docs:` Documentation
- `style:` Code style changes (formatting, etc.)
- `refactor:` Code refactoring
- `test:` Test additions or changes
- `chore:` Maintenance tasks

Examples:
```
feat: add support for multiple Dexcom accounts
fix: handle connection timeout gracefully
docs: update troubleshooting guide
```

### Branch Naming

Format: `<type>/<description>`

Examples:
```
feature/multi-account-support
fix/collector-timeout
docs/setup-guide
```

## Testing

### Unit Tests

```bash
# Install pytest
pip install pytest pytest-cov

# Run tests
pytest collector-configs/

# With coverage
pytest --cov=collector-configs/ collector-configs/
```

### Integration Tests

```bash
# Start containers
docker-compose up -d

# Run integration tests
pytest tests/integration/

# Stop containers
docker-compose down
```

### Manual Testing

```bash
# Test collector with real credentials
export DEXCOM_USERNAME="your.email@example.com"
export DEXCOM_PASSWORD="your_password"
export INFLUXDB_HOST="localhost"

python3 collector-configs/collector.py
```

### Dashboard Testing

1. Open Grafana: `http://localhost:3000`
2. Navigate to Dexcom dashboard
3. Verify all panels load correctly
4. Check data appears within 5 minutes
5. Test date range filtering
6. Verify tooltip shows correct values
7. Test with different time zones

## Modifying the Collector

### Current Features

- Polls Dexcom Share API every 5 minutes
- Fetches glucose value and trend arrow
- Writes to InfluxDB
- Maintains state for last fetch time
- Comprehensive error handling and logging

### Adding Features

#### Add New Metrics

Modify the `write_to_influxdb()` function:

```python
def write_to_influxdb(client, reading):
    point = {
        "measurement": "dexcom",
        "time": dt.isoformat() + 'Z',
        "tags": {
            "source": "dexcom_share"
        },
        "fields": {
            "glucose_value": float(reading.get('Value', 0)),
            "trend_arrow": str(reading.get('Trend', 'NONE')),
            # Add new fields here:
            "glucose_direction": str(reading.get('Direction', '')),
            "is_high": 1 if reading.get('Value', 0) > 180 else 0,
        }
    }
```

#### Add Configuration Options

Add to collector.py:

```python
# Add after existing config variables
CUSTOM_SETTING = os.getenv('CUSTOM_SETTING', 'default_value')
```

Update docker-compose.yml environment section:
```yaml
environment:
  CUSTOM_SETTING: value
```

#### Add Logging

```python
logger.debug(f"Debug information: {variable}")
logger.info(f"Important info: {variable}")
logger.warning(f"Warning: {variable}")
logger.error(f"Error occurred: {variable}")
```

View logs:
```bash
docker-compose logs -f dexcom-collector
# or
journalctl -u dexcom-collector -f
```

### Testing Collector Changes

```bash
# Unit test changes
python3 -m pytest collector-configs/collector.py

# Integration test
docker-compose up -d
python3 collector-configs/collector.py  # Run once
docker-compose logs influxdb
docker-compose down
```

## Modifying the Dashboard

### Export Current Dashboard

```bash
# From Grafana UI
# Click dashboard dropdown → Export → Save to file

# Or via API
curl -H "Authorization: Bearer API_TOKEN" \
  http://localhost:3000/api/dashboards/uid/dexcom > dexcom-dashboard.json
```

### Dashboard Structure

The `dexcom-dashboard.json` contains:

```json
{
  "dashboard": {
    "title": "Dexcom",
    "panels": [
      {
        "title": "Panel Name",
        "targets": [
          {
            "expr": "InfluxQL query",
            "datasource": "influxdb-dexcom"
          }
        ],
        "fieldConfig": {
          "defaults": {
            "custom": { ... }
          }
        },
        "options": {
          "legend": { ... },
          "tooltip": { ... }
        }
      }
    ]
  }
}
```

### Adding New Panels

#### Option 1: Grafana UI (Easier)

1. Open Grafana
2. Edit dashboard
3. Add new panel
4. Configure query and options
5. Save dashboard
6. Export as JSON: `dexcom-dashboard.json`
7. Commit to git

#### Option 2: Edit JSON Directly

1. Edit `dexcom-dashboard.json`
2. Add panel object to `dashboard.panels` array
3. Set unique `id` and `gridPos` (position)
4. Configure `targets` with InfluxDB query
5. Reload dashboard in Grafana

### Panel Templates

#### Time Series Graph

```json
{
  "type": "timeseries",
  "title": "Glucose Trend",
  "targets": [
    {
      "expr": "SELECT \"glucose_value\" FROM \"dexcom\" WHERE time > now() - 24h",
      "datasource": "influxdb-dexcom"
    }
  ],
  "fieldConfig": {
    "defaults": {
      "custom": {
        "axisLabel": "Glucose (mg/dL)",
        "axisPlacement": "auto"
      },
      "unit": "short",
      "min": 0,
      "max": 400
    }
  }
}
```

#### Stat Panel

```json
{
  "type": "stat",
  "title": "Current Glucose",
  "targets": [
    {
      "expr": "SELECT LAST(\"glucose_value\") FROM \"dexcom\"",
      "datasource": "influxdb-dexcom"
    }
  ],
  "options": {
    "textMode": "value",
    "orientation": "auto",
    "colorMode": "background"
  }
}
```

## Documentation Improvements

### Style Guide

- Use clear, concise language
- Use code blocks for commands and code
- Include examples for complex topics
- Link to relevant sections
- Add table of contents for long documents
- Include troubleshooting sections

### Adding New Documentation

1. Create `.md` file in `docs/` directory
2. Use Markdown formatting
3. Include headings with `#`, `##`, `###`
4. Add to navigation in README.md
5. Update relevant docs/development.md section

## Release Process

### Version Numbering

Use Semantic Versioning: `MAJOR.MINOR.PATCH`

- `MAJOR`: Breaking changes
- `MINOR`: New features (backward compatible)
- `PATCH`: Bug fixes

Example: `1.2.3`

### Creating a Release

```bash
# Create git tag
git tag v1.2.3

# Push tag
git push origin v1.2.3

# Create GitHub Release
# - Add release notes
# - Attach dexcom-dashboard.json if dashboard changed
```

### Release Checklist

- [ ] All tests passing
- [ ] Documentation updated
- [ ] Version number bumped in relevant files
- [ ] Changelog updated
- [ ] Git tag created
- [ ] GitHub release published

## Contributing Guidelines

### Before You Start

1. Check GitHub Issues to see if feature/fix is being worked on
2. Create an issue describing your change
3. Get feedback from maintainers
4. Fork the repository

### During Development

1. Create feature branch from `main`
2. Keep commits small and focused
3. Write descriptive commit messages
4. Add tests for new features
5. Update documentation

### Submitting a Pull Request

1. Push branch to your fork
2. Create Pull Request with clear description
3. Reference related issues
4. Ensure CI checks pass
5. Request review from maintainers
6. Address feedback

### PR Description Template

```markdown
## Description
Brief summary of changes

## Changes
- Change 1
- Change 2
- Change 3

## Testing
How to test these changes

## Related Issues
Fixes #123

## Checklist
- [ ] Tests pass locally
- [ ] Documentation updated
- [ ] No breaking changes
```

## Debugging

### Enable Debug Logging

Collector:
```bash
# Modify collector.py
logging.basicConfig(level=logging.DEBUG)  # Changed from INFO
```

Grafana:
```bash
# In docker-compose.yml, add:
environment:
  GF_LOG_LEVEL: debug
```

### Debugging InfluxDB Queries

```bash
# Interactive shell
docker-compose exec influxdb influx

# Test query
> USE dexcom
> SELECT "glucose_value" FROM "dexcom" LIMIT 5
> SHOW MEASUREMENTS
> SHOW TAG KEYS
> SHOW FIELD KEYS
```

### Debugging Collector Issues

```bash
# View last 50 lines of logs
docker-compose logs --tail=50 dexcom-collector

# Watch logs in real-time
docker-compose logs -f dexcom-collector

# Run collector locally for debugging
python3 -c "
import sys
sys.path.insert(0, 'collector-configs')
from collector import *
# Test functions here
"
```

## Performance Profiling

### Python Profiling

```python
# Add to collector.py
import cProfile
import pstats

pr = cProfile.Profile()
pr.enable()

# ... code to profile ...

pr.disable()
stats = pstats.Stats(pr)
stats.sort_stats('cumulative')
stats.print_stats()
```

### InfluxDB Query Performance

```bash
influx
> SHOW STATS
> SHOW DIAGNOSTICS
```

## Dependencies Management

### Current Dependencies

```
influxdb==5.3.1
pydexcom==0.2.7
requests>=2.25.0
```

### Updating Dependencies

```bash
# Check for updates
pip list --outdated

# Update specific package
pip install --upgrade pydexcom

# Update in requirements.txt
pip freeze > requirements.txt

# Update in Dockerfile.collector
# RUN pip install --no-cache-dir \
#     influxdb==5.3.1 \
#     requests \
#     pydexcom==0.2.7
```

### Adding New Dependencies

1. Install locally: `pip install new-package`
2. Add to `requirements.txt`
3. Update `Dockerfile.collector`
4. Test with Docker: `docker-compose build --no-cache`
5. Commit with clear message

## Resources

### Project Links
- GitHub: [your-repo-url]
- Documentation: [docs-url]
- Issues: [issues-url]

### External Resources
- [Grafana Documentation](https://grafana.com/docs/)
- [InfluxDB 1.8 Documentation](https://docs.influxdata.com/influxdb/v1.8/)
- [pydexcom Library](https://github.com/bubblesquidsquad/pydexcom)
- [Python Logging](https://docs.python.org/3/library/logging.html)

### Useful Tools
- [Grafana Dashboard Builder](https://grafana.com/grafana/dashboards)
- [InfluxDB CLI](https://docs.influxdata.com/influxdb/v1.8/tools/influx-cli/)
- [Docker Compose Documentation](https://docs.docker.com/compose/)
- [GitHub Markdown](https://guides.github.com/features/mastering-markdown/)

## Support

- **Questions?** Open a GitHub Discussion
- **Bug found?** Create a GitHub Issue with reproduction steps
- **Feature request?** Open an Issue with use case description
- **Security issue?** Email maintainers privately

## Code of Conduct

Be respectful and inclusive. We welcome contributors of all backgrounds and experience levels.
