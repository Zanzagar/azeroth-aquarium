// A WebGL surface that is never on the page: it draws into its own canvas, which the look then copies onto the tank's. The
// reef and the fish each have one. Whatever goes wrong with the graphics card throws here, and painter.js draws the 2D tank.

// WebGL without a graphics card would keep the whole processor busy. These are the names it goes by.
const SOFTWARE = /swiftshader|llvmpipe|softpipe|software|basic render/i;

export const DROPPED = 'The graphics card dropped the picture';

// An error the painter reports as "unsupported": trying again cannot help on this computer.
const unsupported = (message) => Object.assign(new Error(message), { unsupported: true });

// A canvas gives its memory back at once when it has no size.
export function empty(canvas) {
  canvas.width = 0;
  canvas.height = 0;
}

export const present = (made, what) => {
  if (!made) throw new Error(`The graphics card gave no ${what}`);
  return made;
};

function compile(gl, vertex, fragment) {
  const program = present(gl.createProgram(), 'program');
  try {
    for (const [type, source] of [[gl.VERTEX_SHADER, vertex], [gl.FRAGMENT_SHADER, fragment]]) {
      const shader = present(gl.createShader(type), 'shader');
      gl.attachShader(program, shader);
      gl.deleteShader(shader); // the program keeps it for as long as it needs it
      gl.shaderSource(shader, source);
      gl.compileShader(shader);
      if (!gl.getShaderParameter(shader, gl.COMPILE_STATUS)) throw new Error(gl.getShaderInfoLog(shader));
    }
    gl.linkProgram(program);
    if (!gl.getProgramParameter(program, gl.LINK_STATUS)) throw new Error(gl.getProgramInfoLog(program));
  } catch (error) {
    gl.deleteProgram(program);
    throw error;
  }
  return program;
}

// openSurface({ createCanvas, allowSoftware, stencil, vertex, fragment, uniforms }) -> the surface. stencil: each pixel gets a number
// besides, from 0 to 255, that a drawing can leave and ask for:
//   canvas, gl;
//   start()          compiles the two shaders and makes ready to draw solid shapes. started() says whether that is done;
//   uniform          the shaders' uniforms by the names in uniforms, once started;
//   load(key, indices, streams)  puts a shape into the card's memory. streams are the vertices' numbers, for the shader's
//                    inputs in their order: [numbers, sizes], where sizes says how many of them each input takes in turn;
//   shapeOf(key), has(key), release(key), releaseAllBut(key);
//   resize(width, height), in pixels;
//   alive(), check() throw when the card is lost, and check() also when it reported an error;
//   close()          releases everything, and may come twice.
export function openSurface({ createCanvas, allowSoftware, stencil = false, vertex, fragment, uniforms }) {
  const canvas = createCanvas();
  const shapes = new Map();
  const uniform = {};
  let gl = null;
  let program = null;

  function close() {
    try {
      releaseAllBut(null);
      if (program) gl.deleteProgram(program);
      program = null;
      gl?.getExtension('WEBGL_lose_context')?.loseContext();
    } finally {
      empty(canvas);
    }
  }

  // Throws when this computer cannot do it, or the card is lost already.
  function askTheCard() {
    gl = canvas.getContext('webgl2', { alpha: true, antialias: true, depth: true, stencil, failIfMajorPerformanceCaveat: !allowSoftware });
    if (!gl) throw unsupported('No WebGL 2 with a graphics card');
    const names = gl.getExtension('WEBGL_debug_renderer_info');
    const renderer = String(gl.getParameter(names ? names.UNMASKED_RENDERER_WEBGL : gl.RENDERER));
    const attributes = gl.getContextAttributes();
    if (gl.isContextLost()) throw new Error(DROPPED); // the answers above are empty then, and say nothing about the card
    if (!allowSoftware && SOFTWARE.test(renderer)) throw unsupported(`WebGL runs without a graphics card: ${renderer}`);
    if (!attributes.depth) throw unsupported('No depth buffer');
  }
  try {
    askTheCard();
  } catch (error) {
    close(); // nobody else holds it yet
    throw error;
  }

  function start() {
    program = compile(gl, vertex, fragment);
    for (const name of uniforms) uniform[name] = gl.getUniformLocation(program, name);
    gl.useProgram(program);
    gl.enable(gl.DEPTH_TEST);
  }

  function load(key, indices, streams) {
    const shape = { buffers: [], vertexArray: null, count: indices.length };
    shapes.set(key, shape); // first, so that a shape that fails half way is still released
    shape.vertexArray = present(gl.createVertexArray(), 'vertex array');
    gl.bindVertexArray(shape.vertexArray);
    function fill(target, data) {
      const buffer = present(gl.createBuffer(), 'buffer');
      shape.buffers.push(buffer);
      gl.bindBuffer(target, buffer);
      gl.bufferData(target, data, gl.STATIC_DRAW);
    }
    let input = 0;
    for (const [numbers, sizes] of streams) {
      fill(gl.ARRAY_BUFFER, numbers);
      const bytes = numbers.BYTES_PER_ELEMENT;
      const vertexBytes = bytes * sizes.reduce((sum, size) => sum + size);
      let first = 0;
      for (const size of sizes) {
        gl.enableVertexAttribArray(input);
        gl.vertexAttribPointer(input, size, gl.FLOAT, false, vertexBytes, first);
        input += 1;
        first += size * bytes;
      }
    }
    fill(gl.ELEMENT_ARRAY_BUFFER, indices);
    gl.bindVertexArray(null);
    return shape;
  }
  function release(key) {
    const { buffers, vertexArray } = shapes.get(key);
    gl.deleteVertexArray(vertexArray);
    for (const buffer of buffers) gl.deleteBuffer(buffer);
    shapes.delete(key);
  }
  function releaseAllBut(kept) {
    for (const key of [...shapes.keys()]) if (key !== kept) release(key);
  }

  function resize(width, height) {
    if (canvas.width === width && canvas.height === height) return;
    canvas.width = width;
    canvas.height = height;
    if (gl.drawingBufferWidth !== width || gl.drawingBufferHeight !== height) {
      throw new Error('The graphics card has no room for the picture');
    }
  }

  function alive() {
    if (gl.isContextLost()) throw new Error(DROPPED);
  }
  // Asking for errors makes the processor wait for the card, so this is asked once after each step or frame, not each draw.
  function check() {
    alive();
    const error = gl.getError();
    if (error !== gl.NO_ERROR) throw new Error(`The graphics card reported error ${error}`);
  }

  return { canvas, gl, uniform, start, load, release, releaseAllBut, resize, alive, check, close,
    started: () => program !== null, has: (key) => shapes.has(key), shapeOf: (key) => shapes.get(key) };
}
