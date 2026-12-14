// Local development stand-in for the real API. It returns fixed numbers.
const http = require('node:http');

const apiKey = process.env.SHOP_API_KEY;

http
  .createServer((req, res) => {
    res.setHeader('Access-Control-Allow-Origin', '*');
    res.setHeader('Access-Control-Allow-Headers', 'Authorization');
    if (req.method === 'GET' && req.url === '/api/stats') {
      res.setHeader('Content-Type', 'application/json');
      res.end(JSON.stringify({ total_orders: 42, revenue_cents: 123456, keyConfigured: Boolean(apiKey) }));
      return;
    }
    res.statusCode = 404;
    res.end();
  })
  .listen(3000);
