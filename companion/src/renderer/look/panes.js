// One tank across several displays, as if they were panes of the same glass, side by side (docs/design/owner-forks.md, "One tank
// across both monitors, as an option"). Each display has a page of its own. It shows the whole height of the water, and of the
// width its own part, from where the display to its left ends.
//
// So a length in the tank is measured by its height: a page with twice the pixels draws all of it twice as large. Whatever has to
// come out the same on every page, such as on which display an ornament stands, is worked out in that measure, from the same
// shapes in the same order, and only then in the page's own pixels.

// partFrom(flags) -> which part of the tank a page shows, from its address (src/main/screensaver.js): panes, the displays'
// shapes from left to right, such as 2560x1440,1920x1080, and pane, the place of its own among them. null: all of a tank.
export function partFrom(flags) {
  const panes = flags.get('panes');
  if (panes === null) return null;
  const shapes = panes.split(',').map((shape) => shape.split('x').map(Number)).map(([width, height]) => width / height);
  return { shapes, own: Number(flags.get('pane')) };
}

// spanOf(part, { width, height }) -> where a page of that size is in the tank. In heights of the tank, and so the same on all pages:
//   edges     where each display begins, from left to right, and last where the tank ends;
//   whole     that end: how wide the tank is;
//   spread    how many tanks of an ordinary width that is. Such a one is as wide as the widest display, or as it is high where
//             they are all higher than wide, since there the fish are sized by the width (moonbell/fish-swim.js).
// And in the page's pixels:
//   width     the whole tank's;
//   left      how much of it is to the left of the page;
//   across    how much of it the page shows, its own width;
//   wide      one height of the tank, sideways. A page is a whole number of pixels wide, which its shape need not be. So this is
//             the height but for a pixel or two, and the page shows just its part.
// own is the page's place among the displays.
export function spanOf({ shapes, own }, { width: across }) {
  const edges = shapes.reduce((all, shape) => [...all, all.at(-1) + shape], [0]);
  const whole = edges.at(-1);
  const wide = across / shapes[own];
  return { own, edges, whole, spread: whole / Math.min(whole, Math.max(1, ...shapes)), width: whole * wide, left: edges[own] * wide, across, wide };
}

// paneOf(view) -> where the page of a view or a scene is: its span, or for a page that shows a whole tank the same of that.
const OF_ONE = { left: 0, spread: 1 };
export const paneOf = ({ width, span }) => span ?? { ...OF_ONE, width, across: width };

// endOf(span) -> how wide the narrower of the two displays at the ends of the tank is, in the page's pixels.
export const endOf = ({ edges, whole, wide }) => Math.min(edges[1], whole - edges.at(-2)) * wide;

// touches(view, from, to) -> whether any of that stretch of the tank, in the page's pixels, is on the page.
export function touches(view, from, to) {
  const { left, across } = paneOf(view);
  return !view.span || (to >= left && from <= left + across);
}

// isHere(view, pane) -> whether the page shows that display's part. By its middle, where no last digit counts.
export function isHere({ span }, pane) {
  if (!span) return true;
  const middle = (span.edges[pane] + span.edges[pane + 1]) / 2 * span.wide;
  return middle > span.left && middle < span.left + span.across;
}

// keepWhole(span, x, reach) -> { x, pane, size }: for a thing at x that reaches that far to both sides, on which display it is, the
// place nearest to x where it is whole there, and size, 1. All in heights of the tank. At the two ends of the tank it stays where
// it is, for there it is as near to the end as in any other tank. On a display that has no room for it, it stays near its place in
// the inner part, and size is the share of its own size that it may have there. So nothing leaves its display, no two gather on
// another one, and none hides behind another.
// TUNABLE: how much of such a display is left free at each side. More, and two of them stand closer; less, and they get smaller.
const ASIDE = 0.3;
export function keepWhole({ edges }, x, reach) {
  const last = edges.length - 2;
  const pane = Math.min(last, edges.findLastIndex((edge) => edge <= x));
  const [from, to] = [edges[pane], edges[pane + 1]];
  if (to - from < 2 * reach) {
    const aside = ASIDE * (to - from);
    const stands = Math.min(to - aside, Math.max(from + aside, x));
    return { x: stands, pane, size: Math.min(stands - from, to - stands) / reach };
  }
  const [low, high] = [pane === 0 ? -Infinity : from + reach, pane === last ? Infinity : to - reach];
  return { x: Math.min(high, Math.max(low, x)), pane, size: 1 };
}
