#!/bin/bash
# Deploy border crossing monitor to Raspberry Pi
# Usage: ./deploy_to_rpi.sh [pi_address] [pi_user]

set -e

# Configuration
RPI_HOST="${1:-192.168.0.101}"
RPI_USER="${2:-pi}"
REMOTE_DIR="/home/$RPI_USER/border-crossings"
LOCAL_DIR="$( cd "$( dirname "${BASH_SOURCE[0]}" )" && pwd )"

echo "🚀 Deploying Border Crossing Monitor to Raspberry Pi"
echo "=================================================="
echo "Target: $RPI_USER@$RPI_HOST"
echo "Remote directory: $REMOTE_DIR"
echo ""

# Test SSH connection
echo "📡 Testing SSH connection..."
if ! ssh -o ConnectTimeout=5 "$RPI_USER@$RPI_HOST" "echo 'Connection successful'"; then
    echo "❌ Cannot connect to $RPI_USER@$RPI_HOST"
    echo "   Make sure SSH is enabled and the IP is correct"
    exit 1
fi

echo "✓ SSH connection successful"
echo ""

# Create remote directory
echo "📁 Creating remote directory..."
ssh "$RPI_USER@$RPI_HOST" "mkdir -p $REMOTE_DIR"

# Copy necessary files
echo "📤 Copying files to Raspberry Pi..."
rsync -avz --progress \
    --exclude 'venv/' \
    --exclude '.git/' \
    --exclude '__pycache__/' \
    --exclude '*.pyc' \
    --exclude '*.log' \
    --exclude '*.csv' \
    --exclude '*.png' \
    --exclude 'debug_page*.html' \
    "$LOCAL_DIR/" "$RPI_USER@$RPI_HOST:$REMOTE_DIR/"

echo "✓ Files copied"
echo ""

# Run setup on Raspberry Pi
echo "⚙️  Setting up environment on Raspberry Pi..."
ssh "$RPI_USER@$RPI_HOST" "cd $REMOTE_DIR && bash setup.sh"

echo ""
echo "🔧 Installing systemd service..."

# Create systemd service on the Pi
ssh "$RPI_USER@$RPI_HOST" "bash -s" << 'ENDSSH'
cd ~/border-crossings

# Create systemd service file
sudo tee /etc/systemd/system/border-crossings.service > /dev/null << 'EOF'
[Unit]
Description=Border Crossing Wait Times Monitor
After=network-online.target
Wants=network-online.target

[Service]
Type=oneshot
User=$USER
WorkingDirectory=/home/$USER/border-crossings
ExecStart=/home/$USER/border-crossings/venv/bin/python /home/$USER/border-crossings/fetch_polish.py
StandardOutput=append:/home/$USER/border-crossings/service.log
StandardError=append:/home/$USER/border-crossings/service.log
Restart=on-failure
RestartSec=60

[Install]
WantedBy=multi-user.target
EOF

# Replace $USER with actual username
sudo sed -i "s/\$USER/$USER/g" /etc/systemd/system/border-crossings.service

# Create timer file
sudo tee /etc/systemd/system/border-crossings.timer > /dev/null << 'EOF'
[Unit]
Description=Run border crossings monitor every hour
After=network-online.target

[Timer]
OnBootSec=5min
OnUnitActiveSec=1h
AccuracySec=1min
Persistent=true

[Install]
WantedBy=timers.target
EOF

# Reload systemd, enable and start the timer
sudo systemctl daemon-reload
sudo systemctl enable border-crossings.timer
sudo systemctl start border-crossings.timer

# Show status
echo ""
echo "✓ Systemd service installed and started"
echo ""
echo "Service status:"
sudo systemctl status border-crossings.timer --no-pager

# Create webserver systemd service
echo ""
echo "Setting up webserver..."

sudo tee /etc/systemd/system/border-webserver.service > /dev/null << 'EOF'
[Unit]
Description=Border Crossing Dashboard Webserver
After=network-online.target
Wants=network-online.target

[Service]
Type=simple
User=$USER
WorkingDirectory=/home/$USER/border-crossings
ExecStart=/home/$USER/border-crossings/venv/bin/python /home/$USER/border-crossings/webserver.py
Restart=always
RestartSec=10
StandardOutput=append:/home/$USER/border-crossings/webserver.log
StandardError=append:/home/$USER/border-crossings/webserver.log

[Install]
WantedBy=multi-user.target
EOF

# Replace $USER with actual username
sudo sed -i "s/\$USER/$USER/g" /etc/systemd/system/border-webserver.service

# Reload systemd, enable and start webserver
sudo systemctl daemon-reload
sudo systemctl enable border-webserver.service
sudo systemctl restart border-webserver.service

echo "✓ Webserver service installed and started"
echo ""
echo "Webserver status:"
sudo systemctl status border-webserver.service --no-pager
ENDSSH

echo ""
echo "✅ Deployment complete!"
echo ""
echo "The monitor will:"
echo "  • Run every hour"
echo "  • Start automatically on boot (5 min after boot)"
echo "  • Restart on failure"
echo "  • Log to ~/border-crossings/service.log"
echo ""
echo "The webserver is running at:"
echo "  🌐 http://$RPI_HOST:5000"
echo ""
echo "Useful commands (run on the Raspberry Pi):"
echo "  ssh $RPI_USER@$RPI_HOST"
echo "  sudo systemctl status border-crossings.timer    # Check data collection timer"
echo "  sudo systemctl status border-webserver.service  # Check webserver status"
echo "  sudo journalctl -u border-crossings -f          # Follow data collection logs"
echo "  sudo journalctl -u border-webserver -f          # Follow webserver logs"
echo "  tail -f ~/border-crossings/service.log          # Follow data collection output"
echo "  tail -f ~/border-crossings/webserver.log        # Follow webserver output"
echo "  cat ~/border-crossings/border_crossings_data.csv # View data"
echo ""
echo "To retrieve data:"
echo "  scp $RPI_USER@$RPI_HOST:$REMOTE_DIR/border_crossings_data.csv ."
echo "  scp $RPI_USER@$RPI_HOST:$REMOTE_DIR/service.log ."
echo ""
echo "To restart webserver:"
echo "  ssh $RPI_USER@$RPI_HOST 'sudo systemctl restart border-webserver.service'"
