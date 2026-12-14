const express = require('express');
const requireApiKey = require('./middleware/apiKey');
const requireTenant = require('./middleware/tenant');
const ordersRouter = require('./routes/orders');

function createApp() {
  const app = express();
  app.use(express.json());

  if (process.env.DEBUG_HEADERS) {
    app.use((req, res, next) => {
      console.log('debug headers', JSON.stringify(req.headers));
      next();
    });
  }

  app.use(requireApiKey);
  app.use(requireTenant);
  app.use('/orders', ordersRouter);
  return app;
}

module.exports = { createApp };
