// What the pages of the picture check (scripts/check-art.mjs) share: canvases, how far two pictures are apart, and the art
// study's reef.
export function newCanvas(width, height) {
  const canvas = document.createElement('canvas');
  canvas.width = width;
  canvas.height = height;
  return canvas;
}
export const pixelsOf = (canvas) => canvas.getContext('2d').getImageData(0, 0, canvas.width, canvas.height).data;

// How far one picture is from another, over red, green and blue from 0 to 255: the mean, and the share of pixels where any
// of them is more than 32 apart. With masks, only where one of those pictures is not clear. box is the part to look at, as
// getImageData takes it.
export function difference(a, b, masks = [], box = [0, 0, a.width, a.height]) {
  const [p, q, ...solid] = [a, b, ...masks].map((canvas) => canvas.getContext('2d').getImageData(...box).data);
  let [sum, far, count] = [0, 0, 0];
  for (let i = 0; i < p.length; i += 4) {
    if (solid.length > 0 && solid.every((data) => data[i + 3] === 0)) continue;
    count += 1;
    const d = [0, 1, 2].map((k) => Math.abs(p[i + k] - q[i + k]));
    sum += d[0] + d[1] + d[2];
    if (Math.max(...d) > 32) far += 1;
  }
  return { mean: sum / (count * 3), far: far / count };
}

// The study's reef at a moment, drawn by its own code: { canvas, scene, close }. studySource and shapesSource are look-study.js's texts. scene is
// what draws it, and stays usable until close().
export function studyReef({ width, height, night, time }, { studySource, shapesSource }) {
  const surfaces = [];
  const createCanvas = () => {
    surfaces.push(newCanvas(300, 150));
    return surfaces.at(-1);
  };
  const shapes = new Function(shapesSource)();
  const scene = new Function('page', studySource)({ createCanvas, shapes, night });
  const canvas = newCanvas(width, height);
  const ctx = canvas.getContext('2d');
  scene.water(ctx, width, height, time, 1, night);
  scene.props(ctx, width, height);
  return { canvas, scene, close: () => { for (const surface of surfaces) surface.width = 0; } };
}
