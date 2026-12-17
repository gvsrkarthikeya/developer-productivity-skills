export async function fetchOrders() {
  const res = await fetch('/api/orders');
  return res.json();
}
