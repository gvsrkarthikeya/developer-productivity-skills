const orders = new Map();
let nextId = 1;

function insertOrder(order) {
  const row = { id: nextId++, status: 'pending', ...order };
  orders.set(row.id, row);
  return row;
}

function getOrder(id) {
  return orders.get(id);
}

function listByStatus(status) {
  return [...orders.values()].filter((order) => order.status === status);
}

function updateStatus(id, status) {
  const order = orders.get(id);
  if (order) {
    order.status = status;
  }
  return order;
}

module.exports = { insertOrder, getOrder, listByStatus, updateStatus };
