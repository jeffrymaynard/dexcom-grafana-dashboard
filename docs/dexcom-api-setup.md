# Getting Dexcom Share API Credentials

This guide will walk you through obtaining the necessary credentials to use the Dexcom Share API with this dashboard.

## Prerequisites

- Dexcom G6, G7, or compatible CGM system
- Active Dexcom Follow or Dexcom Share feature enabled on your device
- Dexcom account (same username/password you use in the Dexcom mobile app)

## Step 1: Enable Dexcom Share (If Not Already Enabled)

### On Your CGM Device

1. Open the Dexcom app on your primary device
2. Tap the **hamburger menu** (three horizontal lines) in the top left
3. Select **Settings**
4. Go to **Share**
5. Ensure **Dexcom Share** is toggled **ON**
6. (Optional) Add a follower if you want someone else to view your data

### Note About Followers

If you have followers in your Dexcom account (such as a family member), be aware that:
- The Share API will only work with your primary account credentials
- Followers cannot use the API directly
- The API fetches only YOUR readings, not readings from accounts following you

## Step 2: Verify Your Credentials

Use your **Dexcom account username/email and password** - the same ones you use to log into the Dexcom mobile app.

### Important: Region Considerations

The collector currently uses US Dexcom servers (`use_us=True` in the code).

- **US/Canada users**: Use your normal Dexcom credentials
- **EU/International users**: May need to modify the collector code to use EU servers
  - Change `use_us=True` to `use_us=False` in `collector-configs/collector.py`
  - Ensure your Dexcom account is registered in that region

## Step 3: Test Your Credentials (Optional)

Before deploying the full system, you can test your credentials with a simple Python script:

```python
#!/usr/bin/env python3
from pydexcom import Dexcom

# Replace these with your actual credentials
username = "your.email@example.com"
password = "your_dexcom_password"

try:
    dexcom = Dexcom(username, password, use_us=True)
    reading = dexcom.get_current_glucose()
    print(f"Success! Current glucose: {reading['Value']} mg/dL")
    print(f"Full reading: {reading}")
except Exception as e:
    print(f"Error: {e}")
```

Run this script to verify your credentials work correctly.

## Step 4: Set Up Environment Variables

### For Docker Deployment

Create a `.env` file in the project root directory:

```bash
# .env file (NEVER commit this to git)
DEXCOM_USERNAME=your.email@example.com
DEXCOM_PASSWORD=your_dexcom_password
INFLUXDB_PASSWORD=your_influxdb_password
GRAFANA_PASSWORD=your_grafana_password
COLLECTOR_INTERVAL=300
```

### For Bare Metal Deployment

Edit `/etc/sysconfig/dexcom-collector` (or `/etc/default/dexcom-collector` on Debian/Ubuntu):

```bash
# /etc/sysconfig/dexcom-collector
DEXCOM_USERNAME=your.email@example.com
DEXCOM_PASSWORD=your_dexcom_password
INFLUXDB_HOST=localhost
INFLUXDB_PORT=8086
INFLUXDB_DATABASE=dexcom
COLLECTOR_INTERVAL=300
```

## Security Best Practices

### 1. Protect Your .env File

```bash
# Add to .gitignore (already included)
.env

# Set restrictive permissions
chmod 600 .env
```

### 2. Use Strong Passwords

- Change default InfluxDB and Grafana passwords immediately
- Use a password manager to securely store credentials
- Don't share .env files or systemd environment files with others

### 3. For Production Deployment

- Consider using a secrets management system (HashiCorp Vault, AWS Secrets Manager, etc.)
- Enable HTTPS/TLS for all network communication
- Enable authentication on InfluxDB (`INFLUXDB_HTTP_AUTH_ENABLED=true`)
- Restrict network access to dashboard to trusted networks only
- Use a reverse proxy (nginx, Traefik) for additional security

### 4. Credential Rotation

Periodically:
1. Change your Dexcom account password
2. Update the `.env` file or systemd configuration
3. Restart the collector service

```bash
# Docker
docker-compose restart dexcom-collector

# Systemd
sudo systemctl restart dexcom-collector
```

### 5. Password Change in Dexcom App

If you change your Dexcom password in the app:
1. The collector will fail to authenticate
2. Update your `.env` file or systemd configuration with the new password
3. Restart the collector
4. Check logs to confirm successful reconnection

## Troubleshooting

### "Invalid credentials" error

**Solutions:**
1. Verify you're using the correct email address (same as Dexcom app login)
2. Ensure your password is exactly correct (check for typos, special characters)
3. Confirm Dexcom Share is enabled in your app settings
4. Try logging into the Dexcom app manually to ensure account is working

### "Connection refused" error

**Solutions:**
1. Check your internet connection
2. Verify Dexcom servers are operational (check Dexcom app)
3. Ensure you're in a supported region
4. Check firewall rules aren't blocking outbound HTTPS

### "No readings returned" error

**Solutions:**
1. Ensure your CGM is actively transmitting
2. Check that you've had at least one successful reading sync to Dexcom servers
3. Verify Dexcom Share is still enabled
4. Check system time is correct (time sync issues can cause API errors)

### Different readings between app and dashboard

**Possible causes:**
1. Time zone differences in display
2. Collection interval means dashboard updates every 5 minutes, not real-time
3. Data synchronization delay between device and servers
4. Dashboard is showing local time while app shows a different timezone

## Region-Specific Notes

### United States & Canada
- Use `use_us=True` (default)
- Dexcom servers: `https://share2.dexcom.com`

### Europe, Middle East, Africa
- Modify collector to use `use_us=False`
- Dexcom servers: `https://shareus1.dexcom.com` or `https://shareus2.dexcom.com`

### Other Regions
- Check Dexcom's regional deployment documentation
- May require using a VPN to connect to US/EU servers

## FAQ

**Q: Is my password secure?**
A: Your password is only transmitted to Dexcom's official servers (HTTPS encrypted) and stored in your local environment configuration file. It's never sent to any third party.

**Q: Can multiple instances of this dashboard share the same Dexcom account?**
A: Yes, but only one should actively collect data at a time. Otherwise, you'll have duplicate entries in InfluxDB. Consider using a single central instance.

**Q: What if I want to stop using this dashboard?**
A: Simply stop the collector service or delete the container. Your Dexcom data remains on Dexcom servers. You can re-enable data collection anytime.

**Q: Can I use this with multiple Dexcom accounts?**
A: Not with a single deployment, but you could deploy multiple instances with different `DEXCOM_USERNAME` values and InfluxDB databases.

**Q: Does this work with Abbott Freestyle Libre or Medtronic CGMs?**
A: Not currently. This dashboard is specifically designed for Dexcom Share API. Other CGM providers have different APIs with different credential requirements.

## Need Help?

If you encounter issues:
1. Check the `docs/troubleshooting.md` file
2. Review the collector logs: `docker logs dexcom-collector` or `journalctl -u dexcom-collector`
3. Verify credentials are correctly set in your environment
4. Search for similar issues in GitHub Issues
