'use strict';
// A recording stand-in for a canvas 2D context, for test/renderer/draw.test.js. It records every style set, gradient
// and text, tracks the full transform (translate, scale, rotate, setTransform, save, restore), and works out the
// canvas-space box of everything that puts ink down. It throws on any method or property it does not know, so draw.js
// cannot use an unmocked API unnoticed.
//
// Ink boxes are conservative: a curve's box holds all its control points (a Bezier curve stays inside their hull), an
// arc or ellipse counts as whole, and a stroke grows by half its line width, or by the miter limit's reach for miter
// joins, mapped through the transform along each canvas axis.

const STYLE_PROPS = ['fillStyle', 'strokeStyle', 'shadowColor'];
const PLAIN_PROPS = ['lineWidth', 'globalAlpha', 'font', 'textAlign', 'textBaseline', 'shadowOffsetX', 'shadowOffsetY',
  'shadowBlur', 'lineCap', 'lineJoin', 'miterLimit'];
const DEFAULTS = {
  fillStyle: '#000000', strokeStyle: '#000000', shadowColor: 'rgba(0, 0, 0, 0)', lineWidth: 1, globalAlpha: 1,
  font: '10px sans-serif', textAlign: 'start', textBaseline: 'alphabetic', shadowOffsetX: 0, shadowOffsetY: 0,
  shadowBlur: 0, lineCap: 'butt', lineJoin: 'miter', miterLimit: 10,
};

function createMockContext({ width = 640, height = 400 } = {}) {
  const record = { styles: [], gradients: [], inks: [], texts: [], images: [], fonts: [] };
  let state = { ...DEFAULTS, matrix: [1, 0, 0, 1, 0, 0] };
  const stack = [];
  let path = [];

  const apply = ([a, b, c, d, e, f], x, y) => [a * x + c * y + e, b * x + d * y + f];
  // How far a local offset of length 1 can reach along canvas x and y: the norms of the transform's rows.
  const reachOf = ([a, b, c, d]) => [Math.hypot(a, c), Math.hypot(b, d)];
  const addPoint = (x, y) => { path.push(apply(state.matrix, x, y)); };
  // A local axis-aligned box, transformed: its four corners.
  const addBox = (x0, y0, x1, y1) => { addPoint(x0, y0); addPoint(x1, y0); addPoint(x0, y1); addPoint(x1, y1); };
  const finite = (...v) => v.every(Number.isFinite);

  function boxOf(points, [gx, gy]) {
    const xs = points.map((p) => p[0]);
    const ys = points.map((p) => p[1]);
    return [Math.min(...xs) - gx, Math.min(...ys) - gy, Math.max(...xs) + gx, Math.max(...ys) + gy];
  }

  function ink(op, style, points, grow) {
    if (points.length === 0) return;
    record.inks.push({ op, style, alpha: state.globalAlpha, box: boxOf(points, grow) });
  }

  // [grow x, grow y]. A miter join can reach miterLimit half-widths out; a square cap's corner reaches sqrt(2).
  function strokeGrow() {
    const reach = Math.max(state.lineJoin === 'miter' ? state.miterLimit : 1, state.lineCap === 'square' ? Math.SQRT2 : 1);
    return reachOf(state.matrix).map((r) => (state.lineWidth / 2) * reach * r);
  }

  function gradient(kind, args) {
    if (!finite(...args)) throw new Error(`${kind} with a bad number: ${args}`);
    const g = { kind, args, stops: [], addColorStop(offset, colour) { this.stops.push([offset, colour]); } };
    record.gradients.push(g);
    return g;
  }

  const methods = {
    save() { stack.push({ ...state, matrix: [...state.matrix] }); },
    restore() { if (stack.length) state = stack.pop(); },
    translate(x, y) {
      const [a, b, c, d, e, f] = state.matrix;
      state.matrix = [a, b, c, d, a * x + c * y + e, b * x + d * y + f];
    },
    scale(sx, sy) {
      const [a, b, c, d, e, f] = state.matrix;
      state.matrix = [a * sx, b * sx, c * sy, d * sy, e, f];
    },
    rotate(t) {
      const [a, b, c, d, e, f] = state.matrix;
      const [cos, sin] = [Math.cos(t), Math.sin(t)];
      state.matrix = [a * cos + c * sin, b * cos + d * sin, c * cos - a * sin, d * cos - b * sin, e, f];
    },
    setTransform(a, b, c, d, e, f) { state.matrix = [a, b, c, d, e, f]; },
    resetTransform() { state.matrix = [1, 0, 0, 1, 0, 0]; },
    beginPath() { path = []; },
    closePath() {},
    moveTo(x, y) { if (!finite(x, y)) throw new Error('moveTo with a bad number'); addPoint(x, y); },
    lineTo(x, y) { if (!finite(x, y)) throw new Error('lineTo with a bad number'); addPoint(x, y); },
    quadraticCurveTo(cx, cy, x, y) {
      if (!finite(cx, cy, x, y)) throw new Error('quadraticCurveTo with a bad number');
      addPoint(cx, cy); addPoint(x, y);
    },
    bezierCurveTo(c1x, c1y, c2x, c2y, x, y) {
      if (!finite(c1x, c1y, c2x, c2y, x, y)) throw new Error('bezierCurveTo with a bad number');
      addPoint(c1x, c1y); addPoint(c2x, c2y); addPoint(x, y);
    },
    arc(x, y, r) {
      if (!finite(x, y, r) || r < 0) throw new Error('arc with a bad number');
      addBox(x - r, y - r, x + r, y + r);
    },
    ellipse(x, y, rx, ry, rotation = 0) {
      if (!finite(x, y, rx, ry, rotation) || rx < 0 || ry < 0) throw new Error('ellipse with a bad number');
      const hw = Math.hypot(rx * Math.cos(rotation), ry * Math.sin(rotation));
      const hh = Math.hypot(rx * Math.sin(rotation), ry * Math.cos(rotation));
      addBox(x - hw, y - hh, x + hw, y + hh);
    },
    rect(x, y, w, h) { addBox(x, y, x + w, y + h); },
    fill() { ink('fill', state.fillStyle, path, [0, 0]); },
    stroke() { ink('stroke', state.strokeStyle, path, strokeGrow()); },
    fillRect(x, y, w, h) {
      const saved = path;
      path = [];
      addBox(x, y, x + w, y + h);
      ink('fillRect', state.fillStyle, path, [0, 0]);
      path = saved;
    },
    clearRect() {},
    fillText(text, x, y, maxWidth) {
      record.texts.push({ text, x, y, maxWidth, font: state.font, fillStyle: state.fillStyle, textAlign: state.textAlign,
        shadowColor: state.shadowColor, shadowOffsetX: state.shadowOffsetX, shadowOffsetY: state.shadowOffsetY,
        at: apply(state.matrix, x, y) });
    },
    measureText(text) { return { width: String(text).length * (parseFloat(state.font) || 10) * 0.55 }; },
    createLinearGradient(...args) { return gradient('linear', args); },
    createRadialGradient(...args) { return gradient('radial', args); },
    drawImage(...args) { record.images.push(args); },
  };

  const ctx = new Proxy({}, {
    get(_, key) {
      if (key === 'canvas') return { width, height };
      if (Object.hasOwn(methods, key)) return methods[key];
      if (STYLE_PROPS.includes(key) || PLAIN_PROPS.includes(key)) return state[key];
      throw new Error(`the mock canvas has no ${String(key)}`);
    },
    set(_, key, value) {
      if (STYLE_PROPS.includes(key)) {
        record.styles.push({ prop: key, value });
        state[key] = value;
        return true;
      }
      if (PLAIN_PROPS.includes(key)) {
        if (key === 'font') record.fonts.push(value);
        state[key] = value;
        return true;
      }
      throw new Error(`the mock canvas has no settable ${String(key)}`);
    },
  });
  return { ctx, record };
}

module.exports = { createMockContext };
