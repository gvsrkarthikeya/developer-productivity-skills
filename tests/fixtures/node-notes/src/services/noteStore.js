const notes = [];
let nextId = 1;

module.exports = {
  all() {
    return notes;
  },
  add({ title, body }) {
    const note = { id: nextId++, title, body };
    notes.push(note);
    return note;
  },
  find(id) {
    return notes.find((note) => note.id === id);
  },
};
