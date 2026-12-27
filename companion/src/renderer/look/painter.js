// Draws the tank with one look, or in 2D whenever that look cannot: while it is still loading, when it fails, where it is not
// supported, and where it is too slow. The 2D tank always works, so a frame is never missing. look/moonbell/index.js holds a
// look's contract.
//
// 'Still loading' is not 'failed': a look may take many frames to get ready. After a failure the painter stays in 2D until
// the look is turned off and on again, or chosen again (retry).

// createPainter({ openLook, drawFrame }) -> { paint, isReady, poses, fallback, retry, close }
//   openLook() -> a look, opened when it is first wanted. It may throw.
//   drawFrame(ctx, frame, layers) draws a whole frame, as draw.js's drawTank does. layers.backdrop() and layers.fish(), where
//     they are given, draw the look's part in place of the 2D water and the 2D fish; the banner and the empty tank's text
//     stay drawFrame's own, and layers.message says where the look has room for that text. Without layers it draws the 2D
//     tank.
export function createPainter({ openLook, drawFrame }) {
  let look = null;
  let reason = null;
  let ready = false; // whether the look could draw the last frame
  const gaveUp = () => reason !== null && reason !== 'loading';

  // Closes the look, with everything it holds.
  function release() {
    const old = look;
    look = null;
    try {
      old?.close();
    } catch {
      // Its graphics card may already be gone.
    }
  }

  // True when the look has drawn the frame. Throws when it cannot go on.
  function drawWithLook(ctx, frame, isHeld) {
    look ??= openLook();
    look.step(frame);
    ready = look.ready();
    if (!ready || isHeld) return false;
    const layers = { backdrop: () => look.backdrop(ctx, frame), message: look.messageOn?.(frame) ?? look.message };
    if (look.fish) layers.fish = () => look.fish(ctx, frame);
    drawFrame(ctx, frame, layers);
    return true;
  }

  // One frame on ctx, whose transform the page has set. frame is a view as a look takes it, with what drawFrame needs. It is
  // borrowed for this call only. Returns whether the look drew it. isHeld: the look only gets ready, and the frame is in 2D.
  function paint(ctx, frame, on = true, isHeld = false) {
    if (!on) close();
    else if (!gaveUp() && frame.width > 0 && frame.height > 0) { // a minimised window has no size
      const transform = ctx.getTransform();
      try {
        if (drawWithLook(ctx, frame, isHeld)) {
          reason = null;
          return true;
        }
        reason = 'loading';
      } catch (error) {
        release();
        reason = error?.unsupported ? 'unsupported' : error?.slow ? 'slow' : 'failed';
        // The frame may have stopped anywhere: drop what it drew and every setting it left behind.
        ctx.reset();
        ctx.setTransform(transform);
      }
    }
    drawFrame(ctx, frame);
    return false;
  }

  // Turns the look off. The next frame that wants it opens it anew.
  function close() {
    release();
    reason = null;
  }

  // After a failure, tries the look once more with the next frame. Changes nothing for a look that is open.
  function retry() {
    reason = null;
  }

  // isReady() -> whether the look could draw the last frame, with nothing left to come.
  const isReady = () => ready && look !== null && look.settled();

  // poses() -> how the fish in the last frame were posed, for another page (moonbell/index.js); null when no look drew it, or
  // that look says nothing of it.
  const poses = () => (look && reason === null ? look.poses?.() ?? null : null);

  // fallback() -> why the last frame was in 2D although the look is on: 'loading', 'failed', 'unsupported' or 'slow'; else
  // null.
  return { paint, isReady, poses, fallback: () => reason, retry, close };
}
