# Border Crossings Monitor - User Manual

## Quick Reference

### Check Service Health
```bash
./check_rpi_status.sh 192.168.0.111 bjorn
```
Shows:
- Timer status (is it running and when's the next collection?)
- Service status (last run results)
- Recent logs (any errors?)
- Data statistics (how many entries collected?)
- Disk usage

### Download Data
```bash
./download_data.sh 192.168.0.111 bjorn
```
Downloads the CSV file from the Pi to your local machine at:
`./rpi_data/border_crossings_data.csv`

### Plot the Data
```bash
source venv/bin/activate
python plot_crossings.py rpi_data/border_crossings_data.csv
```

Filter by time range:
```bash
# Last 24 hours
python plot_crossings.py rpi_data/border_crossings_data.csv --hours 24

# Last 7 days
python plot_crossings.py rpi_data/border_crossings_data.csv --hours 168
```

Filter by specific crossing:
```bash
python plot_crossings.py rpi_data/border_crossings_data.csv --crossing Medyka
```

## Detailed Commands

### 1. Monitor Service Health

**Command:**
```bash
./check_rpi_status.sh 192.168.0.111 bjorn
```

**What it shows:**

- **Timer Status** - Confirms the hourly timer is active and shows when next data collection will happen
- **Service Status** - Whether the last collection succeeded or failed
- **Recent Logs** - Last 20 log entries to diagnose any issues
- **Data Statistics** - Total number of data points collected
- **Sample Data** - Last 3 entries in the CSV file
- **Disk Usage** - How much space the project is using

**When to use:**
- Daily check to ensure everything is running
- After deploying updates
- If you suspect data collection stopped

**Expected output when healthy:**
```
✅ Timer: active (waiting)
✅ Next trigger: [timestamp]
✅ Total data entries: [number]
```

### 2. Download Collected Data

**Command:**
```bash
./download_data.sh 192.168.0.111 bjorn
```

**What it does:**
- Connects to the Raspberry Pi via SSH
- Downloads `border_crossings_data.csv` from `/home/bjorn/border-crossings/`
- Saves it locally to `rpi_data/border_crossings_data.csv`
- Shows file size and number of lines

**When to use:**
- Before analyzing or plotting data
- To backup data locally
- To check if new data has been collected

**Expected output:**
```
✅ Downloaded: border_crossings_data.csv
📊 Size: [bytes] | Lines: [count]
```

### 3. Visualize Data

**Command:**
```bash
python plot_crossings.py rpi_data/border_crossings_data.csv
```

**Options:**
- `--hours N` - Show only last N hours of data
- `--crossing NAME` - Show only specific border crossing (e.g., Medyka, Korczowa)

**Examples:**

Show all data:
```bash
python plot_crossings.py rpi_data/border_crossings_data.csv
```

Last 48 hours:
```bash
python plot_crossings.py rpi_data/border_crossings_data.csv --hours 48
```

Only Medyka crossing:
```bash
python plot_crossings.py rpi_data/border_crossings_data.csv --crossing Medyka
```

Last 24 hours of Korczowa:
```bash
python plot_crossings.py rpi_data/border_crossings_data.csv --hours 24 --crossing Korczowa
```

**What it shows:**
- Line graph with time on X-axis
- Wait time in minutes on Y-axis
- One line per border crossing
- Legend showing which color is which crossing

### 4. Run Manual Data Collection

If you want to trigger data collection immediately (without waiting for the timer):

```bash
ssh bjorn@192.168.0.111
cd border-crossings
source venv/bin/activate
python fetch_polish.py
```

This adds one new data point to the CSV file immediately.

## Troubleshooting

### Service Not Running

**Check:**
```bash
./check_rpi_status.sh 192.168.0.111 bjorn
```

**If timer is inactive:**
```bash
ssh bjorn@192.168.0.111
sudo systemctl start border-crossings.timer
sudo systemctl enable border-crossings.timer
```

### No New Data Being Collected

**Check logs for errors:**
```bash
ssh bjorn@192.168.0.111
journalctl -u border-crossings.service -n 50
```

**Test manually:**
```bash
ssh bjorn@192.168.0.111
cd border-crossings
source venv/bin/activate
python fetch_polish.py
```

If manual collection works but timer doesn't, restart the timer:
```bash
sudo systemctl restart border-crossings.timer
```

### Connection Issues

**If SSH times out:**
```bash
ping 192.168.0.111
```

**If Pi not responding:**
- Check if Pi is powered on (LED should be on)
- Check ethernet cable is connected
- Check router to confirm Pi IP hasn't changed (should be static at .111)

**If you need to find the Pi again:**
```bash
./find_rpi.sh
```

### Redeploy After Changes

If you modify `fetch_polish.py` or want to update the Pi:

```bash
./deploy_to_rpi.sh 192.168.0.111 bjorn
```

This will:
- Copy updated files to the Pi
- Reinstall dependencies
- Restart the service

## Data Format

The CSV file has this structure:

```csv
timestamp,Dorohusk,Zosin,Dołhobyczów,Hrebenne,Budomierz,Korczowa,Medyka,Malhowice
2026-04-08 18:59:40,120,0,0,180,60,120,180,
```

- **timestamp** - When the data was collected (YYYY-MM-DD HH:MM:SS)
- **Wait times** - Minutes trucks are waiting at each crossing
- Empty values mean no data available for that crossing at that time

## Maintenance Schedule

### Daily
```bash
./check_rpi_status.sh 192.168.0.111 bjorn
```
Quick health check (30 seconds)

### Weekly
```bash
./download_data.sh 192.168.0.111 bjorn
python plot_crossings.py rpi_data/border_crossings_data.csv --hours 168
```
Download and review week's data (2 minutes)

### Monthly
```bash
ssh bjorn@192.168.0.111
sudo apt update && sudo apt upgrade -y
sudo reboot
```
Update Pi system packages (10 minutes)

## Quick Tips

**Set up SSH keys to avoid typing password:**
```bash
./setup_ssh_key.sh 192.168.0.111 bjorn
```

**View data in terminal:**
```bash
tail rpi_data/border_crossings_data.csv
```

**Count total data points:**
```bash
wc -l < rpi_data/border_crossings_data.csv
```

**Check when data collection started:**
```bash
head -2 rpi_data/border_crossings_data.csv
```

**Check most recent data point:**
```bash
tail -1 rpi_data/border_crossings_data.csv
```

## Support Information

**Data Source:** https://granica.gov.pl/index_wait.php?p=u&v=en&k=w

**Collection Frequency:** Every hour

**Border Crossings Monitored:**
- Dorohusk (Poland-Belarus/Ukraine)
- Zosin
- Dołhobyczów
- Hrebenne
- Budomierz
- Korczowa
- Medyka
- Malhowice

**Data Type:** Truck wait times only (not buses or cars)

**Raspberry Pi Location:** 192.168.0.111 (static IP)

**Service Files:**
- `/etc/systemd/system/border-crossings.service`
- `/etc/systemd/system/border-crossings.timer`
- `/home/bjorn/border-crossings/` (project directory)
- `/home/bjorn/border-crossings/border_crossings_data.csv` (data file)
