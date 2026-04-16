#!/bin/bash

# Dexcom Grafana Dashboard - Bare Metal Installation Script
# Installs InfluxDB, Grafana, and sets up the Dexcom collector

set -e

# Colors
RED='\033[0;31m'
GREEN='\033[0;32m'
YELLOW='\033[1;33m'
BLUE='\033[0;34m'
NC='\033[0m'

print_header() {
    echo -e "${BLUE}========================================${NC}"
    echo -e "${BLUE}$1${NC}"
    echo -e "${BLUE}========================================${NC}"
}

print_section() {
    echo -e "\n${YELLOW}→ $1${NC}"
}

print_success() {
    echo -e "${GREEN}✓ $1${NC}"
}

print_error() {
    echo -e "${RED}✗ $1${NC}"
}

print_warning() {
    echo -e "${YELLOW}⚠ $1${NC}"
}

print_info() {
    echo -e "${BLUE}ℹ $1${NC}"
}

# Check if running as root
check_root() {
    if [[ $EUID -ne 0 ]]; then
        print_error "This script must be run as root"
        exit 1
    fi
}

# Detect OS
detect_os() {
    if [[ -f /etc/os-release ]]; then
        . /etc/os-release
        OS=$ID
        VERSION=$VERSION_ID
    else
        print_error "Cannot detect OS"
        exit 1
    fi
}

# Install InfluxDB
install_influxdb() {
    print_section "Installing InfluxDB"

    case $OS in
        ubuntu|debian)
            print_info "Detected Debian/Ubuntu system"

            # Add InfluxDB repository
            apt-get update
            apt-get install -y curl
            curl https://repos.influxdata.com/influxdb.key | apt-key add -

            case $OS in
                ubuntu)
                    echo "deb https://repos.influxdata.com/ubuntu $(lsb_release -cs) stable" > /etc/apt/sources.list.d/influxdb.list
                    ;;
                debian)
                    echo "deb https://repos.influxdata.com/debian $(lsb_release -cs) stable" > /etc/apt/sources.list.d/influxdb.list
                    ;;
            esac

            apt-get update
            apt-get install -y influxdb

            print_success "InfluxDB installed"
            ;;

        centos|rhel)
            print_info "Detected CentOS/RHEL system"

            cat > /etc/yum.repos.d/influxdb.repo << EOF
[influxdb]
name = InfluxDB Repository
baseurl = https://repos.influxdata.com/rhel/\$releasever/\$basearch/stable
enabled = 1
gpgcheck = 1
gpgkey = https://repos.influxdata.com/influxdb.key
EOF

            yum install -y influxdb
            print_success "InfluxDB installed"
            ;;

        fedora)
            print_info "Detected Fedora system"

            dnf install -y influxdb
            print_success "InfluxDB installed"
            ;;

        *)
            print_error "Unsupported OS: $OS"
            exit 1
            ;;
    esac
}

# Install Grafana
install_grafana() {
    print_section "Installing Grafana"

    case $OS in
        ubuntu|debian)
            print_info "Detected Debian/Ubuntu system"

            apt-get install -y software-properties-common
            add-apt-repository "deb https://packages.grafana.com/oss/deb stable main"
            apt-get update
            apt-get install -y grafana

            print_success "Grafana installed"
            ;;

        centos|rhel|fedora)
            print_info "Detected CentOS/RHEL/Fedora system"

            cat > /etc/yum.repos.d/grafana.repo << EOF
[grafana]
name=grafana
baseurl=https://packages.grafana.com/oss/rpm
repo_gpgcheck=1
enabled=1
gpgcheck=1
gpgkey=https://packages.grafana.com/gpg.key
sslverify=0
sslcacert=/etc/pki/tls/certs/ca-bundle.crt
EOF

            yum install -y grafana
            print_success "Grafana installed"
            ;;

        *)
            print_error "Unsupported OS: $OS"
            exit 1
            ;;
    esac
}

# Install Python dependencies
install_python_dependencies() {
    print_section "Installing Python Dependencies"

    case $OS in
        ubuntu|debian)
            apt-get install -y python3 python3-pip
            ;;
        centos|rhel|fedora)
            yum install -y python3 python3-pip
            ;;
    esac

    # Install Python packages
    pip3 install --upgrade pip
    pip3 install influxdb requests pydexcom

    print_success "Python dependencies installed"
}

# Create collector user
create_collector_user() {
    print_section "Creating dexcom-collector user"

    if id "dexcom" &>/dev/null; then
        print_info "User 'dexcom' already exists"
    else
        useradd -r -s /bin/bash -d /opt/dexcom-collector dexcom
        mkdir -p /opt/dexcom-collector/data
        chown -R dexcom:dexcom /opt/dexcom-collector
        print_success "User 'dexcom' created"
    fi
}

# Setup collector directory
setup_collector_directory() {
    print_section "Setting up collector directory"

    mkdir -p /opt/dexcom-collector
    cp ../collector-configs/collector.py /opt/dexcom-collector/
    mkdir -p /opt/dexcom-collector/data

    chown -R dexcom:dexcom /opt/dexcom-collector
    chmod 755 /opt/dexcom-collector
    chmod 755 /opt/dexcom-collector/collector.py
    chmod 755 /opt/dexcom-collector/data

    print_success "Collector directory configured"
}

# Enable and start services
enable_services() {
    print_section "Enabling services"

    # Enable services to start on boot
    systemctl enable influxdb
    systemctl enable grafana-server

    print_success "Services enabled for automatic startup"
}

# Start services
start_services() {
    print_section "Starting services"

    systemctl start influxdb
    sleep 2
    print_success "InfluxDB started"

    systemctl start grafana-server
    sleep 3
    print_success "Grafana started"
}

# Setup firewall (optional)
setup_firewall() {
    print_section "Firewall Configuration"

    if command -v firewall-cmd &> /dev/null; then
        print_info "Opening firewall ports for InfluxDB and Grafana"
        firewall-cmd --permanent --add-port=8086/tcp
        firewall-cmd --permanent --add-port=3000/tcp
        firewall-cmd --reload
        print_success "Firewall configured"
    elif command -v ufw &> /dev/null; then
        print_info "Opening UFW ports for InfluxDB and Grafana"
        ufw allow 8086/tcp
        ufw allow 3000/tcp
        print_success "UFW configured"
    else
        print_warning "No firewall manager detected - please open ports 8086 and 3000 manually"
    fi
}

# Show summary
show_summary() {
    print_header "Bare Metal Installation Complete"

    echo ""
    echo "Services installed and started:"
    echo "  • InfluxDB (port 8086): $(systemctl is-active influxdb)"
    echo "  • Grafana (port 3000): $(systemctl is-active grafana-server)"
    echo ""
    echo "Next steps:"
    echo "  1. Initialize InfluxDB: sudo ./scripts/setup-influxdb.sh"
    echo "  2. Copy dashboard: sudo cp dexcom-dashboard.json /var/lib/grafana/dashboards/"
    echo "  3. Setup collector: sudo ./scripts/setup-dexcom-collector.sh"
    echo "  4. Configure provisioning:"
    echo "     - Copy provisioning files to /etc/grafana/provisioning/"
    echo "  5. Restart Grafana: sudo systemctl restart grafana-server"
    echo ""
    echo "Access Grafana:"
    echo "  URL: http://$(hostname -I | awk '{print $1}'):3000"
    echo "  Default login: admin / admin"
    echo ""
    print_warning "Change Grafana admin password immediately after first login!"
}

# Main
main() {
    print_header "Dexcom Grafana Dashboard - Bare Metal Setup"

    print_info "This will install InfluxDB, Grafana, and set up the Dexcom collector"
    print_warning "Requires sudo/root privileges"
    echo ""

    # Check root
    check_root

    # Detect OS
    detect_os
    print_success "Detected OS: $OS $VERSION"

    # Install components
    install_influxdb
    install_grafana
    install_python_dependencies

    # Setup collector
    create_collector_user
    setup_collector_directory

    # Enable and start services
    enable_services
    start_services

    # Configure firewall
    read -p "Configure firewall? (y/n) [y]: " firewall_choice
    if [[ "$firewall_choice" != "n" ]]; then
        setup_firewall
    fi

    # Show summary
    echo ""
    show_summary
}

# Run main
main
