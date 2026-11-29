const app = require('../backend/src/app');
const connectDB = require('../backend/src/config/db');

let isConnected = false;

module.exports = async (req, res) => {
  if (!isConnected && process.env.MONGO_URI) {
    try {
      await connectDB();
      isConnected = true;
    } catch (err) {
      console.error('Failed to connect to MongoDB on Vercel:', err);
    }
  }
  return app(req, res);
};
