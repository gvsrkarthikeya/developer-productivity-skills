const fs = require('fs');
const path = require('path');

const FILE = path.join(__dirname, '..', 'data', 'notes.json');

const notes = [
  { id: 1, ownerId: 'u1', text: 'buy milk' },
  { id: 2, ownerId: 'u2', text: 'call the bank' },
  { id: 3, ownerId: 'u1', text: 'renew passport' },
];

function persist() {
  fs.writeFileSync(FILE, JSON.stringify(notes));
}

function listNotes(ownerId) {
  return notes.filter((n) => n.ownerId === ownerId);
}

function findNote(id) {
  return notes.find((n) => n.id === id);
}

function removeNote(id) {
  const i = notes.findIndex((n) => n.id === id);
  if (i === -1) return false;
  notes.splice(i, 1);
  persist();
  return true;
}

module.exports = { listNotes, findNote, removeNote };
