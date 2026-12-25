'use strict';
// Stand-in canvases for the looks' tests: a 2D context that records every mark in canvas pixels, and a WebGL 2 context
// (look-gl.js) that counts what it made and released. Unlike mock-canvas.js it keeps whole paths and drawn pictures, so two
// drawings can be compared mark by mark. It throws on any method or property it does not know.
const { createGl } = require('./look-gl.js');

const DEFAULTS = { fillStyle: '#000000', strokeStyle: '#000000', lineWidth: 1, globalAlpha: 1, filter: 'none',
  lineJoin: 'miter', lineCap: 'butt', font: '10px sans-serif', textAlign: 'start', textBaseline: 'alphabetic', shadowColor: 'rgba(0, 0, 0, 0)',
  shadowOffsetX: 0, shadowOffsetY: 0, shadowBlur: 0 };

// createCanvases({ gl, no2d }) -> { create, all, pixels }: create() makes a canvas, as document.createElement('canvas')
// does. gl holds createGl's options, for the WebGL contexts they give, or null for a computer without WebGL 2. no2d is for
// a computer with no room for another picture.
function createCanvases({ gl = {}, no2d = false } = {}) {
  const all = [];
  function create(width = 300, height = 150) {
    const contexts = {};
    const listeners = [];
    const canvas = { width, height, marks: [], contexts,
      getContext(kind, attributes) {
        if (contexts[kind] !== undefined) return contexts[kind];
        if (kind === '2d') contexts[kind] = no2d ? null : recorder(canvas);
        else if (kind === 'webgl2') contexts[kind] = gl === null ? null : createGl(canvas, attributes, gl);
        else throw new Error(`the stand-in canvas has no ${kind}`);
        return contexts[kind];
      },
      // lose(): the computer takes the picture's memory back, and later gives an empty picture again.
      addEventListener(type, listener) { listeners.push([type, listener]); },
      lose() {
        canvas.marks.length = 0;
        for (const [type, listener] of listeners) if (type === 'contextlost') listener({ type });
      } };
    all.push(canvas);
    return canvas;
  }
  // pixels() is what every canvas made so far still holds.
  return { create, all, pixels: () => all.reduce((sum, c) => sum + c.width * c.height, 0) };
}

function recorder(canvas) {
  let state = { ...DEFAULTS, matrix: [1, 0, 0, 1, 0, 0] };
  let stack = [];
  let path = [];
  const at = (x, y) => {
    const [a, b, c, d, e, f] = state.matrix;
    if (!Number.isFinite(x) || !Number.isFinite(y)) throw new Error(`a bad coordinate: ${x}, ${y}`);
    return [a * x + c * y + e, b * x + d * y + f];
  };
  const multiply = ([a, b, c, d, e, f]) => {
    const [A, B, C, D, E, F] = state.matrix;
    state.matrix = [A * a + C * b, B * a + D * b, A * c + C * d, B * c + D * d, A * e + C * f + E, B * e + D * f + F];
  };
  // A gradient as it falls on the canvas: its points through the transform it is used with, and how far each circle reaches
  // sideways and down. A mirrored circle is the same circle.
  const circle = (x, y, r) => {
    const [a, b, c, d] = state.matrix;
    return { centre: at(x, y), reach: [r * Math.hypot(a, c), r * Math.hypot(b, d)] };
  };
  const styled = (style) => {
    if (typeof style === 'string') return style;
    const { kind, args, stops } = style;
    if (kind === 'linear') return { kind, from: at(args[0], args[1]), to: at(args[2], args[3]), stops: [...stops] };
    const [x0, y0, r0, x1, y1, r1] = args;
    return { kind, inner: circle(x0, y0, r0), outer: circle(x1, y1, r1), stops: [...stops] };
  };
  const mark = (op, more) => canvas.marks.push({ op, alpha: state.globalAlpha, filter: state.filter, ...more });
  const gradient = (kind, args) => {
    if (!args.every(Number.isFinite)) throw new Error(`a bad ${kind} gradient: ${args}`);
    const stops = [];
    return { kind, args, stops, addColorStop: (offset, colour) => stops.push([offset, colour]) };
  };
  const boxOf = (x, y, w, h) => {
    const all = [at(x, y), at(x + w, y), at(x, y + h), at(x + w, y + h)];
    return [0, 1].flatMap((k) => [Math.min(...all.map((p) => p[k])), Math.max(...all.map((p) => p[k]))]); // x0, x1, y0, y1
  };
  const corners = (x, y, w, h) => ({ corner: at(x, y), right: at(x + w, y), down: at(x, y + h) });

  const methods = {
    isContextLost: () => canvas.gone === true,
    save() { stack.push({ ...state }); },
    restore() { if (stack.length) state = stack.pop(); },
    reset() {
      state = { ...DEFAULTS, matrix: [1, 0, 0, 1, 0, 0] };
      stack = [];
      canvas.marks.length = 0;
    },
    translate(x, y) { multiply([1, 0, 0, 1, x, y]); },
    scale(x, y) { multiply([x, 0, 0, y, 0, 0]); },
    rotate(t) { multiply([Math.cos(t), Math.sin(t), -Math.sin(t), Math.cos(t), 0, 0]); },
    setTransform(...m) { state.matrix = m.length === 1 ? [m[0].a, m[0].b, m[0].c, m[0].d, m[0].e, m[0].f] : m; },
    getTransform() {
      const [a, b, c, d, e, f] = state.matrix;
      return { a, b, c, d, e, f };
    },
    beginPath() { path = []; },
    closePath() { path.push(['Z']); },
    moveTo(x, y) { path.push(['M', at(x, y)]); },
    lineTo(x, y) { path.push(['L', at(x, y)]); },
    quadraticCurveTo(cx, cy, x, y) { path.push(['Q', at(cx, cy), at(x, y)]); },
    bezierCurveTo(ax, ay, bx, by, x, y) { path.push(['C', at(ax, ay), at(bx, by), at(x, y)]); },
    ellipse(x, y, rx, ry, turn, from, to) {
      const [c, s] = [Math.cos(turn), Math.sin(turn)];
      path.push(['O', at(x, y), at(x + rx * c, y + rx * s), at(x - ry * s, y + ry * c), from, to]);
    },
    arc(x, y, r, from, to) { methods.ellipse(x, y, r, r, 0, from, to); },
    fill() { mark('fill', { style: styled(state.fillStyle), path }); },
    stroke() {
      const [a, b] = state.matrix;
      mark('stroke', { style: styled(state.strokeStyle), path, lineWidth: state.lineWidth * Math.hypot(a, b) });
    },
    // A line of text, with the most room it may take: it is drawn narrower rather than wider than that.
    fillText(text, x, y, room) {
      const [a, , , d] = state.matrix;
      mark('text', { text, style: styled(state.fillStyle), place: at(x, y), room: room * a, height: parseFloat(state.font) * d });
    },
    fillRect(...box) { mark('rect', { style: styled(state.fillStyle), box: boxOf(...box) }); },
    clearRect(...box) { mark('clear', { box: boxOf(...box) }); },
    createLinearGradient: (...args) => gradient('linear', args),
    createRadialGradient: (...args) => gradient('radial', args),
    // (image, x, y), (image, x, y, w, h) or (image, sx, sy, sw, sh, x, y, w, h). A WebGL canvas is remembered as it was
    // drawn last.
    drawImage(image, ...box) {
      if (box.length === 2) box.push(image.width, image.height);
      if (!(image.width > 0 && image.height > 0)) throw new Error('an empty picture');
      const source = box.length === 8 ? box.slice(0, 4) : [0, 0, image.width, image.height];
      mark('image', { image, source, shown: image.contexts.webgl2 ? image.contexts.webgl2.shown() : null, ...corners(...box.slice(-4)) });
    },
  };
  return new Proxy({}, {
    get(_, key) {
      if (key === 'canvas') return canvas;
      if (key === 'depth') return stack.length;
      if (Object.hasOwn(methods, key)) return methods[key];
      if (Object.hasOwn(DEFAULTS, key)) return state[key];
      throw new Error(`the stand-in context has no ${String(key)}`);
    },
    set(_, key, value) {
      if (!Object.hasOwn(DEFAULTS, key)) throw new Error(`the stand-in context has no settable ${String(key)}`);
      state[key] = value;
      return true;
    },
  });
}

module.exports = { createCanvases };
