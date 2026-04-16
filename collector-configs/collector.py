#!/usr/bin/env python3
"""
Dexcom Share API Collector
Fetches real-time CGM readings from Dexcom Share API and stores in InfluxDB
"""

import os
import json
import time
import logging
from datetime import datetime, timedelta
from influxdb import InfluxDBClient
from pydexcom import Dexcom

# Configure logging
logging.basicConfig(
    level=logging.INFO,
    format='%(asctime)s - %(levelname)s - %(message)s'
)
logger = logging.getLogger(__name__)

# Configuration from environment
DEXCOM_USERNAME = os.getenv('DEXCOM_USERNAME')
DEXCOM_PASSWORD = os.getenv('DEXCOM_PASSWORD')
INFLUXDB_HOST = os.getenv('INFLUXDB_HOST', 'localhost')
INFLUXDB_PORT = int(os.getenv('INFLUXDB_PORT', 8086))
INFLUXDB_DATABASE = os.getenv('INFLUXDB_DATABASE', 'dexcom')
COLLECTOR_INTERVAL = int(os.getenv('COLLECTOR_INTERVAL', 300))  # 5 minutes
STATE_FILE = '/opt/dexcom-collector/data/state.json'

if not DEXCOM_USERNAME or not DEXCOM_PASSWORD:
    logger.error("DEXCOM_USERNAME and DEXCOM_PASSWORD environment variables required")
    exit(1)

def load_state():
    """Load collector state (last fetch time)"""
    if os.path.exists(STATE_FILE):
        try:
            with open(STATE_FILE, 'r') as f:
                return json.load(f)
        except:
            pass
    return {"last_fetched": None}

def save_state(state):
    """Save collector state"""
    os.makedirs(os.path.dirname(STATE_FILE), exist_ok=True)
    with open(STATE_FILE, 'w') as f:
        json.dump(state, f)

def get_glucose_readings():
    """Fetch current glucose reading from Dexcom Share API"""
    try:
        dexcom = Dexcom(DEXCOM_USERNAME, DEXCOM_PASSWORD, use_us=True)
        reading = dexcom.get_current_glucose()
        return reading
    except Exception as e:
        logger.error(f"Error fetching glucose reading: {e}")
        return None

def write_to_influxdb(client, reading):
    """Write glucose reading to InfluxDB"""
    if not reading:
        return False

    try:
        # Parse timestamp
        timestamp = reading.get('DateTime', '')
        if timestamp:
            # Remove milliseconds and Z suffix
            timestamp = timestamp.rstrip('Z').split('.')[0]
            dt = datetime.fromisoformat(timestamp)
        else:
            dt = datetime.utcnow()

        # Prepare InfluxDB point
        point = {
            "measurement": "dexcom",
            "time": dt.isoformat() + 'Z',
            "tags": {
                "source": "dexcom_share"
            },
            "fields": {
                "glucose_value": float(reading.get('Value', 0)),
                "trend_arrow": str(reading.get('Trend', 'NONE')),
            }
        }

        # Write to InfluxDB
        client.write_points([point])
        logger.info(f"Wrote glucose reading: {reading.get('Value')} mg/dL")
        return True
    except Exception as e:
        logger.error(f"Error writing to InfluxDB: {e}")
        return False

def main():
    """Main collector loop"""
    logger.info(f"Starting Dexcom collector (interval: {COLLECTOR_INTERVAL}s)")
    logger.info(f"InfluxDB: {INFLUXDB_HOST}:{INFLUXDB_PORT}/{INFLUXDB_DATABASE}")

    # Connect to InfluxDB
    try:
        client = InfluxDBClient(
            host=INFLUXDB_HOST,
            port=INFLUXDB_PORT,
            database=INFLUXDB_DATABASE
        )
        client.ping()
        logger.info("Connected to InfluxDB")
    except Exception as e:
        logger.error(f"Failed to connect to InfluxDB: {e}")
        exit(1)

    # Load state
    state = load_state()

    # Main loop
    while True:
        try:
            logger.info("Fetching glucose reading...")
            reading = get_glucose_readings()

            if reading:
                if write_to_influxdb(client, reading):
                    state['last_fetched'] = datetime.utcnow().isoformat()
                    save_state(state)
            else:
                logger.warning("No glucose reading returned")

            # Wait for next collection
            time.sleep(COLLECTOR_INTERVAL)

        except KeyboardInterrupt:
            logger.info("Shutting down...")
            break
        except Exception as e:
            logger.error(f"Unexpected error: {e}")
            time.sleep(COLLECTOR_INTERVAL)

if __name__ == '__main__':
    main()
