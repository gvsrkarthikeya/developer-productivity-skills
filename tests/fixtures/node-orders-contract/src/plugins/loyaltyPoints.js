function create(service) {
  return {
    apply(amount) {
      return { amount, points: service.pointsFor(amount) };
    },
  };
}

module.exports = { create };
