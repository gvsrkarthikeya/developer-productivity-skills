const registry = require('./registry');
const tax = require('./tax');
const loyalty = require('./loyalty');

registry.register('tax', tax);
registry.register('loyalty', loyalty);

module.exports = registry;
