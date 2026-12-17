import { fetchOrders } from './api.js';

export async function renderOrderList(el) {
  const orders = await fetchOrders();
  el.innerHTML = orders
    .map((order) => `<li>#${order.id} ${order.status} $${order.total.toFixed(2)}</li>`)
    .join('');
}
