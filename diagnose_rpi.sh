#!/bin/bash
# Diagnose and fix Raspberry Pi network stability issues
# Run this ON the Raspberry Pi after SSH login

echo "🔍 Raspberry Pi Network Stability Diagnostics"
echo "=============================================="
echo ""

echo "1️⃣  Current Network Status:"
echo "-------------------------"
hostname -I
ip addr show | grep "inet " | grep -v "127.0.0.1"
echo ""

echo "2️⃣  Ethernet Power Management:"
echo "------------------------------"
ETH_INTERFACE=$(ip link show | grep "eth0" | awk '{print $2}' | tr -d ':')
if [ -n "$ETH_INTERFACE" ]; then
    echo "✓ Using ethernet interface: $ETH_INTERFACE"
    ethtool $ETH_INTERFACE 2>/dev/null | grep -i "Link detected" || echo "   (ethtool not available)"
    
    # Check ethernet power management
    if command -v ethtool &> /dev/null; then
        WOL_STATUS=$(sudo ethtool $ETH_INTERFACE 2>/dev/null | grep "Wake-on")
        if [ -n "$WOL_STATUS" ]; then
            echo "   $WOL_STATUS"
        fi
    fi
else
    echo "⚠️  No ethernet interface found"
fi
echo ""

echo "3️⃣  DHCP vs Static IP:"
echo "---------------------"
if grep -q "static ip_address" /etc/dhcpcd.conf 2>/dev/null; then
    echo "✓ Static IP configured"
    grep "static ip_address" /etc/dhcpcd.conf
else
    echo "⚠️  Using DHCP - IP can change on reboot"
    echo "   Consider setting static IP (see fix script)"
fi
echo ""

echo "4️⃣  SSH Service Status:"
echo "----------------------"
sudo systemctl status ssh --no-pager | head -5
echo ""

echo "5️⃣  Recent System Errors:"
echo "------------------------"
sudo journalctl -p err -n 20 --no-pager | tail -10
echo ""

echo "6️⃣  Border Crossings Service Status:"
echo "-----------------------------------"
if systemctl --user is-active border-crossings.timer >/dev/null 2>&1; then
    echo "✓ Timer is running"
    systemctl --user status border-crossings.timer --no-pager | head -8
else
    echo "⚠️  Timer not running or not found"
fi
echo ""

echo "7️⃣  System Uptime and Load:"
echo "--------------------------"
uptime
echo ""

echo "8️⃣  Memory Status:"
echo "----------------"
free -h
echo ""

echo "9️⃣  SD Card Health (read errors can cause instability):"
echo "------------------------------------------------------"
dmesg | grep -i "mmcblk0" | tail -5 || echo "No SD card errors found"
echo ""

echo "🔟  Temperature (overheating can cause issues):"
echo "-----------------------------------------------"
if [ -f /sys/class/thermal/thermal_zone0/temp ]; then
    TEMP=$(cat /sys/class/thermal/thermal_zone0/temp)
    TEMP_C=$((TEMP/1000))
    echo "CPU Temperature: ${TEMP_C}°C"
    if [ $TEMP_C -gt 80 ]; then
        echo "⚠️  High temperature! Consider cooling."
    else
        echo "✓ Temperature OK"
    fi
else
    echo "Cannot read temperature"
fi
echo ""

echo "━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━"
echo "💡 Common Fixes:"
echo ""
echo "Run the fix_rpi_stability.sh script to apply these automatically"
