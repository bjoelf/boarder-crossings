#!/bin/bash
# Setup script for macOS using launchd (macOS's task scheduler)

SCRIPT_DIR="$( cd "$( dirname "${BASH_SOURCE[0]}" )" && pwd )"
FETCH_SCRIPT="$SCRIPT_DIR/fetch_polish.py"

# Check if we're on macOS
if [[ "$OSTYPE" != "darwin"* ]]; then
    echo "❌ This script is for macOS only."
    echo "For Linux, use setup_cron.sh or setup_systemd.sh"
    exit 1
fi

# Check if virtual environment exists
if [ -f "$SCRIPT_DIR/venv/bin/python" ]; then
    PYTHON_PATH="$SCRIPT_DIR/venv/bin/python"
    echo "✓ Using virtual environment Python"
else
    PYTHON_PATH=$(which python3)
    echo "⚠ Virtual environment not found, using system Python"
    echo "  Run ./setup.sh first for a cleaner setup"
fi

echo ""
echo "Border crossing data is updated 8 times daily on the website."
echo "Choose how often to fetch the data:"
echo ""
echo "  1) Every hour (recommended)"
echo "  2) Every 2 hours"
echo "  3) Every 3 hours"
echo ""
read -p "Enter your choice [1-3]: " choice

case $choice in
    2)
        INTERVAL=7200
        DESCRIPTION="every 2 hours"
        ;;
    3)
        INTERVAL=10800
        DESCRIPTION="every 3 hours"
        ;;
    *)
        INTERVAL=3600
        DESCRIPTION="every hour"
        ;;
esac

# Create LaunchAgents directory if it doesn't exist
LAUNCH_AGENTS_DIR="$HOME/Library/LaunchAgents"
mkdir -p "$LAUNCH_AGENTS_DIR"

PLIST_FILE="$LAUNCH_AGENTS_DIR/com.bordercrossings.fetch.plist"

# Create the plist file
cat > "$PLIST_FILE" << EOF
<?xml version="1.0" encoding="UTF-8"?>
<!DOCTYPE plist PUBLIC "-//Apple//DTD PLIST 1.0//EN" "http://www.apple.com/DTDs/PropertyList-1.0.dtd">
<plist version="1.0">
<dict>
    <key>Label</key>
    <string>com.bordercrossings.fetch</string>
    
    <key>ProgramArguments</key>
    <array>
        <string>$PYTHON_PATH</string>
        <string>$FETCH_SCRIPT</string>
    </array>
    
    <key>WorkingDirectory</key>
    <string>$SCRIPT_DIR</string>
    
    <key>StartInterval</key>
    <integer>$INTERVAL</integer>
    
    <key>RunAtLoad</key>
    <true/>
    
    <key>StandardOutPath</key>
    <string>$SCRIPT_DIR/launchd.log</string>
    
    <key>StandardErrorPath</key>
    <string>$SCRIPT_DIR/launchd.log</string>
    
    <key>EnvironmentVariables</key>
    <dict>
        <key>PATH</key>
        <string>/usr/local/bin:/usr/bin:/bin:/usr/sbin:/sbin</string>
    </dict>
</dict>
</plist>
EOF

# Unload if already loaded (ignore errors)
launchctl unload "$PLIST_FILE" 2>/dev/null || true

# Load the new configuration
launchctl load "$PLIST_FILE"

echo ""
echo "✓ macOS launchd job installed and started!"
echo ""
echo "The script will run $DESCRIPTION."
echo "Check logs at: $SCRIPT_DIR/launchd.log"
echo ""
echo "Useful commands:"
echo "  launchctl list | grep bordercrossings    # Check if running"
echo "  tail -f $SCRIPT_DIR/launchd.log          # Watch logs"
echo "  launchctl unload $PLIST_FILE             # Stop the job"
echo "  launchctl load $PLIST_FILE               # Start the job"
echo "  rm $PLIST_FILE                           # Remove completely"
echo ""
echo "The job will run on startup and $DESCRIPTION thereafter."
