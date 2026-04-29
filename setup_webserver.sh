#!/bin/bash
# Setup systemd service for border crossing webserver
# This runs as a persistent service on the Raspberry Pi

SCRIPT_DIR="$( cd "$( dirname "${BASH_SOURCE[0]}" )" && pwd )"
WEBSERVER_SCRIPT="$SCRIPT_DIR/webserver.py"

# Check if virtual environment exists
if [ -f "$SCRIPT_DIR/venv/bin/python" ]; then
    PYTHON_PATH="$SCRIPT_DIR/venv/bin/python"
else
    PYTHON_PATH=$(which python3)
fi

SERVICE_FILE="$HOME/.config/systemd/user/border-webserver.service"

# Create systemd user directory if it doesn't exist
mkdir -p "$HOME/.config/systemd/user"

# Create service file
cat > "$SERVICE_FILE" << EOF
[Unit]
Description=Border Crossing Dashboard Webserver
After=network.target

[Service]
Type=simple
WorkingDirectory=$SCRIPT_DIR
ExecStart=$PYTHON_PATH $WEBSERVER_SCRIPT
Restart=always
RestartSec=10
StandardOutput=append:$SCRIPT_DIR/webserver.log
StandardError=append:$SCRIPT_DIR/webserver.log

[Install]
WantedBy=default.target
EOF

# Reload systemd and enable the service
systemctl --user daemon-reload
systemctl --user enable border-webserver.service
systemctl --user start border-webserver.service

echo ""
echo "✓ Webserver service installed and started!"
echo ""
echo "The webserver is now running on port 5000"
echo "Access it at: http://<raspberry-pi-ip>:5000"
echo ""
echo "Check logs at: $SCRIPT_DIR/webserver.log"
echo ""
echo "Useful commands:"
echo "  systemctl --user status border-webserver.service   # Check status"
echo "  systemctl --user restart border-webserver.service  # Restart webserver"
echo "  systemctl --user stop border-webserver.service     # Stop webserver"
echo "  systemctl --user disable border-webserver.service  # Disable webserver"
echo "  journalctl --user -u border-webserver.service -f   # Follow logs"
