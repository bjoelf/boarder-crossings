#!/bin/bash
# Setup systemd timer for border crossing data collection
# This is a modern alternative to cron

SCRIPT_DIR="$( cd "$( dirname "${BASH_SOURCE[0]}" )" && pwd )"
FETCH_SCRIPT="$SCRIPT_DIR/fetch_polish.py"

# Check if virtual environment exists
if [ -f "$SCRIPT_DIR/venv/bin/python" ]; then
    PYTHON_PATH="$SCRIPT_DIR/venv/bin/python"
else
    PYTHON_PATH=$(which python3)
fi

SERVICE_FILE="$HOME/.config/systemd/user/border-fetch.service"
TIMER_FILE="$HOME/.config/systemd/user/border-fetch.timer"

# Create systemd user directory if it doesn't exist
mkdir -p "$HOME/.config/systemd/user"

echo "Choose fetch interval:"
echo "  1) Every hour (recommended)"
echo "  2) Every 2 hours"
echo ""
read -p "Enter your choice [1-2]: " choice

case $choice in
    2)
        TIMER_INTERVAL="2h"
        DESCRIPTION="every 2 hours"
        ;;
    *)
        TIMER_INTERVAL="1h"
        DESCRIPTION="every hour"
        ;;
esac

# Create service file
cat > "$SERVICE_FILE" << EOF
[Unit]
Description=Fetch Border Crossing Wait Times

[Service]
Type=oneshot
WorkingDirectory=$SCRIPT_DIR
ExecStart=$PYTHON_PATH $FETCH_SCRIPT
StandardOutput=append:$SCRIPT_DIR/systemd.log
StandardError=append:$SCRIPT_DIR/systemd.log
EOF

# Create timer file
cat > "$TIMER_FILE" << EOF
[Unit]
Description=Run border fetch $DESCRIPTION

[Timer]
OnBootSec=2min
OnUnitActiveSec=$TIMER_INTERVAL
AccuracySec=1min

[Install]
WantedBy=timers.target
EOF

# Reload systemd and enable the timer
systemctl --user daemon-reload
systemctl --user enable border-fetch.timer
systemctl --user start border-fetch.timer

echo ""
echo "✓ Systemd timer installed and started!"
echo ""
echo "The script will run $DESCRIPTION."
echo "Check logs at: $SCRIPT_DIR/systemd.log"
echo ""
echo "Useful commands:"
echo "  systemctl --user status border-fetch.timer   # Check timer status"
echo "  systemctl --user list-timers                 # List all timers"
echo "  systemctl --user stop border-fetch.timer     # Stop timer"
echo "  systemctl --user disable border-fetch.timer  # Disable timer"
echo "  journalctl --user -u border-fetch.service    # View service logs"
