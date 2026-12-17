const config = require('../../config/webhooks.json');
const { toOrderDto } = require('../orders/serialize');

function buildPayload(order) {
  return { event: 'order.paid', data: toOrderDto(order) };
}

async function orderPaid(order, send) {
  const payload = buildPayload(order);
  for (const url of config.partners) {
    await send(url, payload);
  }
}

module.exports = { buildPayload, orderPaid };
