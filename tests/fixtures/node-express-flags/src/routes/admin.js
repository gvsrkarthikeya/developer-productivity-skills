const express = require('express');

const router = express.Router();

router.post('/cache/clear', (req, res) => {
  res.status(204).end();
});

module.exports = router;
