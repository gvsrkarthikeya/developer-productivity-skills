import { fetchOrders } from './api.js';

export async function renderOpenBadge(el) {
  const orders = await fetchOrders();
  el.textContent = String(orders.filter((o) => o.status === 'open').length);
}
