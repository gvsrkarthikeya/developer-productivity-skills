const express = require('express');
const features = require('../config/features.json');
const reports = require('./routes/reports');
const admin = require('./routes/admin');

const app = express();
app.use(express.json());

const api = express.Router();
api.get('/reports', reports.list);
api.get('/reports/:year(\\d{4})', reports.byYear);
if (features.csvExport) {
  api.get('/reports/:year(\\d{4})/export.csv', reports.exportCsv);
}
if (features.forecasts) {
  api.get('/forecasts/:year(\\d{4})', reports.forecast);
}
app.use('/api/v1', api);

if (process.env.ENABLE_ADMIN === 'true') {
  app.use('/admin', admin);
}

if (require.main === module) app.listen(process.env.PORT || 4000);
module.exports = app;
