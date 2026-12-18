class InvalidTransition extends Error {}

const TRANSITIONS = {
  pending: { pay: 'paid', cancel: 'cancelled' },
  paid: { ship: 'shipped', cancel: 'cancelled' },
  shipped: { deliver: 'delivered' },
  delivered: {},
  cancelled: {},
};

function createOrder(id) {
  return { id, status: 'pending', refundDue: false, history: ['pending'] };
}

function transition(order, event) {
  const next = (TRANSITIONS[order.status] || {})[event];
  if (!next) {
    throw new InvalidTransition(`cannot ${event} an order that is ${order.status}`);
  }
  const refundDue = order.refundDue || (order.status === 'paid' && event === 'cancel');
  return { ...order, status: next, refundDue, history: [...order.history, next] };
}

function isFinal(order) {
  return Object.keys(TRANSITIONS[order.status] || {}).length === 0;
}

module.exports = { createOrder, transition, isFinal, InvalidTransition };
