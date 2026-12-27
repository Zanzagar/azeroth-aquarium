// How fish swim in a tank across several displays (panes.js). The simulation (../sim.js) knows nothing of it: its tank runs from
// 0 to 1, and a fish crosses a share of that in a second. Stretched over the wider tank, every fish would swim as many times
// faster; with its time slowed down instead, it would also climb, turn and rest more slowly.
//
// So the simulation runs as it does for one display, and each of its fish has a stretch of the wide tank, one display wide, for
// its 0 to 1. It swims there at its own pace, over any line between two displays that lies in it. Where the simulation turns a
// fish, which it does nearly at rest, the fish may swim on instead: then the same moves count in the other direction, from the
// place where it was before it turned, and that is another stretch. By that it gets everywhere.

// TUNABLE: how often it takes the one of its two stretches that is farther from the middle of the tank. With both as likely, the
// fish gather in the middle, on the line between two displays; always outwards, they keep to the two ends. By trial, this spreads
// them best over two and over three displays.
const OUTWARDS = 0.75;
const ROUNDING = 1e-9;

// createRoam({ spread, random }) -> { start, follow }. spread is the tank's width, counted in displays (panes.js); random()
// gives a number from 0 to 1.
//   start(positions) for new fish, and follow(positions) after each step, take the simulation's places, x, y, z and facing for
//   each fish, and return them for the wide tank, x from 0 to 1 over all of it, in a list that the next call overwrites.
export function createRoam({ spread, random }) {
  let fish = []; // { from, way, x, facing }: it is at from + way * x, counted in displays, x and facing being the simulation's
  let places = new Float64Array(0);

  const fits = ({ from, way }) => Math.min(from, from + way) >= -ROUNDING && Math.max(from, from + way) <= spread + ROUNDING;
  const outwards = ({ from, way }) => Math.abs(from + way / 2 - spread / 2);

  // The stretch it goes on with, now that the simulation has turned it.
  function stretchAfter(one) {
    const on = { from: one.from + 2 * one.way * one.x, way: -one.way };
    if (!fits(on)) return one;
    const [outer, inner] = outwards(on) > outwards(one) ? [on, one] : [one, on];
    return random() < OUTWARDS ? outer : inner;
  }

  function follow(positions) {
    fish = fish.map((one, i) => {
      const [x, y, z, facing] = positions.subarray(4 * i, 4 * i + 4);
      const now = { ...(facing === one.facing ? one : stretchAfter(one)), x, facing };
      places.set([(now.from + now.way * x) / spread, y, z, now.way * facing], 4 * i);
      return now;
    });
    return places;
  }
  function start(positions) {
    places = new Float64Array(positions.length);
    fish = Array.from({ length: positions.length / 4 }, (_, i) => ({ from: random() * (spread - 1), way: 1, facing: positions[4 * i + 3] }));
    return follow(positions);
  }
  return { start, follow };
}
