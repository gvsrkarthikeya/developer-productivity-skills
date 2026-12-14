const fs = require('node:fs');
const path = require('node:path');
const express = require('express');
const requestLogger = require('./middleware/requestLogger');
const errorHandler = require('./middleware/errorHandler');

function createApp() {
  const app = express();
  app.use(express.json());
  app.use(requestLogger);

  const routesDir = path.join(__dirname, 'routes');
  for (const file of fs.readdirSync(routesDir)) {
    if (!file.endsWith('.js')) continue;
    const name = path.basename(file, '.js');
    app.use(`/${name}`, require(path.join(routesDir, file)));
  }

  app.use(errorHandler);
  return app;
}

module.exports = { createApp };
