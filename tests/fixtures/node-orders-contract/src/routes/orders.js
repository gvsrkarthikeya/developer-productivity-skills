const store = require('../orders/store');
const { toOrderDto } = require('../orders/serialize');

function listOrders(req, res) {
  res.json(store.all().map(toOrderDto));
}

function getOrder(req, res) {
  const order = store.byId(Number(req.params.id));
  if (!order) {
    res.statusCode = 404;
    return res.json({ error: 'not found' });
  }
  res.json(toOrderDto(order));
}

module.exports = { listOrders, getOrder };
