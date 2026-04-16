# Dexcom Grafana Dashboard

Real-time continuous glucose monitoring (CGM) dashboard powered by Dexcom Share API, InfluxDB, and Grafana.

![License: MIT](https://img.shields.io/badge/License-MIT-blue.svg)
![Grafana](https://img.shields.io/badge/Grafana-12.4+-blue)
![InfluxDB](https://img.shields.io/badge/InfluxDB-1.8+-green)

## Features

- 📊 **Real-time glucose readings** from Dexcom Share API (updates every 5 minutes)
- 📈 **Historical trends** - Current glucose, trend arrow, A1C estimate
- 🎯 **Time in Range distribution** - Pie chart showing glucose range percentages
- 📱 **Mobile-friendly** - Responsive design works on phones and tablets
- 🔧 **Easy setup** - Bare metal or Docker, fully automated
- 📐 **Customizable** - Modify panels, add alerts, adjust time ranges

## Quick Start

### Interactive Setup (Recommended)

```bash
git clone https://github.com/yourusername/dexcom-grafana-dashboard.git
cd dexcom-grafana-dashboard
bash scripts/setup.sh
```

This script will:
- ✓ Guide you through configuration options
- ✓ Help you obtain Dexcom credentials
- ✓ Create .env file with your settings
- ✓ Test your credentials before deployment
- ✓ Provide next steps based on your chosen method

### Option 1: Docker (Easiest for Beginners)

```bash
git clone https://github.com/yourusername/dexcom-grafana-dashboard.git
cd dexcom-grafana-dashboard

# Copy example env file and fill in your values
cp .env.example .env
nano .env  # Edit with your Dexcom credentials

# Start the stack
docker-compose up -d

# Wait 2-3 minutes for services to start
docker-compose ps  # Check status

# Access Grafana
# URL: http://localhost:3000
# Username: admin
# Password: (from .env file)
```

### Option 2: Bare Metal (Linux)

```bash
git clone https://github.com/yourusername/dexcom-grafana-dashboard.git
cd dexcom-grafana-dashboard

# Run installation script (requires sudo)
sudo bash scripts/setup-bare-metal.sh

# Initialize InfluxDB
sudo bash scripts/setup-influxdb.sh

# Setup collector service
sudo bash scripts/setup-dexcom-collector.sh

# Verify services
systemctl status influxdb grafana-server dexcom-collector

# Access Grafana
# URL: http://localhost:3000
# Username: admin
# Password: (set during setup)
```

## Prerequisites

### Docker
- Docker Engine 20.10+
- Docker Compose 2.0+
- ~500MB disk space for volumes

### Bare Metal
- Ubuntu 20.04 LTS or later (or adapt for your OS)
- Grafana 12.0+ (installed via package manager)
- InfluxDB 1.8+ (installed via package manager)
- Python 3.8+ with pip

## Installation

### Prerequisites

#### Docker Setup
- Docker Engine 20.10 or later
- Docker Compose 2.0 or later
- ~500MB free disk space
- Internet connection to pull images

#### Bare Metal Setup
- **OS:** Ubuntu 20.04 LTS / Debian 10+ or CentOS 8+
- **Requirements:**
  - Python 3.8 or later
  - 2GB RAM minimum (4GB recommended)
  - 1GB disk space minimum
  - Ports 3000 (Grafana) and 8086 (InfluxDB) available
  - Internet connection for API calls

### Detailed Installation Steps

#### Docker Installation

1. **Clone the repository:**
   ```bash
   git clone https://github.com/yourusername/dexcom-grafana-dashboard.git
   cd dexcom-grafana-dashboard
   ```

2. **Create environment file:**
   ```bash
   cp .env.example .env
   ```

3. **Configure your credentials:**
   ```bash
   # Edit .env file with your favorite editor
   nano .env
   ```
   
   Required fields:
   - `DEXCOM_USERNAME`: Your Dexcom app email
   - `DEXCOM_PASSWORD`: Your Dexcom app password
   - `GRAFANA_PASSWORD`: New password for Grafana admin (change from default!)
   - `INFLUXDB_PASSWORD`: Password for InfluxDB (optional but recommended)

4. **Start services:**
   ```bash
   docker-compose up -d
   ```

5. **Monitor startup:**
   ```bash
   # Watch logs
   docker-compose logs -f
   
   # Or check status
   docker-compose ps
   ```

6. **Access Grafana:**
   - URL: http://localhost:3000
   - Username: admin
   - Password: (value from .env GRAFANA_PASSWORD)
   - Dashboard: "Dexcom" (should auto-load)

#### Bare Metal Installation

1. **Clone the repository:**
   ```bash
   git clone https://github.com/yourusername/dexcom-grafana-dashboard.git
   cd dexcom-grafana-dashboard
   ```

2. **Run installation scripts:**
   ```bash
   # Install InfluxDB, Grafana, and dependencies
   sudo bash scripts/setup-bare-metal.sh
   ```

3. **Initialize InfluxDB:**
   ```bash
   # Create database and retention policies
   sudo bash scripts/setup-influxdb.sh
   ```

4. **Configure collector service:**
   ```bash
   # Setup systemd service with your credentials
   sudo bash scripts/setup-dexcom-collector.sh
   ```

5. **Verify services:**
   ```bash
   # Check all services are running
   systemctl status influxdb
   systemctl status grafana-server
   systemctl status dexcom-collector
   
   # View collector logs
   journalctl -u dexcom-collector -f
   ```

6. **Access Grafana:**
   - URL: http://localhost:3000 (or your server IP)
   - Username: admin
   - Password: (set during setup-dexcom-collector.sh)
   - Dashboard: "Dexcom"

### Initial Configuration

1. **Change Grafana admin password** (Important!)
   - Login to Grafana
   - Click profile icon (top right)
   - Select "Change password"
   - Set a strong password

2. **Enable InfluxDB authentication** (recommended for production)
   - Edit `/etc/influxdb/influxdb.conf` (bare metal) or docker-compose.yml
   - Set `INFLUXDB_HTTP_AUTH_ENABLED: true`
   - Create user: `influx -execute "CREATE USER admin WITH PASSWORD 'password' WITH ALL PRIVILEGES"`

3. **Test data collection**
   - Wait 5-10 minutes for first reading
   - Check Grafana dashboard for glucose data
   - Monitor logs if no data appears: `docker-compose logs dexcom-collector` or `journalctl -u dexcom-collector -f`

## Architecture

See [ARCHITECTURE.md](ARCHITECTURE.md) for detailed system design, data flow, and component overview.

## Documentation

### Getting Started
- **[Dexcom API Setup](docs/dexcom-api-setup.md)** - How to obtain and configure your Dexcom credentials
- **[Architecture](ARCHITECTURE.md)** - System design, data flow, and component overview
- **[Troubleshooting](docs/troubleshooting.md)** - Common issues and solutions for both Docker and bare metal

### Using the Dashboard
- **[Customization Guide](docs/customization.md)** - How to:
  - Modify existing panels
  - Add new panels and queries
  - Create alerts
  - Change colors and thresholds
  - Export and import dashboards
  - Adjust collection intervals

### For Developers
- **[Development Guide](docs/development.md)** - Information for:
  - Contributing to the project
  - Modifying the collector
  - Setting up development environment
  - Writing tests
  - Creating pull requests

## Features in Detail

### Dashboard Panels

1. **Current Glucose Reading**
   - Large, easy-to-read current glucose value
   - Trend arrow indicating direction (up, down, flat, etc.)
   - Color-coded status (green/yellow/red based on target range)

2. **Glucose Trend Chart**
   - 24-hour glucose history
   - Shows patterns and meal responses
   - Interactive: zoom, pan, hover for details
   - Configurable time ranges (1h, 6h, 24h, 7d, 30d)

3. **Time in Range Distribution**
   - Pie chart showing percentage of readings in each range:
     - **Very Low**: < 70 mg/dL (red)
     - **Low**: 70-110 mg/dL (orange)
     - **In Range**: 110-180 mg/dL (green)
     - **High**: 180-250 mg/dL (orange)
     - **Very High**: > 250 mg/dL (red)

4. **Statistics Panel**
   - Minimum, maximum, average glucose
   - Standard deviation (variability)
   - Number of readings
   - Time span of data

## Data Retention

- **Default**: 30 days (configurable)
- **Collection frequency**: Every 5 minutes (configurable)
- **Storage requirement**: ~8.6 MB per month at default collection interval
- **Adjusting retention**: See [Customization Guide](docs/customization.md#data-retention-customization)

## Project Structure

```
dexcom-grafana-dashboard/
├── README.md                    # Main documentation (this file)
├── ARCHITECTURE.md              # System design and data flow
├── LICENSE                      # MIT License
├── docker-compose.yml           # Docker Compose configuration
├── Dockerfile.collector         # Collector container image
├── requirements.txt             # Python dependencies
├── .env.example                 # Environment variables template
│
├── collector-configs/
│   ├── collector.py             # Dexcom Share API data collector
│   └── dexcom-collector.service # Systemd service file
│
├── provisioning/
│   ├── dashboards/
│   │   └── dashboards.yml       # Grafana dashboard provisioning
│   └── datasources/
│       └── datasources.yml      # InfluxDB datasource config
│
├── scripts/
│   ├── setup.sh                 # Interactive setup wizard
│   ├── setup-bare-metal.sh      # Bare metal installer
│   ├── setup-influxdb.sh        # InfluxDB initializer
│   └── setup-dexcom-collector.sh # Collector service setup
│
├── docs/
│   ├── dexcom-api-setup.md      # Dexcom credential guide
│   ├── troubleshooting.md       # Common issues & solutions
│   ├── customization.md         # Dashboard customization
│   └── development.md           # Development guide
│
└── dexcom-dashboard.json        # Grafana dashboard export
```

## Support

Having trouble? Here's how to get help:

1. **[Troubleshooting Guide](docs/troubleshooting.md)** - Covers most common issues
2. **[FAQ in Dexcom API Setup](docs/dexcom-api-setup.md#faq)** - Credential and configuration questions
3. **Check logs:**
   - Docker: `docker-compose logs dexcom-collector`
   - Bare metal: `journalctl -u dexcom-collector -f`
4. **[GitHub Issues](https://github.com/yourusername/dexcom-grafana-dashboard/issues)** - Report bugs or request features
5. **[GitHub Discussions](https://github.com/yourusername/dexcom-grafana-dashboard/discussions)** - Ask questions and share ideas

## Security

### Important Notes
- **Credentials**: Keep your `.env` file and systemd environment files secure
- **Passwords**: Change default Grafana admin password immediately
- **Network Access**: Restrict access to Grafana (3000) and InfluxDB (8086) ports
- **HTTPS**: Use a reverse proxy (nginx, Traefik) for HTTPS in production
- **Data Privacy**: Glucose data is personal health information - treat it accordingly

See [Dexcom API Setup - Security](docs/dexcom-api-setup.md#security-best-practices) for detailed security recommendations.

## Contributing

Contributions are welcome! Whether it's:
- 🐛 Bug reports and fixes
- ✨ Feature requests and implementations
- 📚 Documentation improvements
- 🎨 Dashboard enhancements

See [Development Guide](docs/development.md) for:
- Project structure and architecture
- Setting up development environment
- Code style guidelines
- Testing procedures
- Pull request process

## Roadmap

Potential future enhancements:
- [ ] Dexcom Share API v3 support (when available)
- [ ] Mobile app-style trend arrows
- [ ] Predictive high/low alerts
- [ ] A1C estimation from readings
- [ ] Export to CSV/PDF reports
- [ ] Integration with other CGM providers
- [ ] Automated backup system
- [ ] Multi-user support with role-based access

## License

MIT License - See [LICENSE](LICENSE) file for complete terms.

This project is free for personal, educational, and open-source use.

## Disclaimer

**This project is NOT affiliated with Dexcom, Inc.**

- Uses Dexcom's publicly available Share API
- For personal use and educational purposes only
- Not a medical device or professional medical advice
- Always consult with your healthcare provider about diabetes management
- See your doctor before making changes to your diabetes care based on this data

## Acknowledgments

- [Dexcom](https://www.dexcom.com/) for the Share API
- [Grafana](https://grafana.com/) for the visualization platform
- [InfluxDB](https://www.influxdata.com/) for the time-series database
- [pydexcom](https://github.com/bubblesquidsquad/pydexcom) Python library

---

**Made with ❤️ by the community**

Have questions or ideas? Open an issue or start a discussion on GitHub!
