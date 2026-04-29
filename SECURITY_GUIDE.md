# Security Guide for Internet Exposure

## ⚠️ Important Security Notice

**The current Flask development server should NOT be exposed to the internet.** 

Choose one of the following secure deployment options:

## 🔐 Option 1: VPN Access (RECOMMENDED - Most Secure)

### Tailscale (Easiest)

**On Raspberry Pi:**
```bash
curl -fsSL https://tailscale.com/install.sh | sh
sudo tailscale up
```

**On your devices (phone/laptop):**
- Install Tailscale app
- Sign in with same account
- Access dashboard via Tailscale IP (e.g., `http://100.x.x.x:5000`)

**Advantages:**
- ✅ No port forwarding needed
- ✅ Encrypted automatically
- ✅ No public IP exposure
- ✅ Access from anywhere
- ✅ Free for personal use

## 🌐 Option 2: Cloudflare Tunnel (Secure Public Access)

Free HTTPS access without opening ports.

**Setup:**
```bash
# On Raspberry Pi
curl -L https://github.com/cloudflare/cloudflared/releases/latest/download/cloudflared-linux-arm64 -o cloudflared
sudo mv cloudflared /usr/local/bin/
sudo chmod +x /usr/local/bin/cloudflared

# Login and create tunnel
cloudflared tunnel login
cloudflared tunnel create border-crossings
cloudflared tunnel route dns border-crossings border.yourdomain.com

# Create config
mkdir -p ~/.cloudflared
cat > ~/.cloudflared/config.yml << EOF
tunnel: <TUNNEL-ID>
credentials-file: /home/bjorn/.cloudflared/<TUNNEL-ID>.json

ingress:
  - hostname: border.yourdomain.com
    service: http://localhost:5000
  - service: http_status:404
EOF

# Install as service
sudo cloudflared service install
sudo systemctl start cloudflared
```

**Advantages:**
- ✅ Free HTTPS
- ✅ No port forwarding
- ✅ DDoS protection
- ✅ Custom domain

## 🔧 Option 3: Hardened Public Exposure

If you MUST expose directly to the internet:

### Step 1: System Hardening

```bash
# Update system
sudo apt update && sudo apt upgrade -y

# Install security tools
sudo apt install -y ufw fail2ban

# Configure firewall
sudo ufw default deny incoming
sudo ufw default allow outgoing
sudo ufw allow ssh
sudo ufw allow 5000/tcp
sudo ufw enable

# Configure fail2ban
sudo systemctl enable fail2ban
sudo systemctl start fail2ban
```

### Step 2: Install Production WSGI Server

```bash
cd ~/border-crossings
source venv/bin/activate
pip install gunicorn

# Test
gunicorn -w 2 -b 0.0.0.0:5000 webserver:app
```

Create systemd service:
```bash
sudo tee /etc/systemd/system/border-webserver.service > /dev/null << 'EOF'
[Unit]
Description=Border Crossing Dashboard Webserver
After=network.target

[Service]
Type=notify
User=bjorn
WorkingDirectory=/home/bjorn/border-crossings
Environment="PATH=/home/bjorn/border-crossings/venv/bin"
ExecStart=/home/bjorn/border-crossings/venv/bin/gunicorn -w 2 -b 0.0.0.0:5000 webserver:app
Restart=always
RestartSec=10

[Install]
WantedBy=multi-user.target
EOF

sudo systemctl daemon-reload
sudo systemctl restart border-webserver.service
```

### Step 3: Add HTTPS with Nginx + Let's Encrypt

```bash
sudo apt install -y nginx certbot python3-certbot-nginx

# Configure nginx
sudo tee /etc/nginx/sites-available/border-crossings > /dev/null << 'EOF'
server {
    listen 80;
    server_name yourdomain.com;  # Change this!

    location / {
        proxy_pass http://127.0.0.1:5000;
        proxy_set_header Host $host;
        proxy_set_header X-Real-IP $remote_addr;
        proxy_set_header X-Forwarded-For $proxy_add_x_forwarded_for;
    }
    
    # Rate limiting
    limit_req_zone $binary_remote_addr zone=api:10m rate=30r/m;
    limit_req zone=api burst=10;
}
EOF

sudo ln -s /etc/nginx/sites-available/border-crossings /etc/nginx/sites-enabled/
sudo nginx -t
sudo systemctl restart nginx

# Get SSL certificate (requires domain name)
sudo certbot --nginx -d yourdomain.com
```

### Step 4: Additional Hardening

```bash
# Disable password authentication (use SSH keys only)
sudo sed -i 's/#PasswordAuthentication yes/PasswordAuthentication no/' /etc/ssh/sshd_config
sudo systemctl restart sshd

# Keep system updated automatically
sudo apt install -y unattended-upgrades
sudo dpkg-reconfigure -plow unattended-upgrades
```

## 🔌 Port Forwarding on TP-Link Router

**Only do this if using Option 3!**

### Steps:

1. **Find Raspberry Pi MAC address:**
   ```bash
   ip addr show | grep link/ether
   ```

2. **Set Static IP (on router):**
   - Login to router: `http://192.168.0.1` or `http://tplinkwifi.net`
   - Go to: **Advanced → Network → DHCP Server → Address Reservation**
   - Add reservation for Pi's MAC → IP `192.168.0.111`

3. **Configure Port Forwarding:**
   - Go to: **Advanced → NAT Forwarding → Virtual Servers**
   - Click **Add**
   - **External Port**: 443 (HTTPS) or 80 (HTTP)
   - **Internal Port**: 80 (if using nginx) or 5000 (direct)
   - **Internal IP**: 192.168.0.111
   - **Protocol**: TCP
   - **Status**: Enabled

4. **Find your public IP:**
   ```bash
   curl ifconfig.me
   ```

5. **Test from outside:**
   - Use mobile data (not WiFi)
   - Visit `http://YOUR_PUBLIC_IP`

### TP-Link Router Screenshots Guide:
- Look for "NAT Forwarding" or "Port Forwarding" in Advanced settings
- Some models: Advanced → NAT → Port Forwarding
- Older models: Forwarding → Virtual Servers

## ⚡ Quick Security Checklist

Before exposing to internet:

- [ ] Using production WSGI server (gunicorn/waitress), NOT Flask dev server
- [ ] Configured firewall (ufw)
- [ ] Installed fail2ban
- [ ] Using HTTPS/SSL
- [ ] Set static IP on router
- [ ] Configured port forwarding correctly
- [ ] Tested from external network
- [ ] Set up automatic security updates
- [ ] Disabled password SSH (use keys only)
- [ ] Consider rate limiting
- [ ] Consider basic authentication

## 🚨 Risks of Public Exposure

Even with hardening:
- DDoS attacks possible
- Brute force attempts
- Vulnerability scanning
- Bandwidth consumption
- Raspberry Pi may be underpowered for public traffic

**Recommendation: Use VPN (Option 1) for personal/family access.**

## 📱 Mobile Access via VPN

With Tailscale installed:
- Works on iPhone/Android app stores
- Access anywhere with internet
- No router configuration needed
- More secure than public exposure
