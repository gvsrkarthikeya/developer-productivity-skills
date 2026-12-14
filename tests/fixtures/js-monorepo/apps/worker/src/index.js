const { listByStatus, updateStatus } = require('@acme/db');
const { shippingFee } = require('@acme/shared');

function processPending() {
  for (const order of listByStatus('pending')) {
    const label = shippingFee(order.subtotal) === 0 ? 'FREE' : 'PAID';
    updateStatus(order.id, 'processed');
    console.log(`processed order ${order.id} shipping=${label}`);
  }
}

setInterval(processPending, 2000);
console.log('worker started');
