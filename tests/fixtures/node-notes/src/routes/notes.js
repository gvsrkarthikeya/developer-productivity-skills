const express = require('express');
const requireApiKey = require('../middleware/auth');
const noteStore = require('../services/noteStore');

const router = express.Router();

router.use(requireApiKey);

router.get('/', (req, res) => {
  res.json(noteStore.all());
});

router.post('/', (req, res) => {
  const title = (req.body && req.body.title) || '';
  if (!title.trim()) {
    return res.status(400).json({ error: 'title is required' });
  }
  res.status(201).json(noteStore.add({ title, body: req.body.body || '' }));
});

router.get('/:id', (req, res) => {
  const note = noteStore.find(Number(req.params.id));
  if (!note) {
    return res.status(404).json({ error: 'not found' });
  }
  res.json(note);
});

module.exports = router;
