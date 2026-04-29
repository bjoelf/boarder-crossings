#!/bin/bash
# Download data from Raspberry Pi
# Usage: ./download_data.sh [pi_address] [pi_user]

RPI_HOST="${1:-192.168.0.101}"
RPI_USER="${2:-pi}"
REMOTE_DIR="/home/$RPI_USER/border-crossings"
LOCAL_DIR="$( cd "$( dirname "${BASH_SOURCE[0]}" )" && pwd )/rpi_data"

mkdir -p "$LOCAL_DIR"

echo "📥 Downloading data from Raspberry Pi..."
echo "Source: $RPI_USER@$RPI_HOST:$REMOTE_DIR"
echo "Destination: $LOCAL_DIR"
echo ""

# Download CSV and logs
scp "$RPI_USER@$RPI_HOST:$REMOTE_DIR/border_crossings_data.csv" "$LOCAL_DIR/" 2>/dev/null && \
    echo "✓ Downloaded border_crossings_data.csv"

scp "$RPI_USER@$RPI_HOST:$REMOTE_DIR/service.log" "$LOCAL_DIR/" 2>/dev/null && \
    echo "✓ Downloaded service.log"

scp "$RPI_USER@$RPI_HOST:$REMOTE_DIR/fetch_errors.log" "$LOCAL_DIR/" 2>/dev/null && \
    echo "✓ Downloaded fetch_errors.log"

echo ""
echo "Files saved to: $LOCAL_DIR"
echo ""

# Show recent data
if [ -f "$LOCAL_DIR/border_crossings_data.csv" ]; then
    echo "Recent data (last 5 entries):"
    tail -5 "$LOCAL_DIR/border_crossings_data.csv"
    echo ""
    echo "Total entries: $(wc -l < "$LOCAL_DIR/border_crossings_data.csv")"
fi
