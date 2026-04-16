#!/bin/bash

# Dexcom Grafana Dashboard - Interactive Setup Script
# This script helps users configure the dashboard for their environment

set -e

# Colors for output
RED='\033[0;31m'
GREEN='\033[0;32m'
YELLOW='\033[1;33m'
BLUE='\033[0;34m'
NC='\033[0m' # No Color

# Default values
DEPLOYMENT_TYPE=""
DEXCOM_USERNAME=""
DEXCOM_PASSWORD=""
INFLUXDB_PASSWORD=""
GRAFANA_PASSWORD=""
DEXCOM_REGION="US"
COLLECTOR_INTERVAL=300

# Functions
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

# Check if running in project root
check_project_root() {
    if [[ ! -f "docker-compose.yml" ]]; then
        print_error "Must run from project root directory"
        exit 1
    fi
}

# Ask user for deployment type
ask_deployment_type() {
    print_section "Select Deployment Method"
    echo "1) Docker (Recommended for beginners)"
    echo "2) Bare Metal (Linux system)"
    echo -n "Select [1-2]: "
    read -r choice

    case $choice in
        1)
            DEPLOYMENT_TYPE="docker"
            print_success "Docker deployment selected"
            ;;
        2)
            DEPLOYMENT_TYPE="baremetal"
            print_success "Bare Metal deployment selected"
            ;;
        *)
            print_error "Invalid selection"
            ask_deployment_type
            ;;
    esac
}

# Ask for Dexcom credentials
ask_dexcom_credentials() {
    print_section "Dexcom Share API Credentials"
    print_info "You'll need the username and password for your Dexcom account"
    print_info "These are the same credentials you use to log into the Dexcom mobile app"

    echo -n "Dexcom Username (email): "
    read -r DEXCOM_USERNAME

    if [[ -z "$DEXCOM_USERNAME" ]]; then
        print_error "Username cannot be empty"
        ask_dexcom_credentials
        return
    fi

    echo -n "Dexcom Password: "
    read -rs DEXCOM_PASSWORD
    echo ""

    if [[ -z "$DEXCOM_PASSWORD" ]]; then
        print_error "Password cannot be empty"
        ask_dexcom_credentials
        return
    fi

    print_success "Dexcom credentials captured"
}

# Ask for Dexcom region
ask_dexcom_region() {
    print_section "Dexcom Region"
    echo "1) United States (use_us=True)"
    echo "2) Europe/International (use_us=False)"
    echo -n "Select [1-2]: "
    read -r choice

    case $choice in
        1)
            DEXCOM_REGION="US"
            print_success "US servers selected"
            ;;
        2)
            DEXCOM_REGION="EU"
            print_warning "EU servers selected - collector.py will need modification"
            ;;
        *)
            print_error "Invalid selection"
            ask_dexcom_region
            ;;
    esac
}

# Ask for InfluxDB password
ask_influxdb_password() {
    print_section "InfluxDB Configuration"
    print_info "Set a password for InfluxDB admin user"
    echo -n "InfluxDB Password (press Enter for 'changeme'): "
    read -rs password
    echo ""

    if [[ -z "$password" ]]; then
        INFLUXDB_PASSWORD="changeme"
        print_warning "Using default password 'changeme' - change this in production!"
    else
        INFLUXDB_PASSWORD="$password"
    fi

    print_success "InfluxDB password set"
}

# Ask for Grafana password
ask_grafana_password() {
    print_section "Grafana Configuration"
    print_info "Set a password for Grafana admin user"
    echo -n "Grafana Admin Password (press Enter for 'admin'): "
    read -rs password
    echo ""

    if [[ -z "$password" ]]; then
        GRAFANA_PASSWORD="admin"
        print_warning "Using default password 'admin' - change this immediately after first login!"
    else
        GRAFANA_PASSWORD="$password"
    fi

    print_success "Grafana password set"
}

# Ask for collection interval
ask_collection_interval() {
    print_section "Collection Interval"
    print_info "How often should the collector fetch glucose readings?"
    print_info "Current value: 300 seconds (5 minutes)"
    echo -n "Enter interval in seconds (press Enter for default): "
    read -r interval

    if [[ -z "$interval" ]]; then
        COLLECTOR_INTERVAL=300
    elif ! [[ "$interval" =~ ^[0-9]+$ ]]; then
        print_error "Invalid input - must be a number"
        ask_collection_interval
        return
    else
        COLLECTOR_INTERVAL=$interval
    fi

    print_success "Collection interval set to $COLLECTOR_INTERVAL seconds"
}

# Create .env file for Docker
create_env_file() {
    print_section "Creating .env file"

    cat > .env << EOF
# Dexcom Credentials (from your Dexcom account)
DEXCOM_USERNAME=$DEXCOM_USERNAME
DEXCOM_PASSWORD=$DEXCOM_PASSWORD

# InfluxDB Configuration
INFLUXDB_PASSWORD=$INFLUXDB_PASSWORD

# Grafana Configuration
GRAFANA_PASSWORD=$GRAFANA_PASSWORD

# Collection Settings
COLLECTOR_INTERVAL=$COLLECTOR_INTERVAL

# Data Retention (optional, uncomment to use)
# INFLUXDB_RETENTION_DAYS=90
EOF

    chmod 600 .env
    print_success ".env file created (permissions: 600)"

    # Show warning
    print_warning "Keep .env file secure - it contains your Dexcom credentials!"
    print_warning "Never commit .env to git - it's in .gitignore for protection"
}

# Test Dexcom credentials
test_dexcom_credentials() {
    print_section "Testing Dexcom Credentials"

    # Create temporary Python script
    cat > /tmp/test_dexcom.py << EOF
#!/usr/bin/env python3
import sys
try:
    from pydexcom import Dexcom
    dexcom = Dexcom("$DEXCOM_USERNAME", "$DEXCOM_PASSWORD", use_us=True)
    reading = dexcom.get_current_glucose()
    print("SUCCESS")
    print(f"{reading.get('Value')} mg/dL")
except Exception as e:
    print("ERROR")
    print(str(e))
EOF

    # Check if pydexcom is available
    if ! python3 -c "import pydexcom" 2>/dev/null; then
        print_warning "pydexcom not installed - skipping credential test"
        print_info "Credentials will be tested when containers start"
        return
    fi

    echo -n "Testing... "
    result=$(python3 /tmp/test_dexcom.py 2>&1)
    status=$(echo "$result" | head -1)

    rm /tmp/test_dexcom.py

    if [[ "$status" == "SUCCESS" ]]; then
        reading=$(echo "$result" | tail -1)
        print_success "Credentials verified! Current glucose: $reading mg/dL"
    else
        error=$(echo "$result" | tail -1)
        print_error "Credential test failed: $error"
        echo -n "Continue anyway? (y/n): "
        read -r continue_choice
        if [[ ! "$continue_choice" =~ ^[Yy]$ ]]; then
            print_error "Setup cancelled"
            exit 1
        fi
    fi
}

# Docker setup summary
show_docker_setup_summary() {
    print_header "Docker Setup Summary"

    echo "Configuration:"
    echo "  Deployment Type: Docker"
    echo "  Dexcom Username: $DEXCOM_USERNAME"
    echo "  Dexcom Region: $DEXCOM_REGION"
    echo "  InfluxDB Password: $(echo "$INFLUXDB_PASSWORD" | sed 's/./**/g')"
    echo "  Grafana Password: $(echo "$GRAFANA_PASSWORD" | sed 's/./**/g')"
    echo "  Collection Interval: $COLLECTOR_INTERVAL seconds"
    echo ""
    echo "Next steps:"
    echo "  1. Start services: docker-compose up -d"
    echo "  2. Wait 2-3 minutes for services to start"
    echo "  3. Open Grafana: http://localhost:3000"
    echo "  4. Login with: admin / $GRAFANA_PASSWORD"
    echo "  5. Check 'Dexcom' dashboard for glucose readings"
    echo ""
    echo "For more information:"
    echo "  - README.md: General setup and features"
    echo "  - docs/troubleshooting.md: Common issues"
    echo "  - docs/customization.md: Dashboard customization"
}

# Bare metal setup summary
show_baremetal_setup_summary() {
    print_header "Bare Metal Setup Summary"

    echo "Configuration:"
    echo "  Deployment Type: Bare Metal"
    echo "  Dexcom Username: $DEXCOM_USERNAME"
    echo "  Dexcom Region: $DEXCOM_REGION"
    echo "  Collection Interval: $COLLECTOR_INTERVAL seconds"
    echo ""
    echo "Next steps:"
    echo "  1. Run: ./scripts/setup-bare-metal.sh"
    echo "  2. Run: ./scripts/setup-influxdb.sh"
    echo "  3. Run: ./scripts/setup-dexcom-collector.sh"
    echo "  4. Start services:"
    echo "     sudo systemctl start influxdb"
    echo "     sudo systemctl start grafana-server"
    echo "     sudo systemctl start dexcom-collector"
    echo "  5. Open Grafana: http://localhost:3000"
    echo ""
    echo "For more information:"
    echo "  - README.md: General setup and features"
    echo "  - docs/troubleshooting.md: Common issues"
    echo "  - docs/customization.md: Dashboard customization"
}

# Main setup flow
main() {
    print_header "Dexcom Grafana Dashboard Setup"

    print_info "This script will help you configure the dashboard"
    print_info "Press Ctrl+C at any time to cancel"
    echo ""

    # Check we're in project root
    check_project_root

    # Ask questions
    ask_deployment_type
    ask_dexcom_credentials
    ask_dexcom_region
    ask_influxdb_password
    ask_grafana_password
    ask_collection_interval

    echo ""
    print_section "Verifying Configuration"

    # Test credentials
    test_dexcom_credentials

    # Create files
    if [[ "$DEPLOYMENT_TYPE" == "docker" ]]; then
        create_env_file
    fi

    # Show summary
    if [[ "$DEPLOYMENT_TYPE" == "docker" ]]; then
        show_docker_setup_summary
    else
        show_baremetal_setup_summary
    fi

    echo ""
    print_success "Setup complete!"
}

# Run main function
main
