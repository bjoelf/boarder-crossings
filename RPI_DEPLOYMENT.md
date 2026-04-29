# Raspberry Pi Deployment Guide

## 🎯 Quick Deployment

### 1. Deploy to Raspberry Pi

```bash
chmod +x deploy_to_rpi.sh
./deploy_to_rpi.sh 192.168.0.101 pi
```

This will:
- ✅ Copy all files to the Pi
- ✅ Set up Python virtual environment
- ✅ Install systemd service and timer
- ✅ Enable automatic start on boot
- ✅ Start monitoring immediately

**Default settings:**
- Runs every **1 hour**
- Starts **5 minutes after boot** (waits for network)
- Auto-restarts on failure
- Logs to `~/border-crossings/service.log`

### 2. Check Status

```bash
chmod +x check_rpi_status.sh
./check_rpi_status.sh 192.168.0.101 pi
```

### 3. Download Data

```bash
chmod +x download_data.sh
./download_data.sh 192.168.0.101 pi
```

Downloaded data will be in `rpi_data/` directory.

---

## 🔧 Manual Commands (SSH to Pi)

```bash
# SSH into the Raspberry Pi
ssh pi@192.168.0.101

# Check timer status (should show when next run is)
sudo systemctl status border-crossings.timer

# Check service status
sudo systemctl status border-crossings.service

# View live logs
sudo journalctl -u border-crossings.service -f

# View output logs
tail -f ~/border-crossings/service.log

# View collected data
cat ~/border-crossings/border_crossings_data.csv

# Manually run once (for testing)
cd ~/border-crossings
source venv/bin/activate
python fetch_polish.py

# Restart the service
sudo systemctl restart border-crossings.timer

# Stop the service
sudo systemctl stop border-crossings.timer

# Disable auto-start on boot
sudo systemctl disable border-crossings.timer
```

---

## 📊 Plotting Data Locally

After downloading data from the Pi:

```bash
# On your local machine
source venv/bin/activate

# Plot the downloaded data
python plot_crossings.py --csv rpi_data/border_crossings_data.csv

# Or copy to main directory and plot
cp rpi_data/border_crossings_data.csv .
python plot_crossings.py
```

---

## 🔄 Reboot Tolerance

The systemd service is configured to survive reboots:

- **OnBootSec=5min**: Waits 5 minutes after boot before first run (allows network to stabilize)
- **Persistent=true**: If a scheduled run was missed during power-off, it runs on next boot
- **After=network-online.target**: Waits for network before starting
- **Wants=network-online.target**: Ensures network is available
- **Restart=on-failure**: Auto-restarts if the script crashes
- **RestartSec=60**: Waits 60 seconds before restart

**Test reboot:**
```bash
ssh pi@192.168.0.101
sudo reboot

# Wait a few minutes, then check
./check_rpi_status.sh
```

---

## 🛠️ Troubleshooting

### Service not running after deployment

```bash
ssh pi@192.168.0.101
sudo journalctl -u border-crossings.service -n 50
```

### Change fetch interval

Edit timer on the Pi:
```bash
ssh pi@192.168.0.101
sudo nano /etc/systemd/system/border-crossings.timer
```

Change `OnUnitActiveSec=1h` to:
- `OnUnitActiveSec=30m` for 30 minutes
- `OnUnitActiveSec=2h` for 2 hours
- `OnUnitActiveSec=3h` for 3 hours

Then reload:
```bash
sudo systemctl daemon-reload
sudo systemctl restart border-crossings.timer
```

### View Python errors

```bash
ssh pi@192.168.0.101
tail -50 ~/border-crossings/service.log
```

### Reinstall completely

```bash
ssh pi@192.168.0.101
sudo systemctl stop border-crossings.timer
sudo systemctl disable border-crossings.timer
sudo rm /etc/systemd/system/border-crossings.*
sudo systemctl daemon-reload
rm -rf ~/border-crossings

# Then redeploy
./deploy_to_rpi.sh
```

---

## 📱 Remote Access

### Access from anywhere on your LAN

From any computer on your network:
```bash
./check_rpi_status.sh 192.168.0.101 pi
./download_data.sh 192.168.0.101 pi
```

### Set up SSH key (no password needed)

```bash
# On your local machine
ssh-copy-id pi@192.168.0.101

# Now you can SSH without password
ssh pi@192.168.0.101
```

---

## 🎛️ Advanced Configuration

### Run on different schedule for different times of day

Edit `/etc/systemd/system/border-crossings.timer` on the Pi and add multiple `OnCalendar` entries:

```ini
[Timer]
# Run every hour from 8am to 8pm
OnCalendar=08,09,10,11,12,13,14,15,16,17,18,19,20:00:00
# Run every 3 hours at night
OnCalendar=00,03,06:00:00
Persistent=true
```

### Monitor multiple Raspberry Pis

Deploy to multiple Pis:
```bash
./deploy_to_rpi.sh 192.168.0.101 pi
./deploy_to_rpi.sh 192.168.0.102 pi
./deploy_to_rpi.sh 192.168.0.103 pi
```

Download and merge data:
```bash
./download_data.sh 192.168.0.101 pi
mv rpi_data/border_crossings_data.csv data_pi1.csv

./download_data.sh 192.168.0.102 pi
mv rpi_data/border_crossings_data.csv data_pi2.csv
```
