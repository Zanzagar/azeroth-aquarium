'use strict';
// Every call and setting a drawing makes on a 2D context, in order, for tests that ask whether two drawings are the same.
// Numbers are kept to a millionth of a pixel, so that another engine's last digits do not count.
const { createHash } = require('node:crypto');

// callLog() -> { ctx, calls, digest }: ctx takes anything. digest() names the whole list of calls.
function callLog() {
  const calls = [];
  const state = {}; // the settings, read back as they were set
  let gradients = 0;
  const plain = (value) => {
    if (typeof value === 'number') return Number(value.toFixed(6));
    return value && value.gradient ? value.gradient : value;
  };
  const gradient = () => {
    gradients += 1;
    const name = `gradient ${gradients}`;
    return { gradient: name, addColorStop: (...args) => calls.push([name, ...args.map(plain)]) };
  };
  const ctx = new Proxy(state, {
    get(_, key) {
      if (Object.hasOwn(state, key)) return state[key];
      return (...args) => {
        calls.push([key, ...args.map(plain)]);
        return /^create\w+Gradient$/.test(key) ? gradient() : undefined;
      };
    },
    set(_, key, value) {
      state[key] = value;
      calls.push([`${key} =`, plain(value)]);
      return true;
    },
  });
  return { ctx, calls, digest: () => createHash('sha256').update(JSON.stringify(calls)).digest('hex') };
}

module.exports = { callLog };
