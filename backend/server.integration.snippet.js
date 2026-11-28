// Add to your existing backend/server.js without removing existing routes:
require('dotenv').config();
const paymentRoutes = require('./routes/paymentRoutes');

// After express.json() and your existing routes:
app.use('/api/payments', paymentRoutes);
