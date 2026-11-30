const selfsigned = require('selfsigned');
const fs = require('fs');
const path = require('path');

(async () => {
  console.log('Generating SSL Certificate for www.vm24onlinemart.com...');

  const attrs = [{ name: 'commonName', value: 'www.vm24onlinemart.com' }];
  const pems = await selfsigned.generate(attrs, {
    days: 365,
    altNames: [
      { type: 2, value: 'localhost' },
      { type: 2, value: 'vm24onlinemart.com' },
      { type: 2, value: 'www.vm24onlinemart.com' },
      { type: 7, ip: '127.0.0.1' }
    ]
  });

  const certsDir = path.join(__dirname, '../../certs');
  if (!fs.existsSync(certsDir)) {
    fs.mkdirSync(certsDir, { recursive: true });
  }

  const keyData = pems.private || pems.key;
  const certData = pems.cert;

  fs.writeFileSync(path.join(certsDir, 'key.pem'), keyData);
  fs.writeFileSync(path.join(certsDir, 'cert.pem'), certData);

  console.log('Success! SSL Certificates generated at:');
  console.log(' - ' + path.join(certsDir, 'key.pem'));
  console.log(' - ' + path.join(certsDir, 'cert.pem'));
})();
