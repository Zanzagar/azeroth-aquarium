'use strict';
// One complete "Use as screensaver" in a process of its own (test/main/install.test.js). It prints what Status was told, and
// which file was the .scr when the check had passed.
const nodeFs = require('node:fs');
const path = require('node:path');
const { captureLaunch, createInstaller } = require('../../src/main/install.js');
const { standIn, busyWhileHeld } = require('../helpers/placement-stand-in.js');

const [execPath, lock] = process.argv.slice(2);
const fs = busyWhileHeld(nodeFs, lock);
const scr = path.join(path.dirname(execPath), 'Azeroth Aquarium.scr');
const told = [];
let verified = null;
const files = { execPath, fs, path, warn: (text) => told.push(text) };
const installer = createInstaller({
  ...files, ...captureLaunch(files), loadHelper: () => standIn({ fs, path, lock }), wowFolder: () => path.join(path.dirname(execPath), 'no game here'),
  tell: (outcome) => told.push(outcome),
  programs: { async start() {
    const { ino, ctimeNs } = fs.lstatSync(scr, { bigint: true });
    verified = `${ino} ${ctimeNs}`;
  } },
});
installer.install().catch(() => {}).then(() => process.stdout.write(JSON.stringify({ told: String(told), verified })));
