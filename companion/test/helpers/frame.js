'use strict';
// A test-side AAQ framer, so tests can build validly framed lines around crafted payloads: a bad shape behind a correct
// checksum, for example. It is anchored to Appendix B by test/frame-helper.test.js (framing each golden vector's JSON
// gives its golden line). Tests use it to build INPUTS only, never to compute what the reader should return.

function adler32hex(bytes) {
  let a = 1;
  let b = 0;
  for (const x of bytes) {
    a = (a + x) % 65521;
    b = (b + a) % 65521;
  }
  return b.toString(16).padStart(4, '0') + a.toString(16).padStart(4, '0');
}

// json: a string (written as UTF-8) or raw bytes. version: the number written after "!AAQ:".
function frame(json, version = 1) {
  const bytes = typeof json === 'string' ? Buffer.from(json, 'utf8') : Buffer.from(json);
  return `!AAQ:${version}!${bytes.toString('base64')}!${adler32hex(bytes)}`;
}

function exportLine(frameText) {
  return `AzerothAquariumExport = "${frameText}"`;
}

// A file shaped like the client's (companion-data-channel.md section 6): CRLF line ends, a leading blank line, no
// indentation, the DB first and the export declared last, so it is the last line.
function clientFile(frameText, { eol = '\r\n', trailingNewline = true } = {}) {
  const lines = ['', 'AzerothAquariumDB = {', '["schema"] = 4,', '["export"] = {', '["seq"] = 7,', '},',
    '["note"] = "a \\"quoted\\" string\\nwith an escape",', '}', exportLine(frameText)];
  return lines.join(eol) + (trailingNewline ? eol : '');
}

module.exports = { adler32hex, frame, exportLine, clientFile };
