#!/bin/bash
# Simple script to run the fetch in a loop manually (no cron needed)
# Useful for testing or if you prefer not to use cron

SCRIPT_DIR="$( cd "$( dirname "${BASH_SOURCE[0]}" )" && pwd )"
cd "$SCRIPT_DIR"

# Check if virtual environment exists
if [ -f "venv/bin/activate" ]; then
    source venv/bin/activate
else
    echo "⚠ Virtual environment not found. Run ./setup.sh first"
    exit 1
fi

# Default interval: 1 hour (3600 seconds)
INTERVAL=${1:-3600}

echo "Starting border crossing data collection..."
echo "Interval: $INTERVAL seconds ($(($INTERVAL / 60)) minutes)"
echo "Press Ctrl+C to stop"
echo ""

while true; do
    echo "========================================="
    echo "Fetching data at $(date)"
    echo "========================================="
    python3 fetch_polish.py
    echo ""
    echo "Next fetch in $(($INTERVAL / 60)) minutes ($(date -d "+$INTERVAL seconds" '+%H:%M:%S'))"
    echo ""
    sleep $INTERVAL
done
