const config = require('../../config/plugins.json');
const registry = require('../services/registry');

function loadPlugins() {
  return config.plugins.map((p) => {
    const plugin = require('./' + p.module);
    return plugin.create(registry.get(p.service));
  });
}

module.exports = { loadPlugins };
