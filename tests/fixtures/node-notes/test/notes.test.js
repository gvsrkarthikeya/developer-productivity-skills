const test = require('node:test');
const assert = require('node:assert');
const noteStore = require('../src/services/noteStore');

test('add assigns incrementing ids', () => {
  const first = noteStore.add({ title: 'a', body: '' });
  const second = noteStore.add({ title: 'b', body: '' });
  assert.strictEqual(second.id, first.id + 1);
});
