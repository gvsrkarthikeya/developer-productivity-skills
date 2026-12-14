const express = require('express');
const orderService = require('../services/orderService');

const router = express.Router();

router.get('/', (req, res) => {
  try {
    const status = req.query.status;
    const page = Number(req.query.page) || 1;
    const pageSize = Number(req.query.pageSize) || 20;
    const result = orderService.list({ tenant: req.tenant, status, page, pageSize });
    res.json(result.items);
  } catch (err) {
    console.error('list failed', err);
    res.json([]);
  }
});

module.exports = router;
