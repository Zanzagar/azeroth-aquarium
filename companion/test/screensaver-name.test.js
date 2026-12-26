'use strict';
// The screensaver's file name has no space (src/main/install.js says why). The installer, the Windows helper, the words in
// Status, both guides and the plan each spell it out, so this reads them all. Evidence: WSL-verified.
const test = require('node:test');
const assert = require('node:assert/strict');
const fs = require('node:fs');
const path = require('node:path');

const COMPANION = path.resolve(__dirname, '..');
const PLAN = '../docs/design/asap-plan.md'; // its checklist tells the owner which file to delete
// Any spelling of our name before .scr, also across a line's end.
const NAMES = /Azeroth[\s"'`+/*_-]*Aquarium\.scr/gi;

test('everything that ships, builds or explains the screensaver gives its file one and the same name, without a space', () => {
  const folders = ['src', 'native', 'scripts'].flatMap((folder) => fs.readdirSync(path.join(COMPANION, folder), { recursive: true, withFileTypes: true })
    .filter((entry) => entry.isFile()).map((entry) => path.relative(COMPANION, path.join(entry.parentPath, entry.name))));
  const naming = [];
  for (const file of [...folders, 'README.md', 'README-FIRST.txt', PLAN]) {
    // The plan's Appendix A records what the first trial made, by the name it had then.
    const names = fs.readFileSync(path.join(COMPANION, file), 'utf8').split(/^## Appendix A\b/m)[0].match(NAMES) ?? [];
    if (names.length > 0) naming.push(file);
    assert.deepEqual(names.filter((name) => name !== 'AzerothAquarium.scr'), [], file);
  }
  assert.deepEqual(naming.toSorted(), [PLAN, 'README-FIRST.txt', 'README.md', 'native/placement.h', 'src/main/install.js', 'src/renderer/status-text.js']);
});

// Windows hides the extensions it knows unless told otherwise. Then the app and the screensaver are both "AzerothAquarium". The
// words in Status have the same check in renderer/status-text.test.js.
const INSTRUCTION = new RegExp([/\b(?:start|run|copy|rename|move|delete)\b.*AzerothAquarium\.(?:exe|scr)(?!\.previous)/, /\bstart it again\b/, /\brestart\b/,
  /\b(?:trying again|retrying|press Use as screensaver there)\b/, /\bmove the app\b/,
  /\b(?:check|verify) (?:the|that|any)\b.*\b(?:folder|files?|screensaver)\b/, /\bidentify the file\b/].map(({ source }) => source).join('|'), 'i');
test('both guides say to show file name extensions before the player starts, checks, renames or deletes one of the two files, unless there is only one', () => {
  const without = [];
  for (const [file, heading] of [['README-FIRST.txt', /\n(?=[^\n]+\n-+\n)/], ['README.md', /^## /m]]) {
    const sections = fs.readFileSync(path.join(COMPANION, file), 'utf8').replaceAll('\r\n', '\n').split(heading).map((text) => text.replace(/^\d+\. |[*`"]/gm, '').replace(/\s+/g, ' '));
    assert.ok(sections.some((text) => /Show the extensions before you start, rename, move or delete either file\./.test(text)), file);
    for (const section of sections) {
      let told = false;
      for (const sentence of section.split(/(?<=\.)\s+(?=[A-Z-])/)) {
        const [hint, act] = [/show (?:file name|the) extensions/i, INSTRUCTION].map((words) => sentence.search(words));
        const first = told || (hint >= 0 && hint < act);
        told ||= hint >= 0;
        // In a folder that was empty there is only the app.
        const alone = /\bstart AzerothAquarium\.exe\.$/.test(sentence) && /Use an empty destination for the app\./.test(section);
        if (act >= 0 && !first && !alone) without.push(`${file}: ${sentence}`);
      }
    }
  }
  assert.deepEqual(without, []);
});
