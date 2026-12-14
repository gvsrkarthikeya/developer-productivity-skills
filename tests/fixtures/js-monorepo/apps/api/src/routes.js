const { insertOrder, getOrder } = require('@acme/db');
const { priceOrder, validateOrder } = require('@acme/shared');

function readBody(req) {
  return new Promise((resolve) => {
    let data = '';
    req.on('data', (chunk) => (data += chunk));
    req.on('end', () => resolve(data ? JSON.parse(data) : {}));
  });
}

function send(res, status, body) {
  res.writeHead(status, { 'content-type': 'application/json' });
  res.end(JSON.stringify(body));
}

async function handle(req, res) {
  if (req.headers['x-api-key'] !== process.env.API_KEY) {
    return send(res, 401, { error: 'unauthorized' });
  }

  if (req.method === 'POST' && req.url === '/orders') {
    const body = await readBody(req);
    const check = validateOrder(body);
    if (!check.ok) {
      return send(res, 400, { errors: check.errors });
    }
    const pricing = priceOrder(body.items);
    const order = insertOrder({ items: body.items, ...pricing });
    return send(res, 201, order);
  }

  const match = req.method === 'GET' && req.url.match(/^\/orders\/(\d+)$/);
  if (match) {
    const order = getOrder(Number(match[1]));
    return order ? send(res, 200, order) : send(res, 404, { error: 'not found' });
  }

  return send(res, 404, { error: 'not found' });
}

module.exports = { handle };
