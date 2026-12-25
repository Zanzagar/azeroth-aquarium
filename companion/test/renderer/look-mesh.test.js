'use strict';
// The twelve scenery shapes of the Moonbell look (src/renderer/look/moonbell/reef-mesh.js), against the art study they were
// ported from (art/moonbell-hd/tide.js). Evidence: WSL-verified numbers. How they look is judged from pictures.
const test = require('node:test');
const assert = require('node:assert/strict');
const path = require('node:path');
const { studyShapes } = require('../helpers/look-study.js');

const load = () => import(path.resolve(__dirname, '../../src/renderer/look/moonbell/reef-mesh.js'));

const FLOATS = 10; // per vertex: position, normal, colour and material
// Each piece's vertices and triangles, counted from the study: 382,427 and 587,845 in all.
const COUNTS = [
  ['Tide arch', 50149, 77262], ['Fan coral', 58303, 76976], ['Pearl shell', 48038, 82600],
  ['Lost coffer', 57314, 80024], ['Violet crystal', 22578, 29620], ['Sea grass', 34853, 58700],
  ['Moon jelly', 29729, 50829], ['Basalt shelf', 8204, 14652], ['Reef star', 13104, 19838],
  ['Lantern kelp', 8519, 12880], ['Feather garden', 12045, 18280], ['Sand ripples', 39591, 66184],
];

test('every piece has the study\'s name and its vertex and triangle counts', async () => {
  const { PIECE_NAMES, buildPiece } = await load();
  assert.deepEqual([...PIECE_NAMES], COUNTS.map(([name]) => name));
  let [vertices, triangles] = [0, 0];
  for (const [i, [name, ...counts]] of COUNTS.entries()) {
    const mesh = buildPiece(i);
    const built = [mesh.vertices.length / FLOATS, mesh.indices.length / 3];
    assert.deepEqual(built, counts, name);
    vertices += built[0];
    triangles += built[1];
  }
  assert.deepEqual([vertices, triangles], [382427, 587845]);
});

test('every vertex and triangle is the study\'s own, within 1e-6, and no number is invalid', async () => {
  const { buildPiece } = await load();
  const study = studyShapes();
  for (const [i, [name]] of COUNTS.entries()) {
    const { vertices, indices } = buildPiece(i);
    const { a, b } = study.build(i);
    assert.ok(vertices.every(Number.isFinite), `${name}: an invalid number`);
    let furthest = 0;
    for (let k = 0; k < a.length; k++) furthest = Math.max(furthest, Math.abs(vertices[k] - a[k]));
    assert.ok(furthest <= 1e-6, `${name}: a value is ${furthest} away from the study's`);
    // Compared by hand: a failing deepEqual would print two whole meshes.
    assert.ok(indices.length === b.length && indices.every((v, k) => v === b[k]), `${name}: other triangles than the study's`);
    assert.ok(indices.every((v) => v < vertices.length / FLOATS), `${name}: a triangle without a vertex`);
  }
});

test('a piece is the same every time, whatever was built before it', async () => {
  const { buildPiece } = await load();
  const first = buildPiece(7); // its rocks' sizes and places are random numbers
  buildPiece(1);
  assert.ok(buildPiece(7).vertices.every((v, k) => v === first.vertices[k]));
});
