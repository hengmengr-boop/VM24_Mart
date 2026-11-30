require('dotenv').config();
const fs = require('fs');
const http = require('http');
const https = require('https');
const app = require('./app');
const connectDB = require('./config/db');

['MONGO_URI', 'JWT_SECRET'].forEach((k) => {
  if (!process.env[k]) {
    console.error(`Missing env var: ${k}`);
    process.exit(1);
  }
});

const PORT = process.env.PORT || 5000;
const USE_HTTPS = process.env.USE_HTTPS === 'true';

(async () => {
  await connectDB();

  let server;
  if (
    USE_HTTPS &&
    process.env.SSL_KEY_PATH &&
    process.env.SSL_CERT_PATH &&
    fs.existsSync(process.env.SSL_KEY_PATH) &&
    fs.existsSync(process.env.SSL_CERT_PATH)
  ) {
    const sslOptions = {
      key: fs.readFileSync(process.env.SSL_KEY_PATH),
      cert: fs.readFileSync(process.env.SSL_CERT_PATH),
    };
    server = https.createServer(sslOptions, app).listen(PORT, '0.0.0.0', () => {
      console.log(`HTTPS Server running on https://www.vm24onlinemart.com:${PORT}/`);
    });
  } else {
    server = http.createServer(app).listen(PORT, '0.0.0.0', () => {
      console.log(`HTTP Server running on http://0.0.0.0:${PORT}/`);
    });
  }

  process.on('unhandledRejection', (err) => {
    console.error('Unhandled rejection:', err);
    server.close(() => process.exit(1));
  });
})();