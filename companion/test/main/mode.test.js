'use strict';
// The launch mode (src/main/mode.js) against screensaver-tech.md section 2.1 and asap-plan.md sections 3.1 and 3.5.
// Evidence: WSL-verified (pure parsing); how Windows actually launches the .scr is desktop-verified only by the owner.
const test = require('node:test');
const assert = require('node:assert/strict');
const { modeOf } = require('../../src/main/mode.js');

const EXE = 'C:\\Users\\Keeper\\AppData\\Local\\Programs\\AzerothAquarium\\AzerothAquarium.exe';
const SCR = 'C:\\Users\\Keeper\\AppData\\Local\\Programs\\AzerothAquarium\\AzerothAquarium.scr';

const viewer = (showStatus) => ({ mode: 'viewer', hwnd: null, showStatus });
const screensaver = { mode: 'screensaver', hwnd: null, showStatus: false };
const preview = (hwnd) => ({ mode: 'preview', hwnd, showStatus: false });
const settings = (hwnd) => ({ mode: 'settings', hwnd, showStatus: true });

test('the .exe is the viewer', () => {
  assert.deepEqual(modeOf(EXE, []), viewer(false));
});

test('the .exe with --status opens the status panel too', () => {
  assert.deepEqual(modeOf(EXE, ['--status']), viewer(true));
});

test('the .exe ignores screensaver arguments: it is always the viewer', () => {
  assert.deepEqual(modeOf(EXE, ['/s']), viewer(false));
  assert.deepEqual(modeOf(EXE, ['/c']), viewer(false));
});

test('a bare .scr launch opens settings (Windows\' Configure verb passes no argument)', () => {
  assert.deepEqual(modeOf(SCR, []), settings(null));
});

test('/s and -s run the screensaver, in any case (Windows\' Test verb sends /S)', () => {
  for (const arg of ['/s', '/S', '-s', '-S']) assert.deepEqual(modeOf(SCR, [arg]), screensaver, arg);
});

test('/p N and /p:N are the preview, keeping the decimal HWND as written', () => {
  assert.deepEqual(modeOf(SCR, ['/p', '1234']), preview('1234'));
  assert.deepEqual(modeOf(SCR, ['/P:5678']), preview('5678'));
  assert.deepEqual(modeOf(SCR, ['/p', '4294967295']), preview('4294967295'));
});

test('a /p with no decimal HWND is not a preview: settings', () => {
  assert.deepEqual(modeOf(SCR, ['/p']), settings(null));
  assert.deepEqual(modeOf(SCR, ['/p', 'abc']), settings(null));
  assert.deepEqual(modeOf(SCR, ['/p', '12ab']), settings(null));
  assert.deepEqual(modeOf(SCR, ['/p', '-5']), settings(null));
  assert.deepEqual(modeOf(SCR, ['/p:']), settings(null));
  assert.deepEqual(modeOf(SCR, ['/p:-5']), settings(null));
});

test('a hyphen does for the slash in every argument, as older Windows NT passed them', () => {
  assert.deepEqual(modeOf(SCR, ['-p', '1234']), preview('1234'));
  assert.deepEqual(modeOf(SCR, ['-P:5678']), preview('5678'));
  assert.deepEqual(modeOf(SCR, ['-c:99']), settings('99'));
});

test('/c and /c:N open settings, keeping the parent HWND of /c:N', () => {
  assert.deepEqual(modeOf(SCR, ['/c']), settings(null));
  assert.deepEqual(modeOf(SCR, ['/c:1234']), settings('1234'));
  assert.deepEqual(modeOf(SCR, ['/C:99']), settings('99'));
});

test('anything unknown opens settings, Windows 95\'s /a included', () => {
  assert.deepEqual(modeOf(SCR, ['/a', '1234']), settings(null));
  assert.deepEqual(modeOf(SCR, ['/x']), settings(null));
  assert.deepEqual(modeOf(SCR, ['s']), settings(null));
  assert.deepEqual(modeOf(SCR, ['/ss']), settings(null));
});

test('the extension is read case-insensitively, also from an 8.3 short path', () => {
  assert.deepEqual(modeOf('C:\\Apps\\AzerothAquarium.SCR', ['/s']), screensaver);
  assert.deepEqual(modeOf('C:\\Users\\Keeper\\APPDAT~1\\Local\\Programs\\AZEROT~1\\AZEROT~1.SCR', ['/s']), screensaver);
});

test('a folder name with a dot does not make an extension', () => {
  assert.deepEqual(modeOf('C:\\Programs\\Aquarium.scr\\AzerothAquarium', ['/s']), viewer(false));
});

test('a binary with no extension (a Linux build) is the viewer', () => {
  assert.deepEqual(modeOf('/opt/azeroth-aquarium/azeroth-aquarium', ['/s']), viewer(false));
});

test('started without quotes around a path with spaces, it skips the pieces that then stand before the argument', () => {
  // C:\Users\John Smith\...\AzerothAquarium.scr /s  as Windows splits it, the first piece being the program's name.
  const piece = 'Smith\\AppData\\Local\\Programs\\AzerothAquarium\\AzerothAquarium.scr';
  for (const rest of [[piece], ['Q.', piece]]) { // and for John Q. Smith
    assert.deepEqual(modeOf(SCR, [...rest, '/s']), screensaver);
    assert.deepEqual(modeOf(SCR, [...rest, '/S']), screensaver);
    assert.deepEqual(modeOf(SCR, [...rest, '/p', '1234']), preview('1234'));
    assert.deepEqual(modeOf(SCR, [...rest, '/p:1234']), preview('1234'));
    assert.deepEqual(modeOf(SCR, [...rest, '/c:99']), settings('99'));
    assert.deepEqual(modeOf(SCR, rest), settings(null));
  }
});

test('a Chromium-style --switch before the screensaver argument is skipped', () => {
  assert.deepEqual(modeOf(SCR, ['--some-chromium-switch', '/s']), screensaver);
  assert.deepEqual(modeOf(SCR, ['--some-chromium-switch']), settings(null));
});
