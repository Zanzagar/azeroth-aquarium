'use strict';
// A stand-in WebGL 2 context for the looks' tests. It draws nothing: it keeps the uniforms, viewport and triangles of each
// draw, and which of the objects it made are still alive.

const MADE = ['Buffer', 'VertexArray', 'Program', 'Shader'];

// createGl(canvas, attributes, options) -> the context. options:
//   renderer: the graphics card's name; caveat: WebGL runs without a card, so a page that asks for one gets null;
//   fails: 'compile', 'link', 'memory' or one of MADE, for what goes wrong;
//   smaller: the drawing buffer comes out smaller than the canvas; noDepth: it has no depth buffer;
//   dead: true when the context is lost from the start, 'asked' when that happens as the page asks about the card.
function createGl(canvas, attributes = {}, { renderer = 'A graphics card', caveat = false, fails = null, smaller = false, noDepth = false,
  dead = false } = {}) {
  if (caveat && attributes.failIfMajorPerformanceCaveat) return null;
  const alive = new Set();
  const uniforms = new Map();
  let draws = [];
  let viewport = [0, 0, canvas.width, canvas.height];
  let vertexArray = null;
  let lost = dead === true; // a lost context answers most questions with null
  const constant = new Map();

  const gl = {
    alive, options: { fails },
    lose() { lost = true; },
    isContextLost: () => lost,
    getContextAttributes: () => (lost ? null : { ...attributes, depth: attributes.depth && !noDepth }),
    get drawingBufferWidth() { return smaller ? canvas.width - 1 : canvas.width; },
    get drawingBufferHeight() { return canvas.height; },
    getExtension(name) {
      if (lost) return null;
      if (name === 'WEBGL_lose_context') return { loseContext() { lost = true; } };
      if (name === 'WEBGL_debug_renderer_info') return { UNMASKED_RENDERER_WEBGL: 'unmasked renderer' };
      return null;
    },
    getParameter(name) {
      if (dead === 'asked') lost = true;
      return !lost && name === 'unmasked renderer' ? renderer : null;
    },
    getShaderParameter: () => gl.options.fails !== 'compile',
    getProgramParameter: () => gl.options.fails !== 'link',
    getShaderInfoLog: () => 'the shader does not compile',
    getProgramInfoLog: () => 'the program does not link',
    getUniformLocation: (_, name) => name,
    getError: () => (gl.options.fails === 'memory' ? 1285 : 0),
    viewport(...box) { viewport = box; },
    clear() { draws = []; },
    bindVertexArray(v) { vertexArray = v; },
    bufferData(target, data) { if (vertexArray) (vertexArray.data ??= []).push(data); },
    drawElements(mode, count, type, offset) {
      if (!vertexArray || !alive.has(vertexArray)) throw new Error('drew a released piece');
      draws.push({ count, offset, viewport, vertexArray, uniforms: Object.fromEntries(uniforms) });
    },
    // What the canvas shows: its size and the draws since it was last cleared.
    shown: () => ({ width: canvas.width, height: canvas.height, draws: [...draws] }),
  };
  for (const kind of MADE) {
    gl[`create${kind}`] = () => {
      if (gl.options.fails === kind) return null;
      const made = { kind };
      alive.add(made);
      return made;
    };
    gl[`delete${kind}`] = (made) => { alive.delete(made); };
  }
  for (const size of ['1f', '1i', '2f', '3f', '4f']) {
    gl[`uniform${size}`] = (name, ...values) => {
      if (!values.every(Number.isFinite)) throw new Error(`a bad number for ${name}: ${values}`);
      uniforms.set(name, values);
    };
  }
  gl.uniform4fv = (name, values) => gl.uniform4f(name, ...values); // a whole list of points
  // Every other call does nothing, and every constant is a number of its own.
  return new Proxy(gl, { get(target, key) {
    if (key in target) return target[key];
    if (/^[A-Z][A-Z0-9_]*$/.test(String(key))) {
      if (key === 'NO_ERROR') return 0;
      if (!constant.has(key)) constant.set(key, constant.size + 1);
      return constant.get(key);
    }
    return () => {};
  } });
}

module.exports = { createGl };
