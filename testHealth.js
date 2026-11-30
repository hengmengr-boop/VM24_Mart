fetch('https://backend-ivory-gamma-32.vercel.app/api/v1/health')
  .then(r => r.text())
  .then(console.log)
  .catch(console.error);
