'use strict';
// Main's side of the preload's calls (preload.js; asap-plan.md section 3.5). A page can only ask: every call is answered
// for our own pages alone, every argument is checked here, and nothing a page sends is used as a path or a command. A
// chosen save is matched against the saves paths.js finds at that moment, and only its account goes further; null is the
// newest save, with no file to match. A chosen display is matched against Electron's list the same way.
const { ORIGIN } = require('./app-protocol.js');
const { checkOption } = require('./settings.js');

// What the tank page can say it draws (renderer/tank.js): 2D as asked, or the look that was chosen; or, in 2D in its place,
// why: the look is still loading, this computer cannot draw it, it stopped with an error, or this computer is too slow for
// it. hidden: nobody can see it.
const DRAWN = Object.freeze(['2d', 'moonbell', 'loading', 'unsupported', 'failed', 'slow', 'hidden']);

// createCalls(shell) -> the calls, by the names the preload gives them. shell does the work: { showTank, openStatus,
// quit, openSaveFolder, findSaves, checkSave, chooseAccount, findDisplays, setOption, installScreensaver, removeScreensaver,
// sawLook } (shell.js).
function createCalls(shell) {
  let picks = 0;

  function displayId(value) {
    const display = shell.findDisplays().find(({ id }) => id === value || String(id) === value);
    if (!display) throw new TypeError('not one of the displays');
    return String(display.id);
  }

  return {
    showTank: () => shell.showTank(),
    openStatus: () => shell.openStatus(),
    quit: () => shell.quit(),
    async chooseSave(file) {
      picks += 1;
      const pick = picks;
      if (file === null) return shell.chooseAccount(null);
      let save, info;
      try {
        save = (await shell.findSaves()).find((s) => s.file === file);
        if (pick !== picks) return;
        if (!save) throw new TypeError('not one of the saves found');
        // Discovery can stall after it sees the file.
        info = await shell.checkSave(save);
      } catch (error) {
        // Only the current request can make Status revert the picker.
        if (pick !== picks) return;
        throw error;
      }
      if (pick !== picks) return; // A later pick won during the final check.
      if (!info.isFile()) throw new TypeError('no longer a save file');
      shell.chooseAccount(save.account);
    },
    openSaveFolder: () => shell.openSaveFolder(),
    setOption(name, value) {
      const checked = name === 'screensaverDisplay' ? displayId(value) : value;
      checkOption(name, checked);
      return shell.setOption(name, checked);
    },
    installScreensaver: () => shell.installScreensaver(),
    removeScreensaver: () => shell.removeScreensaver(),
    reportLook(word) {
      if (!DRAWN.includes(word)) throw new TypeError('not a word for what the tank draws');
      return shell.sawLook(word);
    },
  };
}

// How the tank is, as one page of a tank across several displays tells the others: numbers alone, in the order of
// renderer/look/scene.js, which main cannot load. Each has a range here.
const within = (least, most) => (value) => value >= least && value <= most;
const whole = (least, most) => (value) => Number.isInteger(value) && value >= least && value <= most;
const isFlag = whole(0, 1);
const isShare = within(0, 1);
const LONGEST_SECONDS = 1e9; // TUNABLE: thirty years, longer than any night. A wave of a much larger clock is no number any more
const MOST_FISH = 256; // renderer/sim.js, MAX_SWIMMERS
const BODIES = 9; // renderer/draw.js, ARCHETYPES
const BEAT_SECONDS = 4 / 3; // renderer/look/moonbell/fish-swim.js
const SCENE_HEAD = [isFlag, isFlag, isFlag, within(0, LONGEST_SECONDS), whole(0, MOST_FISH)]; // waiting, waterOnly, posed, the clock, and how many fish
const SCENE_FISH = [Number.isSafeInteger, whole(0, 5), whole(-1, BODIES - 1), isShare, isShare, isShare, (facing) => Math.abs(facing) === 1, isShare,
  within(0, BEAT_SECONDS)]; // item, quality, body, x, y, z, facing, turned and beat

function isScene(value) {
  if (!(value instanceof Float64Array) || !SCENE_HEAD.every((fits, i) => fits(value[i]))) return false;
  const [, waterOnly, , , count] = value;
  const fish = value.subarray(SCENE_HEAD.length);
  return fish.length === SCENE_FISH.length * count && !(waterOnly && count > 0) && fish.every((number, i) => SCENE_FISH[i % SCENE_FISH.length](number));
}

// createPaneCalls({ sawLook, sawScene, tookScene }) -> the calls that the pages of one tank across several displays have in the
// screensaver (screensaver.js). There it matters which page says it, so its web contents come first: registerBridge's saysWho.
function createPaneCalls({ sawLook, sawScene, tookScene }) {
  return {
    reportLook(sender, word) {
      if (!DRAWN.includes(word)) throw new TypeError('not a word for what the tank draws');
      return sawLook(sender, word);
    },
    reportScene(sender, scene) {
      if (!isScene(scene)) throw new TypeError('not a scene of the tank');
      return sawScene(sender, scene);
    },
    tookScene: (sender) => tookScene(sender),
  };
}

// The top frame of one of our own pages.
function isOurs({ senderFrame, sender }) {
  return Boolean(senderFrame) && senderFrame === sender.mainFrame && senderFrame.url.startsWith(`${ORIGIN}/`);
}

// registerBridge(ipcMain, calls, warn, { saysWho }) answers each call on its channel: true when it was done, false when it
// was refused or failed. Why goes to warn, never to the page. With saysWho each call gets the asking page's web contents first.
function registerBridge(ipcMain, calls, warn, { saysWho = false } = {}) {
  for (const [name, call] of Object.entries(calls)) {
    ipcMain.handle(`aaq:${name}`, async (event, ...args) => {
      try {
        if (!isOurs(event)) throw new Error('asked by a page that is not ours');
        await (saysWho ? call(event.sender, ...args) : call(...args));
        return true;
      } catch (err) {
        warn(`${name} refused: ${err.message}`);
        return false;
      }
    });
  }
}

module.exports = { createCalls, createPaneCalls, registerBridge };
