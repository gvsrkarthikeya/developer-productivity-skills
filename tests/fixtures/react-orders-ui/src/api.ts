export interface Order {
  id: number;
  total: number;
}

export async function fetchOrders(status: string): Promise<Order[]> {
  const response = await fetch(`/api/orders?status=${encodeURIComponent(status)}`);
  if (!response.ok) {
    throw new Error(`Failed to load orders: ${response.status}`);
  }
  return response.json();
}
