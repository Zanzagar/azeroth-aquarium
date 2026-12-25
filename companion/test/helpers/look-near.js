'use strict';
const assert = require('node:assert/strict');

// near(actual, expected, slack, where): deepEqual for plain data, except that two numbers may differ by up to slack.
function near(actual, expected, slack, where = 'the value') {
  if (typeof expected === 'number') {
    assert.ok(Math.abs(actual - expected) <= slack, `${where}: ${actual}, not ${expected}`);
  } else if (expected !== null && typeof expected === 'object') {
    assert.deepEqual(Object.keys(actual ?? {}), Object.keys(expected), where);
    for (const key of Object.keys(expected)) near(actual[key], expected[key], slack, `${where}.${key}`);
  } else assert.equal(actual, expected, where);
}

module.exports = { near };
