// 'moonbell', the look the owner chose for the desktop tank on 2026-12-25 (docs/design/owner-forks.md, "Moonbell HD is the
// desktop tank's look"). Art of a later look goes into a folder of its own that keeps to the same contract:
//   name            its name, as settings.json holds it;
//   message         where the empty tank's text has room, for draw.js: { at, bottom, width };
//   messageOn(view) the same for a page that shows a part of the tank, with middle besides: that place across the page;
//   step(view)      does a small part of the work of getting ready, once a frame, before anything is drawn;
//   ready()         whether it can draw what the last step's view asked for. Once it could, a fish that comes later does not
//                   change that: it appears when its shape is built. While the first fish are still awaited it cannot;
//   settled()       whether nothing is left to get ready at all;
//   backdrop(ctx, view)  draws everything behind the fish, over the whole tank;
//   fish(ctx, view)      draws the fish, in place of the tank's own sprites. A look without it leaves those in front;
//   poses()         how the fish of the last step are posed, as numbers, for a page on another display that draws the rest of
//                   the same tank: there they are the view's poses, and it draws the fish just so;
//   close()         releases everything. It may come at any time, and more than once.
// It is opened with { sceneryOnly }: true for a page that never has fish, on which it draws nothing that could be taken for one.
// Opening a look, a step and drawing throw when it cannot go on (painter.js then draws the 2D tank). The error has
// unsupported: true when trying again cannot help on this computer, and slow: true when the frames stayed late.
// view holds width and height in the page's pixels, ratio (screen pixels to one of them), time in seconds, night, waterOnly
// (draw no fish), sceneryOnly (nothing that could be taken for one either, for now), waiting (it is or was not known which fish
// there are, since the last frame), and the fish: residents and positions, as sim.js gives them, residents being the same list
// for as long as they are the same fish. width is the whole tank's. A page that shows only a part of it has a span as well
// (../panes.js), and ctx has its origin where the tank begins, to the left of the page. passed and due are how long the last
// frame took and should have taken, passed being 0 after a pause or a sleep (guard.js). ctx is a 2D context whose own scale is
// ratio.

import { LEAST_ROOM, PAD } from '../../draw.js';
import { createGuard } from '../guard.js';
import { openFish } from './fish.js';
import { roomForText } from './layout.js';
import { openReef } from './reef.js';
import { drawLight, drawOrnamentLight } from './light.js';

// The empty tank's text stands below the jellyfish and above the ornaments, between the arch and the crystals. TUNABLE: at
// puts it into the middle of the only free band, from 0.586 to 0.704 of the height, at 960 by 600, where it is tallest for its
// tank. bottom ends just above the coral, which only the text of a smaller tank would reach, and width just short of the arch.
const MESSAGE = Object.freeze({ at: 0.617, bottom: 0.703, width: 0.52 });
// TUNABLE: the longer line in Windows' own font at its largest, 18 pixels high, which it has on any display (draw.js), takes 506 of the
// page's pixels. The rest is air.
const TEXT_WIDTH = 530;
// Above every ornament: the highest, the arch, ends at 0.584 of the height. TUNABLE: at is as near to the usual place as that allows.
const ABOVE = Object.freeze({ at: 0.5, bottom: 0.58, width: 1 });

// On a page of a tank across several displays the ornaments stand elsewhere, so there the text moves aside for them. An upright
// display beside a wide one may have no stretch where it could be read. There it stands above them, in the middle of the page.
function messageOn(view) {
  if (!view.span) return MESSAGE;
  const { across } = view.span;
  const { from, to } = roomForText(view, TEXT_WIDTH);
  const middle = to - from < TEXT_WIDTH ? (from + to) / 2 : Math.min(to - TEXT_WIDTH / 2, Math.max(from + TEXT_WIDTH / 2, across / 2));
  const room = 2 * Math.min(middle - from, to - middle, middle - PAD, across - middle - PAD);
  return room < LEAST_ROOM ? { ...ABOVE, middle: across / 2 } : { ...MESSAGE, middle, width: room / across };
}

// openMoonbell({ sceneryOnly, createCanvas, buildPiece, meshesAt, allowSoftware }) -> the look. All options but the first are
// for tests (reef.js, fish.js).
export function openMoonbell(options) {
  const reef = openReef(options);
  const fish = openFish(options);
  const guard = createGuard();
  const settled = () => reef.settled() && fish.settled();

  // The time the last frame took. When frames stay late the fish lose detail first, and after that the look gives up.
  function watch({ passed, due }) {
    if (!settled()) guard.rest();
    else if (guard.isSlow(passed, due) && !fish.coarser()) throw Object.assign(new Error('The frames stay late'), { slow: true });
  }

  return {
    name: 'moonbell',
    message: MESSAGE,
    messageOn,
    step(view) {
      watch(view);
      reef.step(view);
      if (reef.ready()) fish.step(view); // the fish come after the reef
    },
    ready: () => reef.ready() && fish.ready(),
    settled,
    backdrop(ctx, view) {
      reef.drawBackdrop(ctx, view);
      if (!view.sceneryOnly) reef.drawJellies(ctx, view);
      drawLight(ctx, view);
      reef.asBuilt(ctx, view, (built) => drawOrnamentLight(ctx, built));
      reef.drawOrnaments(ctx, view);
    },
    fish: fish.draw,
    poses: fish.poses,
    close() {
      try {
        fish.close();
      } finally {
        reef.close();
      }
    },
  };
}
