# VM24 Online Mart - Production Deployment Guide (HTTPS)

Host Domain: **`https://www.vm24onlinemart.com`**

---

## 1. How to Build the App (Windows)

Double-click or run `build_production.bat` in the project root:

```cmd
build_production.bat
```

This will automatically create:
- **Flutter Web App:** `flutter_app/build/web`
- **Android Release APK:** `flutter_app/build/app/outputs/flutter-apk/app-release.apk`

---

## 2. Server Deployment Instructions

### Option A: Standard Nginx + PM2 Deployment

1. **Upload Web Files:**
   Upload the contents of `flutter_app/build/web/` to `/var/www/vm24onlinemart.com/html` on your server.

2. **Upload Backend:**
   Upload `backend/` to `/var/www/vm24onlinemart.com/backend` on your server.

3. **Start Backend with PM2:**
   ```bash
   cd /var/www/vm24onlinemart.com/backend
   npm install --production
   npm install -g pm2
   pm2 start src/server.js --name "vm24-backend"
   pm2 save
   pm2 startup
   ```

4. **Setup Nginx Configuration:**
   Copy `nginx.conf` from this repo to `/etc/nginx/sites-available/vm24onlinemart.com`.

   Enable site & reload:
   ```bash
   sudo ln -s /etc/nginx/sites-available/vm24onlinemart.com /etc/nginx/sites-enabled/
   sudo nginx -t
   sudo systemctl reload nginx
   ```

5. **Enable Free HTTPS SSL (Certbot):**
   ```bash
   sudo apt update
   sudo apt install certbot python3-certbot-nginx
   sudo certbot --nginx -d vm24onlinemart.com -d www.vm24onlinemart.com
   ```

---

### Option B: Docker Compose Deployment

1. Copy `docker-compose.yml`, `backend/`, and `nginx.conf` to your production VPS server.
2. Run:
   ```bash
   docker-compose up -d --build
   ```

---

## 3. Testing Real Phone & Web Devices

- **Web Browser:** Visit `https://www.vm24onlinemart.com` on any smartphone or computer.
- **Android App:** Install `app-release.apk` on physical Android devices.
