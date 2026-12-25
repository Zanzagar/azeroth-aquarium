// 'moonbell', the look the owner chose for the desktop tank on 2026-12-25 (docs/design/owner-forks.md, "Moonbell HD is the
// desktop tank's look"). Art of a later look goes into a folder of its own that keeps to the same contract:
//   name            its name, as settings.json holds it;
//   message         where the empty tank's text has room, for draw.js: { at, width };
//   step(view)      does a small part of the work of getting ready, once a frame, before anything is drawn;
//   ready()         whether it can draw what the last step's view asked for;
//   backdrop(ctx, view)  draws everything behind the fish, over the whole tank;
//   fish(ctx, view)      draws the fish. Moonbell has none yet, so the tank's own sprites swim in front of the reef;
//   close()         releases everything. It may come at any time, and more than once.
// Opening a look, a step and drawing throw when it cannot go on (painter.js then draws the 2D tank). The error has
// unsupported: true when trying again cannot help on this computer.
// view holds width and height in the page's pixels, ratio (screen pixels to one of them), time in seconds, night, and the
// residents. ctx is a 2D context whose own scale is ratio.

import { openReef } from './reef.js';
import { drawLight, drawOrnamentLight } from './light.js';

// The empty tank's text stands below the jellyfish and above the ornaments, between the arch and the crystals. TUNABLE: at
// puts it into the middle of the only free band, from 0.586 to 0.704 of the height, at 960 by 600, where it is tallest for its
// tank. width ends just short of the arch.
const MESSAGE = Object.freeze({ at: 0.617, width: 0.52 });

// openMoonbell({ createCanvas, buildPiece, allowSoftware }) -> the look. The options are for tests (reef.js).
export function openMoonbell(options) {
  const reef = openReef(options);
  return {
    name: 'moonbell',
    message: MESSAGE,
    step: reef.step,
    ready: reef.ready,
    backdrop(ctx, view) {
      reef.drawBackdrop(ctx, view);
      reef.drawJellies(ctx, view);
      drawLight(ctx, view);
      reef.asBuilt(ctx, view, (built) => drawOrnamentLight(ctx, built));
      reef.drawOrnaments(ctx, view);
    },
    close: reef.close,
  };
}
