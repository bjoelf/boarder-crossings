#!/bin/bash
# Check status of border crossing monitor on Raspberry Pi
# Usage: ./check_rpi_status.sh [pi_address] [pi_user]

RPI_HOST="${1:-192.168.0.101}"
RPI_USER="${2:-pi}"

echo "🔍 Checking Border Crossing Monitor Status on Raspberry Pi"
echo "=========================================================="
echo "Target: $RPI_USER@$RPI_HOST"
echo ""

ssh "$RPI_USER@$RPI_HOST" "bash -s" << 'ENDSSH'
echo "📊 Timer Status:"
echo "================"
sudo systemctl status border-crossings.timer --no-pager | head -10
echo ""

echo "🔧 Service Status:"
echo "=================="
sudo systemctl status border-crossings.service --no-pager | head -10
echo ""

echo "📝 Recent Logs:"
echo "==============="
sudo journalctl -u border-crossings.service -n 20 --no-pager
echo ""

echo "📈 Data Statistics:"
echo "==================="
if [ -f ~/border-crossings/border_crossings_data.csv ]; then
    LINES=$(wc -l < ~/border-crossings/border_crossings_data.csv)
    echo "Total data entries: $((LINES - 1))"
    echo ""
    echo "Last 3 entries:"
    tail -3 ~/border-crossings/border_crossings_data.csv
else
    echo "No data file found yet"
fi

echo ""
echo "💾 Disk Usage:"
echo "=============="
du -sh ~/border-crossings/
ENDSSH
