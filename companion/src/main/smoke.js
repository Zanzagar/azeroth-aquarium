'use strict';
// The app's own part in the headless smoke (scripts/smoke.mjs; asap-plan.md section 3.8). Started unpackaged with
// --smoke=<save file>, the app watches that save with its real poller, window, panel and bridge, and this module looks at
// the two pages until they show it. Then it turns Borderless on from the panel, which makes the tank's window again, and
// looks until the new one shows the save too. It prints what it saw, the last line as JSON, and quits. Each number comes
// from a page, not from main's own memory, so it has been through the preload, the sandbox, the Lua and the canvas. The
// shipped .exe ignores the flag (launch.js).
const FLAG = '--smoke=';
const LOOK_MS = 250;
const LONGEST_MS = 25000; // for both looks: it must end within 30 s of its start
const ENOUGH = 20; // pixels of a fish's body colour that show it was drawn
const WINDOW = { x: 0, y: 0, width: 900, height: 600 }; // the headless display is 1 x 1

// smokeFile(argv) -> the save file to smoke, or null.
function smokeFile(argv) {
  const flag = argv.find((a) => a.startsWith(FLAG));
  return flag ? flag.slice(FLAG.length) || null : null;
}

// Asked of the tank page: how many fish its sim holds, how many pixels of each of these colours are on its canvas, and
// whether the canvas drags the window (drag or none).
const tankQuestion = (colours) => `(() => {
  const canvas = document.getElementById('tank');
  const { data } = canvas.getContext('2d').getImageData(0, 0, canvas.width, canvas.height);
  const pixels = ${JSON.stringify(Object.fromEntries(colours.map((hex) => [parseInt(hex.slice(1), 16), 0])))};
  for (let i = 0; i < data.length; i += 4) {
    const colour = (data[i] << 16) | (data[i + 1] << 8) | data[i + 2];
    if (colour in pixels) pixels[colour] += 1;
  }
  return { residents: Number(canvas.dataset.residents ?? 0), pixels, water: getComputedStyle(canvas).getPropertyValue('-webkit-app-region') };
})()`;

// Asked of the status panel: the state it shows, and its words.
const PANEL_QUESTION = `({ state: document.getElementById('export').dataset.state ?? null, words: document.body.innerText })`;

// Also asked there: which calls the page has, and what main answers to a change it allows and to two it must refuse.
const BRIDGE_QUESTION = `(async () => ({ calls: Object.keys(window.aaq), answers: [await window.aaq.setOption('borderless', true),
  await window.aaq.setOption('frame', true), await window.aaq.chooseSave('/etc/passwd')] }))()`;

// runSmoke({ app, shell, requests, clock, timers, out }): shell is what startShell returns; requests is the list of every
// address a page has asked for.
async function runSmoke({ app, shell, requests, clock, timers, out }) {
  const { fishColors } = await import('../renderer/palette.js');
  const until = clock() + LONGEST_MS;
  const say = (line) => new Promise((resolve) => { out.write(`${line}\n`, resolve); });
  const wait = (ms) => new Promise((resolve) => { timers.setTimeout(resolve, ms); });
  const ask = (win, question) => win.webContents.executeJavaScript(question);

  // Looks at both pages until they show the whole save, or the time is up. Returns what they showed last.
  async function look() {
    for (;;) {
      await wait(LOOK_MS);
      const copy = shell.copy();
      const bodies = copy ? copy.payload.residents.map(({ q }) => fishColors(q, false).body) : [];
      const { residents, pixels, water } = await ask(shell.tank(), tankQuestion(bodies));
      const { state, words } = await ask(shell.panel(), PANEL_QUESTION);
      const drawn = bodies.filter((hex) => pixels[parseInt(hex.slice(1), 16)] >= ENOUGH).length;
      const whole = state === 'ok' && residents === bodies.length && drawn === bodies.length;
      if (whole || clock() >= until) return { status: state, residents, drawn, words, water, whole };
    }
  }

  shell.tank().setBounds(WINDOW);
  let seen = await look();
  const framed = seen.water;
  const { calls, answers } = await ask(shell.panel(), BRIDGE_QUESTION);
  if (seen.whole) seen = await look();
  await say(`calls: ${calls.join(' ')}`);
  await say(`answers: ${answers.join(' ')}`);
  await say(`panel: ${seen.words.split(/\s*\n\s*/).filter(Boolean).join(' | ')}`);
  await say(`water: ${framed}, then ${seen.water}`);
  await say(JSON.stringify({ status: seen.status, residents: seen.residents, drawn: seen.drawn, requests: [...new Set(requests)] }));
  app.exit(seen.whole ? 0 : 1);
}

module.exports = { smokeFile, runSmoke };
