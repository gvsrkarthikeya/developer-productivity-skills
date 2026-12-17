const services = new Map();

function register(name, service) {
  services.set(name, service);
}

function get(name) {
  const s = services.get(name);
  if (!s) throw new Error(`unknown service: ${name}`);
  return s;
}

module.exports = { register, get };
