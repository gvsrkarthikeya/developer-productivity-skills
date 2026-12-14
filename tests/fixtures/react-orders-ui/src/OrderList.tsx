import { useEffect, useState } from 'react';
import { fetchOrders, Order } from './api';

export function OrderList({ status }: { status: string }) {
  console.log('OrderList render');
  const [orders, setOrders] = useState<Order[]>([]);

  useEffect(() => {
    fetchOrders(status).then(setOrders);
  }, [status]);

  useEffect(() => {
    document.title = `Orders (${orders.length})`;
  });

  return (
    <ul>
      {orders.map((o) => (
        <li key={o.id}>
          #{o.id}: {o.total}
        </li>
      ))}
    </ul>
  );
}
