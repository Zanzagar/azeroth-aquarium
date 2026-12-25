// 'moonbell', the look the owner chose for the desktop tank on 2026-12-25 (docs/design/owner-forks.md, "Moonbell HD is the
// desktop tank's look"). Art of a later look goes into a folder of its own that keeps to the same contract:
//   name            its name, for a setting;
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

// For Status. The save holds fish and nothing else, so the player must not take the scenery for something they own.
export const DESCRIPTION = 'The fish are from your save. The reef is scenery: the treasure chest, the pearl shell, the jellyfish '
  + 'and everything else in it are not things you have caught.';

// openMoonbell({ createCanvas, buildPiece, allowSoftware }) -> the look. The options are for tests (reef.js).
export function openMoonbell(options) {
  const reef = openReef(options);
  return {
    name: 'moonbell',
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
