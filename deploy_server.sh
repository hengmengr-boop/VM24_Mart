#!/bin/bash
# ========================================================
# Live Production Server Deployment Script
# Domain: https://www.vm24onlinemart.com/
# OS: Ubuntu 22.04 / Debian
# ========================================================

set -e

DOMAIN="vm24onlinemart.com"
WWW_DOMAIN="www.vm24onlinemart.com"
WEB_ROOT="/var/www/$DOMAIN/html"
BACKEND_DIR="/var/www/$DOMAIN/backend"

echo "========================================================"
echo "Starting Production Setup for https://$WWW_DOMAIN"
echo "========================================================"

# 1. Update system & install Node.js 20, Nginx, Certbot
echo "[1/5] Installing system dependencies..."
sudo apt update && sudo apt upgrade -y
sudo apt install -y curl build-essential nginx certbot python3-certbot-nginx mongodb

# Install Node.js 20 LTS
if ! command -v node &> /dev/null; then
    curl -fsSL https://deb.nodesource.com/setup_20.x | sudo -E bash -
    sudo apt install -y nodejs
fi

# Install PM2 globally
sudo npm install -g pm2

# 2. Create web directory structure
echo "[2/5] Creating directory structure..."
sudo mkdir -p $WEB_ROOT
sudo mkdir -p $BACKEND_DIR
sudo chown -R $USER:$USER /var/www/$DOMAIN

# 3. Setup Nginx Configuration
echo "[3/5] Configuring Nginx..."
cat << 'EOF' | sudo tee /etc/nginx/sites-available/$DOMAIN
server {
    listen 80;
    server_name vm24onlinemart.com www.vm24onlinemart.com;

    root /var/www/vm24onlinemart.com/html;
    index index.html;

    location / {
        try_files $uri $uri/ /index.html;
    }

    location /api/ {
        proxy_pass http://127.0.0.1:5000/api/;
        proxy_http_version 1.1;
        proxy_set_header Upgrade $http_upgrade;
        proxy_set_header Connection 'upgrade';
        proxy_set_header Host $host;
        proxy_cache_bypass $http_upgrade;
        proxy_set_header X-Real-IP $remote_addr;
        proxy_set_header X-Forwarded-For $proxy_add_x_forwarded_for;
        proxy_set_header X-Forwarded-Proto $scheme;
    }

    location /uploads/ {
        proxy_pass http://127.0.0.1:5000/uploads/;
        expires 30d;
        add_header Cache-Control "public, no-transform";
    }
}
EOF

# Enable site in Nginx
sudo ln -sf /etc/nginx/sites-available/$DOMAIN /etc/nginx/sites-enabled/
sudo rm -f /etc/nginx/sites-enabled/default
sudo nginx -t
sudo systemctl reload nginx

# 4. Setup SSL with Certbot
echo "[4/5] Generating Free Let's Encrypt SSL Certificate..."
sudo certbot --nginx -d $DOMAIN -d $WWW_DOMAIN --non-interactive --agree-tos --register-unsafely-without-email || true

# 5. Start Backend Process with PM2
echo "[5/5] Starting Node.js Backend..."
if [ -d "$BACKEND_DIR" ] && [ -f "$BACKEND_DIR/src/server.js" ]; then
    cd $BACKEND_DIR
    npm install --production
    pm2 restart vm24-backend || pm2 start src/server.js --name "vm24-backend"
    pm2 save
fi

echo "========================================================"
echo "SUCCESS! Production Environment Ready:"
echo "Website URL: https://$WWW_DOMAIN/"
echo "========================================================"
