'use strict';
// The AAQ 1 reader: the one line of the addon's SavedVariables file that the companion reads (asap-plan.md Appendix B).
// Pure, Node built-ins only. It never executes, requires or evaluates any part of the file.

// Step 1: the line that starts with the variable's name. The name must end there, so AzerothAquariumExportOld is not it.
const EXPORT_NAME = /^AzerothAquariumExport(?![A-Za-z0-9_])/;
// Step 2: the version, read before anything else, so a newer frame reads "newer" whatever follows it.
const VERSION_HEAD = /^AzerothAquariumExport = "!AAQ:(\d+)!/;
// Step 3, for AAQ 1 only: the whole frame, alone on its line.
const V1_LINE = /^AzerothAquariumExport = "(!AAQ:(\d+)!([A-Za-z0-9+/=]*)!([0-9a-f]{8}))"\r?$/;

// fatal: bytes that are not UTF-8 throw rather than become U+FFFD. ignoreBOM: a BOM stays in the text, where JSON
// refuses it, rather than being dropped silently.
const UTF8 = new TextDecoder('utf-8', { fatal: true, ignoreBOM: true });

function result(status, version, payload, reason) {
  return { status, version, payload, reason };
}

// "Whole number" is a safe integer: the reference encoder writes only integers inside +-2^53, and past that JSON's
// digits no longer name one number.
const isWhole = Number.isSafeInteger;
const isObject = (x) => x !== null && typeof x === 'object' && !Array.isArray(x);

// The v1 shape (Appendix B). Only these fields are checked; any others, top-level or per resident, are allowed (later
// rungs add fields without a version bump) and left in the payload as written. Returns what is wrong, or null. Exported for
// the companion's own copy of a payload (src/main/last-good.js), which is checked the same way when it is read back.
function v1ShapeProblem(p) {
  if (!isObject(p)) return 'the payload is not a JSON object';
  if (p.v !== 1) return 'v is not 1';
  if (!isWhole(p.seq) || p.seq < 1) return 'seq is not a whole number of at least 1';
  if (!isWhole(p.savedAt)) return 'savedAt is not a whole number';
  if (!isWhole(p.clockOffset)) return 'clockOffset is not a whole number';
  if (typeof p.addon !== 'string') return 'addon is not a string';
  if (!isObject(p.tank) || !isWhole(p.tank.capacity)) return 'tank.capacity is not a whole number';
  if (!Array.isArray(p.residents)) return 'residents is not an array';
  for (let i = 0; i < p.residents.length; i += 1) {
    const r = p.residents[i];
    const which = `resident ${i + 1} of ${p.residents.length}`;
    if (!isObject(r)) return `${which} is not an object`;
    if (!isWhole(r.item)) return `${which}: item is not a whole number`;
    if (!isWhole(r.q) || r.q < 0 || r.q > 5) return `${which}: q is not a whole number from 0 to 5`;
    if (typeof r.style !== 'string') return `${which}: style is not a string`;
  }
  return null;
}

// Standard Base64 with = padding, canonical only (Appendix B). Node's decoder is lenient: it skips what it cannot
// read, stops at the first =, accepts missing padding and ignores the last quantum's unused bits. Its encoder always
// writes canonical padded Base64, so the text is canonical exactly when it re-encodes to itself.
function base64Bytes(text) {
  const bytes = Buffer.from(text, 'base64');
  return bytes.toString('base64') === text ? bytes : null;
}

// Adler-32 (RFC 1950 section 8.2) as 8 lowercase hex digits, b then a: the writer's ("%04x%04x"):format(b, a).
function adler32hex(bytes) {
  let a = 1;
  let b = 0;
  for (let i = 0; i < bytes.length; i += 1) {
    a = (a + bytes[i]) % 65521;
    b = (b + a) % 65521;
  }
  return b.toString(16).padStart(4, '0') + a.toString(16).padStart(4, '0');
}

// The file as text. Bytes are read as Latin-1, one character per byte, which never fails and leaves the export line
// (pure ASCII) and every line break intact, whatever other lines hold.
function textOf(file) {
  if (typeof file === 'string') return file;
  if (file instanceof Uint8Array) return Buffer.from(file.buffer, file.byteOffset, file.byteLength).toString('latin1');
  throw new TypeError('decode takes the SavedVariables file as a string or as bytes');
}

// decode(file) -> { status, version, payload, reason }, in Appendix B's reading order. status is one of ok, missing,
// torn, checksum, corrupt or newer. version is the AAQ version read from the line, or null before one is read. payload
// is the parsed JSON when ok, else null. reason says in words why a read failed, and is null when ok.
function decode(file) {
  const lines = textOf(file).split('\n').filter((l) => EXPORT_NAME.test(l));
  if (lines.length === 0) {
    return result('missing', null, null, 'no line starts with AzerothAquariumExport');
  }
  if (lines.length > 1) {
    // The client writes each variable once. Rather than guess which line to trust, keep the last good copy.
    return result('torn', null, null, `${lines.length} lines start with AzerothAquariumExport; the client writes one`);
  }
  const line = lines[0];
  const head = VERSION_HEAD.exec(line);
  if (!head) {
    return result('torn', null, null, 'the export line does not begin AzerothAquariumExport = "!AAQ:<version>!');
  }
  const version = Number(head[1]);
  if (version > 1) {
    return result('newer', version, null, `made by a newer addon (AAQ ${head[1]}); this companion reads AAQ 1`);
  }
  if (version !== 1) {
    return result('torn', version, null, `AAQ ${head[1]} names no frame this companion knows`);
  }
  const m = V1_LINE.exec(line);
  if (!m) {
    return result('torn', 1, null, 'the AAQ 1 line is cut short, or has more after its closing quote');
  }
  const bytes = base64Bytes(m[3]);
  if (!bytes) {
    return result('corrupt', 1, null, 'the payload is not canonical Base64');
  }
  const sum = adler32hex(bytes);
  if (sum !== m[4]) {
    return result('checksum', 1, null, `the line's Adler-32 is ${m[4]}, but its bytes give ${sum}`);
  }
  let payload;
  try {
    payload = JSON.parse(UTF8.decode(bytes));
  } catch (err) {
    return result('corrupt', 1, null, `the payload is not UTF-8 JSON (${err.message})`);
  }
  const problem = v1ShapeProblem(payload);
  if (problem) {
    return result('corrupt', 1, null, `the payload is not AAQ 1's shape: ${problem}`);
  }
  return result('ok', 1, payload, null);
}

module.exports = { decode, v1ShapeProblem };
