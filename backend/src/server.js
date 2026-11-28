//require('dotenv').config();
//const app = require('./app');
//const connectDB = require('./config/db');
//
//['MONGO_URI', 'JWT_SECRET'].forEach((k) => {
//  if (!process.env[k]) {
//    console.error(`Missing env var: ${k}`);
//    process.exit(1);
//  }
//});
//
//const PORT = process.env.PORT || 5000;
//
//(async () => {
//  await connectDB();
//  //const server = app.listen(PORT, '0.0.0.0', () => console.log(`API running on http://0.0.0.0:${PORT}/api/v1`));
//  const server = app.listen(PORT, () => console.log(`Server running on http://192.168.1.19:${PORT}`);
//
//  process.on('unhandledRejection', (err) => {
//    console.error('Unhandled rejection:', err);
//    server.close(() => process.exit(1));
//  });
//})();


require('dotenv').config();
const app = require('./app');
const connectDB = require('./config/db');

['MONGO_URI', 'JWT_SECRET'].forEach((k) => {
  if (!process.env[k]) {
    console.error(`Missing env var: ${k}`);
    process.exit(1);
  }
});

const PORT = process.env.PORT || 5000;

(async () => {
  await connectDB();
  const server = app.listen(PORT, '0.0.0.0', () => console.log(`API running on http://192.168.1.19:${PORT}/api/v1`));

  process.on('unhandledRejection', (err) => {
    console.error('Unhandled rejection:', err);
    server.close(() => process.exit(1));
  });
})();