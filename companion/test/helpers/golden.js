'use strict';
// Appendix B's golden vectors (docs/design/asap-plan.md, "Appendix B: AAQ 1, the export line's format"). Each `line` is
// the frame byte for byte, and each `payload` is the Lua table printed beside it, transcribed into JS. They are the
// spec, written by the reference encoder (asap-plan spike scripts/aaq1-reference.lua), never by our own code.
// `json` is the canonical JSON inside each frame, as that encoder printed it (spike logs/17-aaq1-vectors.txt). Tests use
// it only to anchor the test-side framer (helpers/frame.js) to the golden lines.

const G1 = {
  name: 'G1, an empty tank',
  line: '!AAQ:1!eyJhZGRvbiI6ImRldiIsImNsb2NrT2Zmc2V0IjowLCJyZXNpZGVudHMiOltdLCJzYXZlZEF0IjoxNzk1MDAwMDAwLCJzZXEiOjEsInRhbmsiOnsiY2FwYWNpdHkiOjEyfSwidiI6MX0=!b84d1fdc',
  json: '{"addon":"dev","clockOffset":0,"residents":[],"savedAt":1795000000,"seq":1,"tank":{"capacity":12},"v":1}',
  payload: { v: 1, seq: 1, savedAt: 1795000000, clockOffset: 0, addon: 'dev', tank: { capacity: 12 }, residents: [] },
};

const G2 = {
  name: 'G2, two fish',
  line: '!AAQ:1!eyJhZGRvbiI6InYwLjEuMC1iZXRhMSIsImNsb2NrT2Zmc2V0IjotMywicmVzaWRlbnRzIjpbeyJpdGVtIjo2MjkxLCJxIjoxLCJzdHlsZSI6Im1pZHdhdGVyIn0seyJpdGVtIjo2MzU4LCJxIjoyLCJzdHlsZSI6ImRhcnRlciJ9XSwic2F2ZWRBdCI6MTc5NTAwMDEyMywic2VxIjo3LCJ0YW5rIjp7ImNhcGFjaXR5IjoxMn0sInYiOjF9!66d8390a',
  json: '{"addon":"v0.1.0-beta1","clockOffset":-3,"residents":[{"item":6291,"q":1,"style":"midwater"},{"item":6358,"q":2,"style":"darter"}],"savedAt":1795000123,"seq":7,"tank":{"capacity":12},"v":1}',
  payload: {
    v: 1, seq: 7, savedAt: 1795000123, clockOffset: -3, addon: 'v0.1.0-beta1', tank: { capacity: 12 },
    residents: [{ item: 6291, q: 1, style: 'midwater' }, { item: 6358, q: 2, style: 'darter' }],
  },
};

// G3's addon string is Lua's "q\"\\\n\t\1/\195\169": q, a double quote, a backslash, a newline, a tab, U+0001, a slash
// and e-acute (UTF-8 C3 A9).
const G3 = {
  name: 'G3, escapes and numbers past 2^31',
  line: '!AAQ:1!eyJhZGRvbiI6InFcIlxcXG5cdFx1MDAwMS/DqSIsImNsb2NrT2Zmc2V0IjotMjE0NzQ4MzY0OSwicmVzaWRlbnRzIjpbXSwic2F2ZWRBdCI6MjE0NzQ4MzY0OCwic2VxIjo0Mjk0OTY3Mjk2LCJ0YW5rIjp7IlplZCI6ZmFsc2UsIl94Ijp0cnVlLCJjYXBhY2l0eSI6MTJ9LCJ2IjoxfQ==!627c3033',
  json: '{"addon":"q\\"\\\\\\n\\t\\u0001/é","clockOffset":-2147483649,"residents":[],"savedAt":2147483648,"seq":4294967296,"tank":{"Zed":false,"_x":true,"capacity":12},"v":1}',
  payload: {
    v: 1, seq: 4294967296, savedAt: 2147483648, clockOffset: -2147483649, addon: 'q"\\\n\t\u0001/é',
    tank: { capacity: 12, _x: true, Zed: false }, residents: [],
  },
};

module.exports = { G1, G2, G3, VECTORS: [G1, G2, G3] };
