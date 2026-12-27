'use strict';
// A stand-in WebGL 2 context for the looks' tests. It draws nothing: it keeps the uniforms, viewport, triangles and stencil of
// each draw, and which of the objects it made are still alive. A draw's stencil is null while that test is off, else { func,
// mark, op }: how a pixel's number is compared with mark, and what becomes of it where the pixel fails that, lies behind another, or is drawn.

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
  let cleared = 0;
  let viewport = [0, 0, canvas.width, canvas.height];
  let vertexArray = null;
  let lost = dead === true; // a lost context answers most questions with null
  let stencil = { on: false, func: 'ALWAYS', mark: 0, op: ['KEEP', 'KEEP', 'KEEP'] };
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
    clear(what) {
      if (what & gl.COLOR_BUFFER_BIT) [draws, cleared] = [[], what];
      else draws.push({ cleared: what }); // in the middle of a picture
    },
    enable(what) { if (what === context.STENCIL_TEST) stencil = { ...stencil, on: true }; },
    disable(what) { if (what === context.STENCIL_TEST) stencil = { ...stencil, on: false }; },
    stencilFunc(func, mark, mask) {
      if (mask !== 255) throw new Error(`a stencil of 8 bits has no mask ${mask}`);
      stencil = { ...stencil, func: nameOf(func), mark };
    },
    stencilOp(...op) { stencil = { ...stencil, op: op.map(nameOf) }; },
    bindVertexArray(v) { vertexArray = v; },
    bufferData(target, data) { if (vertexArray) (vertexArray.data ??= []).push(data); },
    drawElements(mode, count, type, offset) {
      if (!vertexArray || !alive.has(vertexArray)) throw new Error('drew a released piece');
      draws.push({ count, offset, viewport, vertexArray, uniforms: Object.fromEntries(uniforms), stencil: stencil.on ? { func: stencil.func, mark: stencil.mark, op: stencil.op } : null });
    },
    // What the canvas shows: its size and the draws since it was last cleared.
    shown: () => ({ width: canvas.width, height: canvas.height, draws: [...draws] }),
    COLOR_BUFFER_BIT: 0x4000, DEPTH_BUFFER_BIT: 0x100, STENCIL_BUFFER_BIT: 0x400, // these are added up, so they have their real numbers
    cleared: () => cleared, // which of them the last clear emptied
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
  const nameOf = (value) => [...constant].find(([, number]) => number === value)?.[0];
  const context = new Proxy(gl, { get(target, key) {
    if (key in target) return target[key];
    if (/^[A-Z][A-Z0-9_]*$/.test(String(key))) {
      if (key === 'NO_ERROR') return 0;
      if (!constant.has(key)) constant.set(key, constant.size + 1);
      return constant.get(key);
    }
    return () => {};
  } });
  return context;
}

module.exports = { createGl };
