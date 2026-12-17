const http = require('http');
const orders = require('./routes/orders');
require('./services');

const routes = {
  'GET /api/orders': orders.listOrders,
  'GET /api/orders/:id': orders.getOrder,
};

function match(method, url) {
  if (routes[`${method} ${url}`]) return { handler: routes[`${method} ${url}`], params: {} };
  const m = url.match(/^\/api\/orders\/(\d+)$/);
  if (method === 'GET' && m) return { handler: routes['GET /api/orders/:id'], params: { id: m[1] } };
  return null;
}

const server = http.createServer((req, res) => {
  const found = match(req.method, req.url);
  if (!found) {
    res.statusCode = 404;
    return res.end();
  }
  req.params = found.params;
  res.json = (body) => {
    res.setHeader('content-type', 'application/json');
    res.end(JSON.stringify(body));
  };
  found.handler(req, res);
});

if (require.main === module) server.listen(process.env.PORT || 3000);
module.exports = { server, match };
