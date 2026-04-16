#!/bin/bash

# Dexcom Grafana Dashboard - InfluxDB Setup Script
# Initializes the InfluxDB database and retention policies

set -e

# Colors
RED='\033[0;31m'
GREEN='\033[0;32m'
YELLOW='\033[1;33m'
BLUE='\033[0;34m'
NC='\033[0m'

print_section() {
    echo -e "\n${YELLOW}→ $1${NC}"
}

print_success() {
    echo -e "${GREEN}✓ $1${NC}"
}

print_error() {
    echo -e "${RED}✗ $1${NC}"
}

print_info() {
    echo -e "${BLUE}ℹ $1${NC}"
}

# Check if InfluxDB is accessible
check_influxdb() {
    print_section "Checking InfluxDB Connection"

    if ! command -v influx &> /dev/null; then
        print_error "InfluxDB CLI not found"
        print_info "Install InfluxDB or check PATH"
        exit 1
    fi

    if ! curl -s http://localhost:8086/ping > /dev/null 2>&1; then
        print_error "Cannot connect to InfluxDB at localhost:8086"
        print_info "Make sure InfluxDB is running: systemctl start influxdb"
        exit 1
    fi

    print_success "Connected to InfluxDB"
}

# Create database
create_database() {
    print_section "Creating InfluxDB Database"

    influx -execute "CREATE DATABASE IF NOT EXISTS dexcom"
    print_success "Database 'dexcom' created"
}

# Create retention policies
create_retention_policies() {
    print_section "Setting Up Retention Policies"

    # Default retention policy: 30 days
    influx -database dexcom -execute "CREATE RETENTION POLICY \"30days\" ON \"dexcom\" DURATION 30d REPLICATION 1 DEFAULT"
    print_success "Default retention policy: 30 days"

    # Alternative policies (commented out)
    # To use these, uncomment and run manually:
    # 90 days: CREATE RETENTION POLICY \"90days\" ON \"dexcom\" DURATION 90d REPLICATION 1
    # 1 year: CREATE RETENTION POLICY \"1year\" ON \"dexcom\" DURATION 365d REPLICATION 1
    # Infinite: CREATE RETENTION POLICY \"infinite\" ON \"dexcom\" DURATION INF REPLICATION 1

    print_info "Retention policy set to 30 days"
    print_info "Older data will be automatically deleted"
    print_info "To change: influx -database dexcom -execute \"ALTER RETENTION POLICY 30days ON dexcom DURATION 90d\""
}

# Create continuous queries for downsampling (optional)
create_continuous_queries() {
    print_section "Continuous Queries (Optional)"

    echo "Create continuous queries for data downsampling? (y/n) [n]: "
    read -r choice

    if [[ "$choice" == "y" ]]; then
        print_info "Creating hourly downsampled data..."

        # Create a separate measurement for downsampled data
        influx -database dexcom -execute "CREATE CONTINUOUS QUERY \"cq_1h_avg\" ON \"dexcom\" RESAMPLE EVERY 1h BEGIN SELECT mean(\"glucose_value\") as \"glucose_value\", mean(\"variance\") as \"variance\" INTO \"dexcom_1h\" FROM \"dexcom\" GROUP BY time(1h), * END"

        print_success "Continuous query created"
        print_info "Hourly averages will be stored in 'dexcom_1h' measurement"
    fi
}

# Show database info
show_database_info() {
    print_section "InfluxDB Database Information"

    echo ""
    echo "Database: dexcom"
    echo ""

    echo "Retention Policies:"
    influx -database dexcom -execute "SHOW RETENTION POLICIES"

    echo ""
    echo "Continuous Queries:"
    influx -database dexcom -execute "SHOW CONTINUOUS QUERIES"

    echo ""
    echo "Measurements:"
    influx -database dexcom -execute "SHOW MEASUREMENTS"
}

# Verify setup
verify_setup() {
    print_section "Verifying Setup"

    # Check if database exists
    if influx -execute "SHOW DATABASES" | grep -q "dexcom"; then
        print_success "Database 'dexcom' exists"
    else
        print_error "Database 'dexcom' not found"
        exit 1
    fi

    # Check retention policy
    if influx -database dexcom -execute "SHOW RETENTION POLICIES" | grep -q "30days"; then
        print_success "Retention policy configured"
    else
        print_error "Retention policy not found"
        exit 1
    fi

    print_success "InfluxDB setup verified"
}

# Show summary
show_summary() {
    echo ""
    echo -e "${BLUE}========================================${NC}"
    echo -e "${BLUE}InfluxDB Setup Complete${NC}"
    echo -e "${BLUE}========================================${NC}"
    echo ""
    echo "Configuration:"
    echo "  Database: dexcom"
    echo "  Retention: 30 days (automatic deletion of older data)"
    echo "  Write access: No authentication (configure in production)"
    echo ""
    echo "Next steps:"
    echo "  1. Copy dashboard to Grafana:"
    echo "     sudo cp dexcom-dashboard.json /var/lib/grafana/dashboards/"
    echo ""
    echo "  2. Setup provisioning:"
    echo "     sudo mkdir -p /etc/grafana/provisioning/datasources"
    echo "     sudo mkdir -p /etc/grafana/provisioning/dashboards"
    echo "     sudo cp provisioning/datasources/datasources.yml /etc/grafana/provisioning/datasources/"
    echo "     sudo cp provisioning/dashboards/dashboards.yml /etc/grafana/provisioning/dashboards/"
    echo ""
    echo "  3. Modify datasources.yml if needed"
    echo ""
    echo "  4. Setup collector service:"
    echo "     sudo ./scripts/setup-dexcom-collector.sh"
    echo ""
    echo "  5. Restart Grafana:"
    echo "     sudo systemctl restart grafana-server"
    echo ""
    echo "View InfluxDB data:"
    echo "  influx"
    echo "  > USE dexcom"
    echo "  > SELECT * FROM dexcom LIMIT 10"
    echo ""
}

# Main
main() {
    echo ""
    echo -e "${BLUE}========================================${NC}"
    echo -e "${BLUE}Dexcom Grafana Dashboard - InfluxDB Setup${NC}"
    echo -e "${BLUE}========================================${NC}"
    echo ""

    # Check InfluxDB is accessible
    check_influxdb

    # Create database
    create_database

    # Setup retention policies
    create_retention_policies

    # Optional continuous queries
    create_continuous_queries

    # Show database info
    show_database_info

    # Verify setup
    verify_setup

    # Show summary
    show_summary
}

# Run main
main
