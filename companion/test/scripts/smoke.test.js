'use strict';
// The headless smoke's judge (scripts/smoke.mjs; asap-plan.md section 3.8): what a run must show, and that each thing that
// could be wrong fails it. Evidence: WSL-verified judging of planted runs; make companion-smoke judges a real one.
const test = require('node:test');
const assert = require('node:assert/strict');
const fs = require('node:fs');
const os = require('node:os');
const path = require('node:path');

const { formatCopy } = require('../../src/main/last-good.js');
const { parseSettings, formatSettings, withOption } = require('../../src/main/settings.js');
const { G2 } = require('../helpers/golden.js');

const load = () => import(path.resolve(__dirname, '..', '..', 'scripts', 'smoke.mjs'));

const ASAR = '/repo/companion/out/smoke/app.asar';
const REPORT = { status: 'ok', residents: 2, drawn: 2, requests: ['app://aquarium/index.html', 'app://aquarium/tank.js', `file://${ASAR}/page/tank.js`,
  'app://aquarium/index.html?drag=1'] };
const CALLS = 'onSnapshot onStatus onScene showTank openStatus quit chooseSave openSaveFolder setOption installScreensaver removeScreensaver reportLook reportScene';
const KEPT = { names: ['last-good.json', 'settings.json', 'settings.lock', 'viewer'], settings: formatSettings(withOption(parseSettings(null), 'borderless', true)), lastGood: formatCopy({ account: 'smoke', payload: G2.payload }) };
const PANEL = 'Azeroth Aquarium | On show | As of 09:08 (save 7) | Not affiliated with or endorsed by Blizzard Entertainment.';

function run({ report = REPORT, calls = CALLS, answers = 'true false false', panel = PANEL, water = 'none, then drag', ...rest } = {}) {
  const json = typeof report === 'string' ? report : JSON.stringify(report);
  return { code: 0, stdout: `[1:2] some Chromium chatter\ncalls: ${calls}\nanswers: ${answers}\npanel: ${panel}\nwater: ${water}\n${json}\n`, network: [], strays: [],
    asar: ASAR, kept: KEPT, saved: G2.payload, ...rest };
}

test('a good run has no problems', async () => {
  const { judge } = await load();
  assert.deepEqual(judge(run()), []);
});

test('each thing a run must show fails it when it is wrong', async () => {
  const { judge } = await load();
  const planted = [
    [/ended with code 1/, { code: 1 }],
    [/ended with code null/, { code: null }],
    [/one line of JSON/, { report: '' }],
    [/one line of JSON/, { report: `${JSON.stringify(REPORT)}\n${JSON.stringify(REPORT)}` }],
    [/exactly status, residents, drawn and requests/, { report: { ...REPORT, extra: 1 } }],
    [/status is "torn"/, { report: { ...REPORT, status: 'torn' } }],
    [/status is null/, { report: { ...REPORT, status: null } }],
    [/1 residents/, { report: { ...REPORT, residents: 1 } }],
    [/residents/, { report: { ...REPORT, residents: '2' } }],
    [/1 of the fish/, { report: { ...REPORT, drawn: 1 } }],
    [/no request/, { report: { ...REPORT, requests: [] } }],
    [/https:\/\/unpkg\.com/, { report: { ...REPORT, requests: [...REPORT.requests, 'https://unpkg.com/x.wasm'] } }],
    [/file:\/\/\/etc\/passwd/, { report: { ...REPORT, requests: [...REPORT.requests, 'file:///etc/passwd'] } }],
    [/app\.asar\.old/, { report: { ...REPORT, requests: [...REPORT.requests, `file://${ASAR}.old/x`] } }],
    [/app:\/\/elsewhere/, { report: { ...REPORT, requests: [...REPORT.requests, 'app://elsewhere/index.html'] } }],
    [/window was not made again/, { report: { ...REPORT, requests: REPORT.requests.slice(0, -1) } }],
    [/the page has the calls/, { calls: `${CALLS} runProgram` }],
    [/the page has the calls/, { calls: 'onSnapshot' }],
    [/answered true true false/, { answers: 'true true false' }],
    [/answered false false false/, { answers: 'false false false' }],
    [/the panel does not say "As of/, { panel: PANEL.replace('As of 09:08 (save 7)', 'No save read yet') }],
    [/Not affiliated/, { panel: 'As of 09:08 (save 7)' }],
    [/dragged by its water.*"none, then none"/, { water: 'none, then none' }],
    [/dragged by its water.*"drag, then drag"/, { water: 'drag, then drag' }],
    [/redirector\.gvt1\.com/, { network: ['https://redirector.gvt1.com/x.bdic'] }],
    [/settings\.json/, { strays: ['/home/keeper/.config/AzerothAquarium/settings.json'] }],
    [/left .*settings\.json\.lock in data/, { kept: { ...KEPT, names: [...KEPT.names, 'settings.json.lock'] } }],
    [/left last-good\.json, settings\.json, viewer in data/, { kept: { ...KEPT, names: KEPT.names.filter((name) => name !== 'settings.lock') } }],
    [/left last-good\.json, settings\.json, settings\.lock in data/, { kept: { ...KEPT, names: KEPT.names.filter((name) => name !== 'viewer') } }],
    [/settings\.json does not hold the change/, { kept: { ...KEPT, settings: null } }],
    [/settings\.json does not hold the change/, { kept: { ...KEPT, settings: KEPT.settings.slice(0, -20) } }],
    [/settings\.json does not hold the change/, { kept: { ...KEPT, settings: formatSettings(parseSettings(null)) } }],
    ...[null, KEPT.lastGood.slice(0, -20), formatCopy({ account: 'smoke', payload: { seq: 7, residents: [{}, {}] } }), formatCopy({ account: 'KEEPER', payload: G2.payload }),
      formatCopy({ account: 'smoke', payload: { ...G2.payload, seq: 6 } }), formatCopy({ account: 'smoke', payload: { ...G2.payload, residents: G2.payload.residents.toReversed() } })]
      .map((lastGood) => [/last-good\.json does not hold the save/, { kept: { ...KEPT, lastGood } }]),
  ];
  for (const [expected, change] of planted) {
    const problems = judge(run(change));
    assert.equal(problems.length, 1, `${JSON.stringify(change)} gave ${JSON.stringify(problems)}`);
    assert.match(problems[0], expected);
  }
});

// A network log as Chromium writes it: the names of its event types, then the events.
const netlog = (events) => JSON.stringify({ constants: { logEventTypes: { REQUEST_ALIVE: 1, URL_REQUEST_START_JOB: 2, HOST_RESOLVER_MANAGER_REQUEST: 3, TCP_CONNECT_ATTEMPT: 4 } }, events });

test('the network log gives every address, name and connection Chromium itself tried', async () => {
  const { networkUse } = await load();
  assert.deepEqual(networkUse(netlog([{ type: 1, params: { priority: 'LOWEST' } }, { type: 1 }])), []);
  assert.deepEqual(networkUse(netlog([
    { type: 2, params: { url: 'https://redirector.gvt1.com/edgedl/chrome/dict/en-us-10-2.bdic', method: 'GET' } },
    { type: 2, params: { url: 'https://redirector.gvt1.com/edgedl/chrome/dict/en-us-10-2.bdic', method: 'GET' } },
    { type: 3, params: { host: 'https://redirector.gvt1.com' } },
    { type: 4, params: { address: '173.194.45.139:443' } },
    { type: 4, params: { address_list: ['209.85.164.106:443'] } },
  ])), ['URL_REQUEST_START_JOB https://redirector.gvt1.com/edgedl/chrome/dict/en-us-10-2.bdic', 'HOST_RESOLVER_MANAGER_REQUEST https://redirector.gvt1.com',
    'TCP_CONNECT_ATTEMPT 173.194.45.139:443', 'TCP_CONNECT_ATTEMPT ["209.85.164.106:443"]']);
});

test('a log Chromium did not get to finish still reads, and one that is no log at all fails', async () => {
  const { networkUse } = await load();
  const whole = netlog([{ type: 2, params: { url: 'https://example.com/' } }]);
  assert.deepEqual(networkUse(`${whole.slice(0, -2)},\n`), ['URL_REQUEST_START_JOB https://example.com/']);
  for (const bad of ['', 'nothing', '{}']) assert.throws(() => networkUse(bad), /network log/, bad);
});

test('the app\'s own files are found by name wherever they were left, and only what a run added counts', async (t) => {
  const { ownFiles, added } = await load();
  const root = fs.mkdtempSync(path.join(os.tmpdir(), 'aaq-strays-'));
  t.after(() => fs.rmSync(root, { recursive: true, force: true }));
  const put = (name, text = '') => { fs.mkdirSync(path.dirname(path.join(root, name)), { recursive: true }); fs.writeFileSync(path.join(root, name), text); };
  put('.config/other-app/Preferences');
  put('.config/AzerothAquarium/viewer/Preferences');
  fs.symlinkSync('a-host-that-is-gone-4242', path.join(root, '.config', 'AzerothAquarium', 'viewer', 'SingletonLock')); // as Chromium leaves it on Linux
  const before = ownFiles([root]);
  assert.deepEqual([...before.keys()], ['.config/AzerothAquarium', '.config/AzerothAquarium/viewer/Preferences', '.config/AzerothAquarium/viewer/SingletonLock']
    .map((name) => path.join(root, name)));
  put('fontconfig/CACHEDIR.TAG');
  put('last-good.json.4242.0.tmp');
  put('last-good.json.4242.tmp'); // as an older version named it
  put('last-good.json.4242.0.1.tmp');
  put('deep/settings.lock');
  put('.config/azeroth-aquarium-companion/Cookies');
  put('deep/settings.json', '{"noFocus":false}');
  put('editor/settings.json', '{"editor.fontSize":12}');
  const after = ownFiles([root]);
  assert.deepEqual(added(before, after).sort(), ['.config/azeroth-aquarium-companion', '.config/azeroth-aquarium-companion/Cookies', 'deep/settings.json',
    'deep/settings.lock', 'last-good.json.4242.0.tmp', 'last-good.json.4242.tmp'].map((name) => path.join(root, name)).sort());
  assert.deepEqual(added(after, ownFiles([root])), []);
  fs.writeFileSync(path.join(root, 'deep', 'settings.json'), '{"noFocus":true,"more":1}');
  assert.deepEqual(added(after, ownFiles([root])), [path.join(root, 'deep', 'settings.json')], 'a file written over counts too');
  fs.writeFileSync(path.join(root, 'deep', 'settings.json'), '{"noFocus":false}');
  const again = ownFiles([root]);
  fs.writeFileSync(path.join(root, '.config', 'AzerothAquarium', 'viewer', 'Preferences'), 'changed');
  assert.deepEqual(added(again, ownFiles([root])), [path.join(root, '.config', 'AzerothAquarium', 'viewer', 'Preferences')], 'deep in a data folder that was there before, too');
  assert.deepEqual([...ownFiles([path.join(root, 'nowhere')]).keys()], []);
});

test('the run\'s own folder is no stray where the checkout lies in a folder that is searched, but its empty home and all around it still count', async (t) => {
  const { ownFiles, added } = await load();
  const root = fs.mkdtempSync(path.join(os.tmpdir(), 'aaq-strays-'));
  t.after(() => fs.rmSync(root, { recursive: true, force: true }));
  const link = `${root}-link`; // as a ~/.cache that is on another disk
  fs.symlinkSync(root, link);
  t.after(() => fs.unlinkSync(link));
  for (const checkout of ['azeroth-aquarium/companion', 'companion', 'work/companion']) { // the first is taken for a data folder of the app's by its name
    const at = (name) => path.join(root, checkout, name);
    const put = (name) => { fs.mkdirSync(path.dirname(at(name)), { recursive: true }); fs.writeFileSync(at(name), '{"noFocus":false}'); };
    const run = at('out/smoke');
    const look = () => ownFiles([link, at(''), at('out/smoke/home')], run);
    put('out/smoke/home/fontconfig/CACHEDIR.TAG');
    put('package.json');
    const before = look();
    for (const name of ['app.asar', 'netlog.json', 'data/settings.json', 'data/last-good.json', 'data/viewer/Preferences']) put(`out/smoke/${name}`);
    assert.deepEqual(added(before, look()), [], checkout);
    put('last-good.json');
    put('out/smoke/home/.config/AzerothAquarium/Cookies');
    assert.deepEqual(added(before, look()).sort(), ['last-good.json', 'out/smoke/home/.config/AzerothAquarium', 'out/smoke/home/.config/AzerothAquarium/Cookies'].map(at), checkout);
  }
});

test('what other programs left in those folders cannot end the search: a link that leads nowhere, or a file or folder that nobody may read', async (t) => {
  const { ownFiles } = await load();
  const root = fs.mkdtempSync(path.join(os.tmpdir(), 'aaq-strays-'));
  const at = (...names) => path.join(root, ...names);
  t.after(() => fs.rmSync(root, { recursive: true, force: true }));
  for (const dir of ['dangling', 'linked', 'closed', 'folder/settings.json', 'AzerothAquarium/private', 'AzerothAquarium/viewer']) fs.mkdirSync(at(dir), { recursive: true });
  fs.symlinkSync('nowhere', at('dangling', 'settings.json'));
  fs.symlinkSync('nowhere', at('dangling', 'last-good.json'));
  fs.symlinkSync(at('settings.json'), at('linked', 'settings.json')); // the app makes no links
  fs.writeFileSync(at('closed', 'settings.json'), '{"noFocus":false}');
  fs.writeFileSync(at('AzerothAquarium', 'viewer', 'Preferences'), '');
  fs.writeFileSync(at('settings.json'), '{"noFocus":false}');
  for (const [call, closed] of [['readFileSync', at('closed', 'settings.json')], ['readdirSync', at('AzerothAquarium', 'private')]]) {
    const real = fs[call];
    t.mock.method(fs, call, (name, ...rest) => { if (name === closed) throw Object.assign(new Error('EACCES'), { code: 'EACCES' }); return real(name, ...rest); });
  }
  // What the app itself left there is still found, beside them.
  assert.deepEqual([...ownFiles([root]).keys()].sort(), [at('AzerothAquarium'), at('AzerothAquarium', 'viewer', 'Preferences'), at('dangling', 'last-good.json'), at('settings.json')]);
});

test('a file that goes while the search looks at it does not end it', async (t) => {
  const { ownFiles } = await load();
  const root = fs.mkdtempSync(path.join(os.tmpdir(), 'aaq-strays-'));
  t.after(() => fs.rmSync(root, { recursive: true, force: true }));
  for (const name of ['last-good.json', 'settings.json', 'settings.lock']) fs.writeFileSync(path.join(root, name), '{"noFocus":false}');
  const { lstatSync, readFileSync } = fs;
  const gone = (real, name) => (file, ...rest) => { if (file === path.join(root, name)) fs.unlinkSync(file); return real(file, ...rest); };
  t.mock.method(fs, 'lstatSync', gone(lstatSync, 'last-good.json'));
  t.mock.method(fs, 'readFileSync', gone(readFileSync, 'settings.json'));
  assert.deepEqual([...ownFiles([root]).keys()], [path.join(root, 'settings.lock')]);
});

test('the command is the one this box allows: no display to reach, headless, the app from its asar, the save by its full path', async () => {
  const { commandLine } = await load();
  assert.deepEqual(commandLine({ electron: '/e/electron', asar: ASAR, save: '/repo/companion/test/fixtures/sv-g2.lua', netlog: '/repo/companion/out/smoke/netlog.json' }), ['env',
    '-u', 'DISPLAY', '-u', 'WAYLAND_DISPLAY', '-u', 'XDG_SESSION_TYPE', '/e/electron', '--ozone-platform=headless', '--no-sandbox', '--disable-gpu',
    '--log-net-log=/repo/companion/out/smoke/netlog.json', ASAR, '--smoke=/repo/companion/test/fixtures/sv-g2.lua']);
});
