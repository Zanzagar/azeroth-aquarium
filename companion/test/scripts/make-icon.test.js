'use strict';
// The app's icon (scripts/make-icon.mjs): our own fish, drawn by code at build time, gold on a dark disc, as a PNG and as
// a Windows .ico (asap-plan.md sections 3.1 and 3.6). The PNG is decoded here from its bytes, and the .ico is read by
// resedit, the library @electron/packager puts it into the .exe with. Evidence: WSL-verified; how the icon looks in the
// tray is desktop-verified only.
const test = require('node:test');
const assert = require('node:assert/strict');
const fs = require('node:fs');
const os = require('node:os');
const path = require('node:path');
const zlib = require('node:zlib');

const COMPANION = path.resolve(__dirname, '..', '..');
const load = () => import(path.join(COMPANION, 'scripts', 'make-icon.mjs'));
const loadResedit = () => import(require.resolve('resedit', { paths: [path.dirname(require.resolve('@electron/packager', { paths: [COMPANION] }))] }));

const SIZES = [16, 20, 24, 32, 40, 48, 64, 256]; // Electron's documentation lists these for a Windows tray icon
const GOLD = [0xFF, 0xD2, 0x00]; // NORMAL_FONT_COLOR
const DARK = [0x05, 0x1A, 0x33]; // the deep water

function crc32(bytes) {
  let crc = 0xFFFFFFFF;
  for (const byte of bytes) {
    crc ^= byte;
    for (let k = 0; k < 8; k += 1) crc = crc & 1 ? (crc >>> 1) ^ 0xEDB88320 : crc >>> 1;
  }
  return (crc ^ 0xFFFFFFFF) >>> 0;
}

// The pixels of an 8-bit RGBA PNG with unfiltered rows, every chunk's checksum checked.
function decodePng(png) {
  assert.deepEqual([...png.subarray(0, 8)], [0x89, 0x50, 0x4E, 0x47, 0x0D, 0x0A, 0x1A, 0x0A]);
  const chunks = [];
  for (let at = 8; at < png.length;) {
    const length = png.readUInt32BE(at);
    const typed = png.subarray(at + 4, at + 8 + length);
    assert.equal(png.readUInt32BE(at + 8 + length), crc32(typed), 'a chunk checksum');
    chunks.push([typed.toString('latin1', 0, 4), typed.subarray(4)]);
    at += 12 + length;
  }
  assert.deepEqual(chunks.map(([type]) => type), ['IHDR', 'IDAT', 'IEND']);
  const [width, height] = [chunks[0][1].readUInt32BE(0), chunks[0][1].readUInt32BE(4)];
  assert.deepEqual([...chunks[0][1].subarray(8)], [8, 6, 0, 0, 0], '8 bits, RGBA, not interlaced');
  const rows = zlib.inflateSync(chunks[1][1]);
  assert.equal(rows.length, height * (1 + width * 4));
  const pixels = Buffer.alloc(width * height * 4);
  for (let y = 0; y < height; y += 1) {
    assert.equal(rows[y * (1 + width * 4)], 0, 'an unfiltered row');
    rows.copy(pixels, y * width * 4, y * (1 + width * 4) + 1, (y + 1) * (1 + width * 4));
  }
  return { width, height, at: (x, y) => [...pixels.subarray((y * width + x) * 4, (y * width + x) * 4 + 4)] };
}

async function build(t) {
  const outDir = fs.mkdtempSync(path.join(os.tmpdir(), 'aaq-icon-'));
  t.after(() => fs.rmSync(outDir, { recursive: true, force: true }));
  const { makeIcon } = await load();
  await makeIcon({ outDir });
  return outDir;
}

test('it writes icon.png and icon.ico, the same bytes every time', async (t) => {
  const [one, two] = [await build(t), await build(t)];
  assert.deepEqual(fs.readdirSync(one).sort(), ['icon.ico', 'icon.png']);
  for (const name of ['icon.ico', 'icon.png']) assert.equal(Buffer.compare(fs.readFileSync(path.join(one, name)), fs.readFileSync(path.join(two, name))), 0, name);
});

test('the PNG is a 256-pixel gold fish on a dark disc, with clear corners', async (t) => {
  const png = decodePng(fs.readFileSync(path.join(await build(t), 'icon.png')));
  assert.deepEqual([png.width, png.height], [256, 256]);
  for (const [x, y] of [[0, 0], [255, 0], [0, 255], [255, 255]]) assert.equal(png.at(x, y)[3], 0, `corner ${x},${y}`);
  assert.deepEqual(png.at(128, 20), [...DARK, 255], 'the disc, above the fish');
  assert.deepEqual(png.at(128, 236), [...DARK, 255], 'the disc, below the fish');
  assert.deepEqual(png.at(140, 128), [...GOLD, 255], 'the fish\'s body');
  const row = (y) => Array.from({ length: 256 }, (_, x) => png.at(x, y)).filter((p) => p[0] === GOLD[0] && p[1] === GOLD[1]).length;
  assert.ok(row(128) > 120 && row(128) < 230, `the fish is ${row(128)} px long`);
  assert.ok(row(128) > 2 * row(90), 'it is long and low, not round');
});

test('every pixel is gold, dark, or a mix of the two: nothing else is drawn', async () => {
  const { drawIcon } = await load();
  for (const size of [16, 64, 256]) {
    const pixels = drawIcon(size);
    assert.equal(pixels.length, size * size * 4);
    for (let i = 0; i < pixels.length; i += 4) {
      if (pixels[i + 3] === 0) continue;
      const share = (pixels[i] - DARK[0]) / (GOLD[0] - DARK[0]);
      for (const c of [1, 2]) assert.ok(Math.abs(pixels[i + c] - (DARK[c] + (GOLD[c] - DARK[c]) * share)) <= 1.01, `${size}: ${[...pixels.subarray(i, i + 4)]}`);
    }
  }
});

test('the .ico holds every size Windows asks for, 32-bit, each drawn at its own size, and resedit reads it', async (t) => {
  const { drawIcon } = await load();
  const { Data } = await loadResedit();
  const file = fs.readFileSync(path.join(await build(t), 'icon.ico'));
  const { icons } = Data.IconFile.from(file);
  assert.deepEqual(icons.map(({ width, height, bitCount }) => [width || 256, height || 256, bitCount]), SIZES.map((size) => [size, size, 32]));
  for (const [i, size] of SIZES.entries()) {
    const { data } = icons[i];
    if (size === 256) {
      const png = decodePng(Buffer.from(data.bin));
      assert.deepEqual(png.at(140, 128), [...GOLD, 255]);
      continue;
    }
    assert.equal(data.isIcon(), true, `${size}: a bitmap, which every Windows reader takes`);
    assert.deepEqual([data.width, data.height, data.bitmapInfo.height], [size, size, size * 2], `${size}`);
    const bytes = Buffer.from(data.pixels);
    const mask = Buffer.from(data.masks); // a bit for each pixel that is wholly clear, each row filled up to 4 bytes
    const maskRow = Math.ceil(size / 32) * 4;
    assert.equal(mask.length, maskRow * size, `${size}`);
    const drawn = drawIcon(size);
    for (let y = 0; y < size; y += 1) {
      for (let x = 0; x < size; x += 1) {
        const at = ((size - 1 - y) * size + x) * 4; // bottom row first, blue first
        const want = (y * size + x) * 4;
        assert.deepEqual([bytes[at + 2], bytes[at + 1], bytes[at], bytes[at + 3]], [...drawn.subarray(want, want + 4)], `${size}: ${x},${y}`);
        assert.equal((mask[(size - 1 - y) * maskRow + (x >> 3)] >> (7 - (x & 7))) & 1, drawn[want + 3] === 0 ? 1 : 0, `${size}: the mask at ${x},${y}`);
      }
    }
  }
});

test('the icon is built, never committed: no picture, sound, font or other binary sits in the companion\'s sources', () => {
  const kept = new Set(['.js', '.mjs', '.json', '.html', '.css', '.lua', '.md', '.txt', '.c', '.h']);
  const odd = [];
  const walk = (dir) => {
    for (const entry of fs.readdirSync(dir, { withFileTypes: true })) {
      if (dir === COMPANION && ['node_modules', 'out', 'dist', 'lua'].includes(entry.name)) continue;
      const full = path.join(dir, entry.name);
      if (entry.isDirectory()) walk(full);
      else if (!kept.has(path.extname(entry.name))) odd.push(path.relative(COMPANION, full));
    }
  };
  walk(COMPANION);
  assert.deepEqual(odd, []);
});
