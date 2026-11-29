const path = require('path');
const express = require('express');
const cors = require('cors');
const helmet = require('helmet');
const morgan = require('morgan');
const rateLimit = require('express-rate-limit');
const swaggerUi = require('swagger-ui-express');
const swaggerDocument = require('./config/swagger');
const routes = require('./routes');
const { notFound, errorHandler } = require('./middleware/error');

const app = express();
const isProd = process.env.NODE_ENV === 'production';
const allowedOrigins = (process.env.CLIENT_ORIGINS || '').split(',').map((s) => s.trim()).filter(Boolean);
const localNetworkRx = /^http:\/\/(localhost|127\.0\.0\.1|192\.168\.\d+\.\d+|10\.\d+\.\d+\.\d+|172\.(1[6-9]|2\d|3[01])\.\d+\.\d+)(:\d+)?$/;

// cross-origin resource policy & disable restrictive CSP for Flutter Web
app.use(helmet({ contentSecurityPolicy: false, crossOriginResourcePolicy: { policy: 'cross-origin' } }));
app.use(
  cors({
    origin: (origin, cb) => {
      // no Origin header = mobile app / curl / Postman, or local development network
      if (!isProd || !origin || allowedOrigins.includes(origin) || localNetworkRx.test(origin)) {
        return cb(null, true);
      }
      return cb(null, false);
    },
    credentials: true,
  })
);
if (!isProd) app.use(morgan('dev'));

app.use(express.json({ limit: '1mb' }));
app.use(express.urlencoded({ extended: true }));

// Uploaded product images
app.use('/uploads', express.static(path.join(__dirname, '../uploads'), { maxAge: '7d' }));

// Swagger API Documentation UI
app.use('/api-docs', swaggerUi.serve, swaggerUi.setup(swaggerDocument));
app.use('/docs', (req, res) => res.redirect('/api-docs'));

app.use(
  '/api/v1/auth',
  rateLimit({ windowMs: 15 * 60 * 1000, limit: 200, standardHeaders: true, legacyHeaders: false })
);
app.use('/api/v1', routes);
app.use('/api/payments', require('./routes/paymentRoutes'));

// Serve Flutter Web frontend if built
const fs = require('fs');
const flutterWebDir = path.join(__dirname, '../../flutter_app/build/web');
if (fs.existsSync(flutterWebDir)) {
  app.use(express.static(flutterWebDir));
  app.get('*', (req, res, next) => {
    if (req.path.startsWith('/api') || req.path.startsWith('/uploads') || req.path.startsWith('/api-docs')) {
      return next();
    }
    res.sendFile(path.join(flutterWebDir, 'index.html'));
  });
}

app.use(notFound);
app.use(errorHandler);

module.exports = app;
