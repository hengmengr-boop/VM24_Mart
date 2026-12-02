const app = require('./app');
const connectDB = require('./config/db');

connectDB().catch((err) => console.error('DB connection error:', err));

const PORT = process.env.PORT || 5000;

if (process.env.VERCEL) {
  module.exports = app;
} else {
  app.listen(PORT, '0.0.0.0', () => {
    console.log(`Server running on port ${PORT}`);
  });
}
