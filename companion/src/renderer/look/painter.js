// Draws the tank with one look, or in 2D whenever that look cannot: while it is still loading, when it fails, and where it
// is not supported. The 2D tank always works, so a frame is never missing. look/moonbell/index.js holds a look's contract.
//
// 'Still loading' is not 'failed': a look may take many frames to get ready. After a failure the painter stays in 2D until
// the look is turned off and on again.

// createPainter({ openLook, drawFrame }) -> { paint, fallback, close }
//   openLook() -> a look, opened when it is first wanted. It may throw.
//   drawFrame(ctx, frame, layers) draws a whole frame. layers.backdrop() and layers.fish(), where they are given, draw the
//     look's part in place of the 2D water and the 2D fish; the banner and the empty tank's text stay drawFrame's own.
//     Without layers it draws the 2D tank.
export function createPainter({ openLook, drawFrame }) {
  let look = null;
  let reason = null;
  const gaveUp = () => reason === 'failed' || reason === 'unsupported';

  function close() {
    const old = look;
    look = null;
    try {
      old?.close();
    } catch {
      // Its graphics card may already be gone.
    }
  }

  // True when the look has drawn the frame. Throws when it cannot go on.
  function drawWithLook(ctx, frame) {
    look ??= openLook();
    look.step(frame);
    if (!look.ready()) return false;
    const layers = { backdrop: () => look.backdrop(ctx, frame) };
    if (look.fish) layers.fish = () => look.fish(ctx, frame);
    drawFrame(ctx, frame, layers);
    return true;
  }

  // One frame on ctx, whose transform the page has set. frame is a view as a look takes it, with what drawFrame needs. It is
  // borrowed for this call only. Returns whether the look drew it.
  function paint(ctx, frame, on = true) {
    if (!on) {
      close();
      reason = null;
    } else if (!gaveUp() && frame.width > 0 && frame.height > 0) { // a minimised window has no size
      const transform = ctx.getTransform();
      try {
        if (drawWithLook(ctx, frame)) {
          reason = null;
          return true;
        }
        reason = 'loading';
      } catch (error) {
        close();
        reason = error?.unsupported ? 'unsupported' : 'failed';
        // The frame may have stopped anywhere: drop what it drew and every setting it left behind.
        ctx.reset();
        ctx.setTransform(transform);
      }
    }
    drawFrame(ctx, frame);
    return false;
  }

  // fallback() -> why the last frame was in 2D although the look is on: 'loading', 'failed' or 'unsupported'; else null.
  return { paint, fallback: () => reason, close };
}
