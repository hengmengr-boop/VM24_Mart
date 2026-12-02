const app = require('./app');
const connectDB = require('./config/db');

connectDB().catch((err) => console.error('DB connection error:', err));

module.exports = app;
