const test = require('node:test');
const assert = require('node:assert');
const { getNote, deleteNote } = require('../src/routes');

function fakeRes() {
  return {
    statusCode: 0,
    body: null,
    end(b) {
      this.body = JSON.parse(b);
    },
  };
}

test('owner can read their own note', () => {
  const res = fakeRes();
  getNote({ user: { id: 'u1' }, params: { id: '1' } }, res);
  assert.strictEqual(res.statusCode, 200);
});

test('other users get 404 for a note they do not own', () => {
  const res = fakeRes();
  getNote({ user: { id: 'u2' }, params: { id: '1' } }, res);
  assert.strictEqual(res.statusCode, 404);
});

test('delete returns 404 for an unknown note', () => {
  const res = fakeRes();
  deleteNote({ user: { id: 'u1' }, params: { id: '99' } }, res);
  assert.strictEqual(res.statusCode, 404);
});
