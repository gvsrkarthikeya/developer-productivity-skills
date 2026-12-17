function toOrderDto(order) {
  return {
    id: order.id,
    status: order.status,
    total: order.totalCents / 100,
    createdAt: order.createdAt.toISOString(),
  };
}

function toOrderSummary(orders) {
  return {
    count: orders.length,
    open: orders.filter((o) => o.status === 'open').length,
  };
}

module.exports = { toOrderDto, toOrderSummary };
