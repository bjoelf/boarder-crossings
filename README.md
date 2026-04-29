# Border Crossing Wait Time Tracker

Track Polish border crossing wait times automatically and visualize trends over time.

## 🍓 Quick Deployment to Raspberry Pi

**One-command deployment with automatic reboot tolerance:**

```bash
./deploy_to_rpi.sh 192.168.0.101 pi
```

This sets up everything on your Raspberry Pi with systemd for production reliability.  
See [RPI_DEPLOYMENT.md](RPI_DEPLOYMENT.md) for full details.

---

## 💻 Local Setup

For running on your local machine (macOS or Linux):

## Quick Start

### 1. Set Up Virtual Environment & Install Dependencies

```bash
# Automated setup (recommended)
chmod +x setup.sh
./setup.sh

# Then activate the environment
source venv/bin/activate
```

**OR manually:**

```bash
# Create virtual environment
python3 -m venv venv

# Activate it
source venv/bin/activate

# Install dependencies
pip install -r requirements.txt
```

### 2. Test the Fetcher

```bash
python fetch_polish.py
```

This will fetch current wait times and save them to `border_crossings_data.csv`.

### 3. Set Up Automatic Collection

**Note:** The border crossing page updates 8 times daily, so collecting data every 1-2 hours is optimal.

**macOS (Using launchd)**

```bash
chmod +x setup_macos.sh
./setup_macos.sh
```

Choose every 1, 2, or 3 hours. Runs automatically on login.

**Linux - Option A: Using Cron (Traditional, Works Everywhere)**

```bash
chmod +x setup_cron.sh
./setup_cron.sh
```

Prompts you to choose: every hour, every 2 hours, every 3 hours, or custom interval.

**Linux - Option B: Using Systemd Timer (Modern, Better Logging)**

```bash
chmod +x setup_systemd.sh
./setup_systemd.sh
```

Choose every hour or every 2 hours. Better for viewing logs and status.

**Any OS - Manual Loop (Good for Testing)**

```bash
chmod +x run_once.sh

# Run every hour (default)
./run_once.sh

# Run every 2 hours (7200 seconds)
./run_once.sh 7200

# Run every 30 minutes (1800 seconds)
./run_once.sh 1800
```

Keeps terminal open and runs in a loop. Press Ctrl+C to stop.

### 4. Plot the Data

After collecting data for a few hours:

```bash
# Make sure virtual environment is activated
source venv/bin/activate

# Plot last 24 hours
python plot_crossings.py

# Plot last 12 hours
python3 plot_crossings.py --hours 12

# Plot specific crossing
python3 plot_crossings.py --crossing "Medyka"
```

## Files Generated

- **border_crossings_data.csv** - All historical data in CSV format (wide format, one column per crossing)
- **fetch_errors.log** - Any errors encountered during fetching
- **cron.log** - Output from scheduled runs (Linux cron)
- **systemd.log** - Output from systemd timer (Linux)
- **launchd.log** - Output from launchd (macOS)
- **debug_page.html** - Saved if page structure changes (for debugging)
- **border_wait_times_plot_*.png** - Generated charts

## Manual Scheduling Alternatives

### Cron Schedule Examples

Edit your crontab: `crontab -e`

```bash
# Every hour on the hour
0 * * * * cd /home/bjorn/dev/boarder-crossings && ./venv/bin/python fetch_polish.py >> cron.log 2>&1

# Every 2 hours
0 */2 * * * cd /home/bjorn/dev/boarder-crossings && ./venv/bin/python fetch_polish.py >> cron.log 2>&1

# Every 90 minutes (at :00 and :30, alternating 1.5h)
0,30 * * * * cd /home/bjorn/dev/boarder-crossings && ./venv/bin/python fetch_polish.py >> cron.log 2>&1

# Every hour during work hours (9am-5pm)
0 9-17 * * * cd /home/bjorn/dev/boarder-crossings && ./venv/bin/python fetch_polish.py >> cron.log 2>&1

# Every 3 hours
0 */3 * * * cd /home/bjorn/dev/boarder-crossings && ./venv/bin/python fetch_polish.py >> cron.log 2>&1
```

### Systemd Timer (More Modern)

See `setup_systemd.sh` or manually create timer files as shown above.

## Viewing the Data

### CSV File (Manual Inspection)

Open `border_crossings_data.csv` in any spreadsheet application (Excel, LibreOffice Calc, etc.)

### Command Line

```bash
# View latest entries
tail -20 border_crossings_data.csv

# Filter specific crossing
grep "Medyka" border_crossings_data.csv

# Count total records
wc -l border_crossings_data.csv
```

### Web Dashboard (Optional)

For a live dashboard, you could set up a simple web interface or use tools like Grafana.

## Troubleshooting

**No data collected?**
- Check `debug_page.html` to see what was fetched
- The website structure may have changed - update selectors in `fetch_polish.py`

**Cron job not running?**
- Check: `tail -f cron.log`
- Verify cron is active: `systemctl status cron`
- Check crontab: `crontab -l`

**Plot not showing?**
- Ensure you have collected data first
- Check CSV file exists and has data
- Install matplotlib: `pip install matplotlib`

## Dformat (wide format, easy for spreadsheets and plotting):
- **timestamp**: When the data was collected (YYYY-MM-DD HH:MM:SS)
- **One column per crossing**: Dorohusk, Zosin, Dołhobyczów, Hrebenne, Budomierz, Korczowa, Medyka, Malhowice
- **Values**: Wait time in minutes for trucks only

Example:
```csv
timestamp,Dorohusk,Zosin,Dołhobyczów,Hrebenne,Budomierz,Korczowa,Medyka,Malhowice
2026-03-14 14:00:00,1020,60,120,480,0,780,300,
2026-03-14 15:00:00,960,90,150,420,0,720,240,
```
- **wait_time**: Raw wait time text from website
- **wait_minutes**: Numeric wait time in minutes (for plotting)

## Customization

Edit `fetch_polish.py` to:
- Change the URL or add multiple pages
- Adjust parsing logic if website structure changes
- Add more data fields

Edit cron schedule:
```bash
crontab -e
```

Common intervals:
- `*/15 * * * *` - Every 15 minutes
- `*/30 * * * *` - Every 30 minutes
- `0 * * * *` - Every hour
- `0 */2 * * *` - Every 2 hours
