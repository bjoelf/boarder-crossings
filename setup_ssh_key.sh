#!/bin/bash
# Setup SSH key authentication for Raspberry Pi
# This makes deployment passwordless and automated

RPI_HOST="${1:-192.168.0.111}"
RPI_USER="${2:-pi}"

echo "🔑 Setting up SSH key authentication"
echo "====================================="
echo "Target: $RPI_USER@$RPI_HOST"
echo ""

# Check if we already have an SSH key
if [ ! -f ~/.ssh/id_rsa ]; then
    echo "📝 No SSH key found. Creating one..."
    ssh-keygen -t rsa -b 4096 -N "" -f ~/.ssh/id_rsa
    echo "✓ SSH key created"
else
    echo "✓ SSH key already exists"
fi
echo ""

# Copy SSH key to Raspberry Pi
echo "📤 Copying SSH key to Raspberry Pi..."
echo "   You'll need to enter the Pi's password one last time"
echo ""

if ssh-copy-id -i ~/.ssh/id_rsa.pub "$RPI_USER@$RPI_HOST"; then
    echo ""
    echo "✅ SSH key installed successfully!"
    echo ""
    echo "Testing passwordless connection..."
    if ssh -o BatchMode=yes "$RPI_USER@$RPI_HOST" "echo '✓ Passwordless SSH works!'" 2>/dev/null; then
        echo ""
        echo "🎉 You can now deploy without password:"
        echo "   ./deploy_to_rpi.sh $RPI_HOST $RPI_USER"
    else
        echo "⚠ SSH key copied but test failed. Try deploying anyway."
    fi
else
    echo ""
    echo "❌ Failed to copy SSH key"
    echo ""
    echo "Common issues:"
    echo ""
    echo "1. Wrong password:"
    echo "   - Default Raspberry Pi OS password: 'raspberry'"
    echo "   - Ubuntu Server default password: 'ubuntu' (must change on first login)"
    echo ""
    echo "2. Wrong username:"
    echo "   - Raspberry Pi OS: 'pi'"
    echo "   - Ubuntu Server: 'ubuntu'"
    echo ""
    echo "3. Test different user:"
    echo "   ./setup_ssh_key.sh $RPI_HOST ubuntu"
    echo ""
    echo "4. Check from Pi directly:"
    echo "   - Connect keyboard/monitor to Pi"
    echo "   - Login and run: whoami"
    echo "   - Check SSH is enabled: sudo systemctl status ssh"
fi
