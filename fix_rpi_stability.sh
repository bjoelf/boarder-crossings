#!/bin/bash
# Fix common Raspberry Pi stability issues
# Run this ON the Raspberry Pi: ./fix_rpi_stability.sh

echo "🔧 Applying Raspberry Pi Stability Fixes"
echo "========================================="
echo ""

# Get current IP
CURRENT_IP=$(hostname -I | awk '{print $1}')
GATEWAY=$(ip route | grep default | awk '{print $3}')

echo "Current IP: $CURRENT_IP"
echo "Gateway: $GATEWAY"
echo ""

# Fix 1: Check Ethernet Connection
echo "1. Checking Ethernet Connection Quality..."
ETH_INTERFACE=$(ip link show | grep "eth0" | awk '{print $2}' | tr -d ':')
if [ -n "$ETH_INTERFACE" ]; then
    echo "✓ Ethernet interface: $ETH_INTERFACE"
    
    # Check link status
    if command -v ethtool &> /dev/null; then
        LINK_STATUS=$(sudo ethtool $ETH_INTERFACE 2>/dev/null | grep "Link detected")
        echo "   $LINK_STATUS"
        
        SPEED=$(sudo ethtool $ETH_INTERFACE 2>/dev/null | grep "Speed")
        echo "   $SPEED"
    else
        echo "   (Install ethtool for detailed info: sudo apt install ethtool)"
    fi
else
    echo "⚠️  No ethernet interface found"
fi
echo ""

# Fix 2: Set Static IP
echo "2. Setting Static IP (recommended)..."
read -p "   Set static IP? Your IP will be $CURRENT_IP (y/n): " -n 1 -r
echo ""
if [[ $REPLY =~ ^[Yy]$ ]]; then
    # Backup dhcpcd.conf
    sudo cp /etc/dhcpcd.conf /etc/dhcpcd.conf.backup
    
    # Add static IP configuration if not already present
    if ! grep -q "static ip_address=$CURRENT_IP" /etc/dhcpcd.conf 2>/dev/null; then
        echo "" | sudo tee -a /etc/dhcpcd.conf
        echo "# Static IP configuration" | sudo tee -a /etc/dhcpcd.conf
        echo "interface wlan0" | sudo tee -a /etc/dhcpcd.conf
        echo "static ip_address=$CURRENT_IP/24" | sudo tee -a /etc/dhcpcd.conf
        echo "static routers=$GATEWAY" | sudo tee -a /etc/dhcpcd.conf
        echo "static domain_name_servers=$GATEWAY 8.8.8.8" | sudo tee -a /etc/dhcpcd.conf
        
        # Also for ethernet
        echo "" | sudo tee -a /etc/dhcpcd.conf
        echo "interface eth0" | sudo tee -a /etc/dhcpcd.conf
        echo "static ip_address=$CURRENT_IP/24" | sudo tee -a /etc/dhcpcd.conf
        echo "static routers=$GATEWAY" | sudo tee -a /etc/dhcpcd.conf
        echo "static domain_name_servers=$GATEWAY 8.8.8.8" | sudo tee -a /etc/dhcpcd.conf
        
        echo "✓ Static IP configured: $CURRENT_IP"
        echo "   Reboot required to take effect"
    else
        echo "✓ Static IP already configured"
    fi
else
    echo "   Skipped static IP configuration"
fi
echo ""

# Fix 3: Increase SSH timeout
echo "3. Increasing SSH KeepAlive settings..."
if ! grep -q "ClientAliveInterval" /etc/ssh/sshd_config 2>/dev/null; then
    echo "ClientAliveInterval 60" | sudo tee -a /etc/ssh/sshd_config
    echo "ClientAliveCountMax 3" | sudo tee -a /etc/ssh/sshd_config
    sudo systemctl reload ssh
    echo "✓ SSH keepalive configured"
else
    echo "✓ SSH keepalive already configured"
fi
echo ""

# Fix 4: Disable unnecessary services to reduce load
echo "4. Checking for high CPU services..."
ps aux --sort=-%cpu | head -6
echo ""

# Fix 5: Check available memory
echo "5. Memory status:"
free -h
echo ""

# Fix 6: Ensure services start after network
echo "6. Ensuring border-crossings service waits for network..."
SERVICE_FILE="/etc/systemd/system/border-crossings.service"
if [ -f "$SERVICE_FILE" ]; then
    if ! grep -q "After=network-online.target" "$SERVICE_FILE"; then
        sudo sed -i '/\[Unit\]/a After=network-online.target\nWants=network-online.target' "$SERVICE_FILE"
        sudo systemctl daemon-reload
        echo "✓ Service configured to wait for network"
    else
        echo "✓ Service already waits for network"
    fi
else
    echo "⚠️  Service file not found - deploy first"
fi
echo ""

echo "━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━"
echo "✅ Stability fixes applied!"
echo ""
echo "Next steps:"
echo "  1. Reboot the Pi: sudo reboot"
echo "  2. Wait 2-3 minutes for it to boot"
echo "  3. Test connection: ping $CURRENT_IP"
echo "  4. SSH should work: ssh $(whoami)@$CURRENT_IP"
echo ""
echo "If still unstable after reboot:"
echo "  • Check power supply (use official 5V 3A adapter)"
echo "  • Test SD card: sudo badblocks -sv /dev/mmcblk0"
echo "  • Check temperature: vcgencmd measure_temp"
echo "  • Consider switching to ethernet instead of WiFi"
