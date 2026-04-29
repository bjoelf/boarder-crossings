#!/bin/bash
# Quick remote diagnostics - run from your local machine
# Usage: ./quick_check_rpi.sh 192.168.0.111 bjorn

RPI_IP=$1
RPI_USER=$2

if [ -z "$RPI_IP" ] || [ -z "$RPI_USER" ]; then
    echo "Usage: $0 <rpi_ip> <rpi_user>"
    echo "Example: $0 192.168.0.111 bjorn"
    exit 1
fi

echo "🔍 Quick Remote Check of $RPI_USER@$RPI_IP"
echo "=========================================="
echo ""

# Copy and run diagnostic script
scp diagnose_rpi.sh fix_rpi_stability.sh $RPI_USER@$RPI_IP:/tmp/
ssh $RPI_USER@$RPI_IP "chmod +x /tmp/diagnose_rpi.sh /tmp/fix_rpi_stability.sh && /tmp/diagnose_rpi.sh"

echo ""
echo "━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━"
echo "💡 To apply fixes, run on the Pi:"
echo "   ssh $RPI_USER@$RPI_IP"
echo "   /tmp/fix_rpi_stability.sh"
echo "   sudo reboot"
