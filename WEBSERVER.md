# Border Crossing Dashboard Webserver

## 🌐 Overview

A Flask-based web dashboard that displays border crossing wait times with interactive charts showing:
- Current wait times for all crossings
- Average wait times by day of week
- Comparison of current vs. average wait times
- Real-time data updates

## 🚀 Quick Start

### Deploy to Raspberry Pi

The webserver is automatically deployed with the updated deployment script:

```bash
./deploy_to_rpi.sh 192.168.0.111 bjorn
```

This will:
- ✅ Deploy the Flask webserver
- ✅ Install Flask in the virtual environment
- ✅ Create systemd service for automatic startup
- ✅ Start the webserver on port 5000

### Access the Dashboard

Once deployed, open your web browser and navigate to:

```
http://192.168.0.111:5000
```

Replace `192.168.0.111` with your Raspberry Pi's IP address.

## 📊 Features

- **Live Data**: Displays the most recent wait time data
- **Statistics**: Shows min, max, and average wait times for each crossing
- **Daily Patterns**: Chart showing average wait times by day of week
- **Comparison View**: Bar chart comparing current vs. average wait times
- **Auto-refresh**: Dashboard updates every 5 minutes automatically
- **Responsive Design**: Works on desktop and mobile devices

## 🔧 Management Commands

### Check Webserver Status
```bash
ssh bjorn@192.168.0.111
sudo systemctl status border-webserver.service
```

### View Webserver Logs
```bash
ssh bjorn@192.168.0.111
tail -f ~/border-crossings/webserver.log
```

### Restart Webserver
```bash
ssh bjorn@192.168.0.111
sudo systemctl restart border-webserver.service
```

### Stop Webserver
```bash
ssh bjorn@192.168.0.111
sudo systemctl stop border-webserver.service
```

### Start Webserver
```bash
ssh bjorn@192.168.0.111
sudo systemctl start border-webserver.service
```

## 🔍 Troubleshooting

### Webserver not accessible

1. Check if the service is running:
   ```bash
   sudo systemctl status border-webserver.service
   ```

2. Check the logs for errors:
   ```bash
   tail -n 50 ~/border-crossings/webserver.log
   ```

3. Verify the port is listening:
   ```bash
   sudo netstat -tlnp | grep 5000
   ```

4. Check firewall (if enabled):
   ```bash
   sudo ufw status
   sudo ufw allow 5000/tcp  # if needed
   ```

### No data showing

1. Verify the CSV file exists and has data:
   ```bash
   cat ~/border-crossings/border_crossings_data.csv
   ```

2. Check if data collection is running:
   ```bash
   sudo systemctl status border-crossings.timer
   ```

### Python/Flask errors

1. Reinstall dependencies:
   ```bash
   cd ~/border-crossings
   source venv/bin/activate
   pip install -r requirements.txt
   ```

2. Restart the webserver after fixing issues

## 📁 Files

- `webserver.py` - Flask application
- `templates/dashboard.html` - Dashboard HTML template
- `setup_webserver.sh` - Manual setup script (optional)
- `webserver.log` - Application logs (on Raspberry Pi)

## 🔌 API Endpoints

The webserver provides REST API endpoints for programmatic access:

- `GET /` - Dashboard page
- `GET /api/current` - Current wait times (JSON)
- `GET /api/stats` - Statistics for all crossings (JSON)
- `GET /api/daily` - Daily patterns (JSON)
- `GET /api/weekly` - Weekly data (JSON)

Example:
```bash
curl http://192.168.0.111:5000/api/current
```

## 🎨 Customization

To change the update interval, edit [templates/dashboard.html](templates/dashboard.html):

```javascript
// Auto-refresh every 5 minutes (change the value)
setInterval(loadAllData, 5 * 60 * 1000);
```

To change the port, edit [webserver.py](webserver.py):

```python
app.run(host='0.0.0.0', port=5000, debug=False)
```

Then redeploy or restart the service.
