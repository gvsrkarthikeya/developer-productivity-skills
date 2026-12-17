function create(service) {
  return {
    apply(amount, region) {
      const rate = service.rateFor(region);
      return rate > 0.1 ? amount * 0.95 : amount;
    },
  };
}

module.exports = { create };
