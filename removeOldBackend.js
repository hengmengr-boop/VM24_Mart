const fs = require('fs');
const path = require('path');
const target = path.join(__dirname, 'api/_backend');
if (fs.existsSync(target)) {
  fs.rmSync(target, { recursive: true, force: true });
  console.log('Removed api/_backend');
}
