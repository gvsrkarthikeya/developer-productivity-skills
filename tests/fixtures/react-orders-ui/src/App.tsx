import { OrderList } from './OrderList';

export function App() {
  return (
    <main>
      <h1>Orders</h1>
      <OrderList status="open" />
    </main>
  );
}
