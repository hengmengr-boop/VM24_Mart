const app = require('./_backend/src/app');
const connectDB = require('./_backend/src/config/db');

let isConnected = false;

module.exports = async (req, res) => {
  if (!isConnected && process.env.MONGO_URI) {
    try {
      await connectDB();
      isConnected = true;
    } catch (err) {
      console.error('MongoDB connection error on Vercel:', err);
    }
  }
  return app(req, res);
};
