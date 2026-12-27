// Build step: the companion's icon, drawn here by code, so no picture file is ever committed (asap-plan.md sections 3.1
// and 3.6): a fish silhouette in NORMAL_FONT_COLOR on a disc of the tank's deep water, both colours from palette.js. It
// is our own drawing. icon.png (256 px) serves Linux; icon.ico serves the Windows tray, the windows and, when the app is
// packaged, the .exe. The output folder is companion/out/assets/ (gitignored).
//
// Usage: node scripts/make-icon.mjs [--out <folder>]
import fs from 'node:fs';
import path from 'node:path';
import zlib from 'node:zlib';
import { fileURLToPath } from 'node:url';
import { FONT_COLORS, WATER } from '../src/renderer/palette.js';

const COMPANION = path.resolve(path.dirname(fileURLToPath(import.meta.url)), '..');
export const ASSETS_DIR = path.join(COMPANION, 'out', 'assets');

// The sizes Windows picks from at 100 to 200 % scaling, and 256 for large views (Electron's NativeImage documentation).
export const ICO_SIZES = [16, 20, 24, 32, 40, 48, 64, 256];
const PNG_SIZE = 256;

const rgbOf = (hex) => [1, 3, 5].map((i) => parseInt(hex.slice(i, i + 2), 16));
const GOLD = rgbOf(FONT_COLORS.normal);
const DARK = rgbOf(WATER.day.bottom);

// The drawing, in a unit square with y down: the disc, and the fish facing right.
const inEllipse = (x, y, cx, cy, rx, ry) => ((x - cx) / rx) ** 2 + ((y - cy) / ry) ** 2 <= 1;

function inPolygon(x, y, points) {
  let inside = false;
  for (let i = 0, j = points.length - 1; i < points.length; j = i, i += 1) {
    const [[ax, ay], [bx, by]] = [points[i], points[j]];
    if ((ay > y) !== (by > y) && x < ((bx - ax) * (y - ay)) / (by - ay) + ax) inside = !inside;
  }
  return inside;
}

const TAIL = [[0.37, 0.5], [0.13, 0.32], [0.2, 0.5], [0.13, 0.68]];
const BACK_FIN = [[0.45, 0.38], [0.56, 0.24], [0.67, 0.38]];
const inDisc = (x, y) => inEllipse(x, y, 0.5, 0.5, 0.5, 0.5);
const inFish = (x, y) => !inEllipse(x, y, 0.72, 0.455, 0.03, 0.03)
  && (inEllipse(x, y, 0.57, 0.5, 0.28, 0.165) || inPolygon(x, y, TAIL) || inPolygon(x, y, BACK_FIN));

// drawIcon(size) -> size x size RGBA pixels, top row first. Each pixel's colour and opacity come from how much of it the
// fish and the disc cover, so the edges stay smooth at every size.
export function drawIcon(size) {
  const pixels = new Uint8ClampedArray(size * size * 4);
  const steps = size > 64 ? 4 : 8;
  for (let y = 0; y < size; y += 1) {
    for (let x = 0; x < size; x += 1) {
      let disc = 0;
      let fish = 0;
      for (let k = 0; k < steps * steps; k += 1) {
        const u = (x + ((k % steps) + 0.5) / steps) / size;
        const v = (y + (Math.floor(k / steps) + 0.5) / steps) / size;
        if (!inDisc(u, v)) continue;
        disc += 1;
        if (inFish(u, v)) fish += 1;
      }
      if (disc === 0) continue;
      const share = fish / disc;
      pixels.set([...DARK.map((dark, c) => dark + (GOLD[c] - dark) * share), (255 * disc) / (steps * steps)], (y * size + x) * 4);
    }
  }
  return pixels;
}

const CRC_TABLE = Array.from({ length: 256 }, (_, n) => {
  let c = n;
  for (let k = 0; k < 8; k += 1) c = c & 1 ? (c >>> 1) ^ 0xEDB88320 : c >>> 1;
  return c;
});
const crc32 = (bytes) => (bytes.reduce((crc, byte) => (crc >>> 8) ^ CRC_TABLE[(crc ^ byte) & 0xFF], 0xFFFFFFFF) ^ 0xFFFFFFFF) >>> 0;

function chunk(type, data) {
  const typed = Buffer.concat([Buffer.from(type, 'latin1'), data]);
  const out = Buffer.alloc(typed.length + 8);
  out.writeUInt32BE(data.length, 0);
  typed.copy(out, 4);
  out.writeUInt32BE(crc32(typed), typed.length + 4);
  return out;
}

// An 8-bit RGBA PNG, its rows unfiltered (RFC 2083).
function encodePng(size, pixels) {
  const header = Buffer.alloc(13);
  header.writeUInt32BE(size, 0);
  header.writeUInt32BE(size, 4);
  header.set([8, 6, 0, 0, 0], 8);
  const rows = Buffer.alloc(size * (1 + size * 4));
  for (let y = 0; y < size; y += 1) rows.set(pixels.subarray(y * size * 4, (y + 1) * size * 4), y * (1 + size * 4) + 1);
  return Buffer.concat([Buffer.from([0x89, 0x50, 0x4E, 0x47, 0x0D, 0x0A, 0x1A, 0x0A]), chunk('IHDR', header),
    chunk('IDAT', zlib.deflateSync(rows, { level: 9 })), chunk('IEND', Buffer.alloc(0))]);
}

// One icon image as Windows stores it: a 32-bit bitmap, bottom row first and blue first, then a 1-bit mask of what is
// clear. Its header counts both, so it gives twice the height.
function encodeBitmap(size, pixels) {
  const maskRow = Math.ceil(size / 32) * 4;
  const out = Buffer.alloc(40 + size * size * 4 + maskRow * size);
  out.writeUInt32LE(40, 0);
  out.writeInt32LE(size, 4);
  out.writeInt32LE(size * 2, 8);
  out.writeUInt16LE(1, 12);
  out.writeUInt16LE(32, 14);
  for (let y = 0; y < size; y += 1) {
    const row = size - 1 - y;
    for (let x = 0; x < size; x += 1) {
      const [r, g, b, a] = pixels.subarray((y * size + x) * 4);
      out.set([b, g, r, a], 40 + (row * size + x) * 4);
      if (a === 0) out[40 + size * size * 4 + row * maskRow + (x >> 3)] |= 0x80 >> (x & 7);
    }
  }
  return out;
}

// An .ico: a directory of images, one per size. Windows keeps the 256-pixel one as a PNG and reads the rest as bitmaps.
function encodeIco(images) {
  const directory = Buffer.alloc(6 + images.length * 16);
  directory.writeUInt16LE(1, 2);
  directory.writeUInt16LE(images.length, 4);
  let at = directory.length;
  images.forEach(({ size, data }, i) => {
    const entry = 6 + i * 16;
    directory.set([size % 256, size % 256, 0, 0], entry);
    directory.writeUInt16LE(1, entry + 4);
    directory.writeUInt16LE(32, entry + 6);
    directory.writeUInt32LE(data.length, entry + 8);
    directory.writeUInt32LE(at, entry + 12);
    at += data.length;
  });
  return Buffer.concat([directory, ...images.map(({ data }) => data)]);
}

// makeIcon({ outDir }) writes icon.png and icon.ico and returns their paths.
export function makeIcon({ outDir = ASSETS_DIR } = {}) {
  const images = ICO_SIZES.map((size) => ({ size, data: size === PNG_SIZE ? encodePng(size, drawIcon(size)) : encodeBitmap(size, drawIcon(size)) }));
  const png = path.join(outDir, 'icon.png');
  const ico = path.join(outDir, 'icon.ico');
  fs.mkdirSync(outDir, { recursive: true });
  fs.writeFileSync(png, encodePng(PNG_SIZE, drawIcon(PNG_SIZE)));
  fs.writeFileSync(ico, encodeIco(images));
  return [png, ico];
}

function parseArgs(argv) {
  if (argv.length === 0) return {};
  if (argv.length === 2 && argv[0] === '--out') return { outDir: path.resolve(argv[1]) };
  throw new Error('usage: node scripts/make-icon.mjs [--out <folder>]');
}

if (process.argv[1] && path.resolve(process.argv[1]) === fileURLToPath(import.meta.url)) {
  try {
    process.stdout.write(`drew ${makeIcon(parseArgs(process.argv.slice(2))).join(' and ')}\n`);
  } catch (err) {
    process.stderr.write(`make-icon: ${err.message}\n`);
    process.exitCode = 1;
  }
}
