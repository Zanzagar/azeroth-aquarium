'use strict';
// Windows owns the screensaver selection (asap-plan.md section 3.5).
const DESKTOP = 'HKCU\\Control Panel\\Desktop';
// A per-user policy overrides the ordinary choice (Microsoft Learn,
// SCRNSAVE.EXE and ADMX_ControlPanelDisplay, Force specific screen saver).
const POLICY = 'HKCU\\Software\\Policies\\Microsoft\\Windows\\Control Panel\\Desktop';
const VALUE = 'SCRNSAVE.EXE';

// reg.exe prints four spaces between fields, even before an empty value.
// Preserve the entire path so the installer can reject ambiguous whitespace.
const setting = /^\r\nHKEY_CURRENT_USER\\Control Panel\\Desktop\r\n    SCRNSAVE\.EXE    (REG_SZ|REG_EXPAND_SZ)    ([^\r\n]*)\r\n\r\n$/i;

const uncertain = /[^ -~]|\?/;

// Windows spells one and the same selection in two ways. Measured on Windows 11, build 26300, 2026-12-25, while our own file
// name still had a space:
//   C:\...\AAQ-SP~1\AZEROT~1\<name>.scr    after desk.cpl,InstallScreenSaver
//   "C:\...\AAQ-SP~1\AZEROT~1\<name>.scr"  after Apply in Windows' dialog with another wait, 3 of 3 times
// It has none now (install.js), but a folder in the path can have one.
// Only this function knows about the quotes, so both spellings compare as one path everywhere else. A file name in
// Windows cannot hold a quote: with any other one, such as an empty pair or a command line, the answer is null.
function withoutQuotes(value) {
  const name = /^"([^"]+)"$/.exec(value)?.[1] ?? value;
  return name.includes('"') ? null : name;
}

// Registry names are case-insensitive. Padded or repeated names
// leave it unclear what was listed.
function listingName(name, seen) {
  if (!name || name.trim() !== name || uncertain.test(name)) return null;
  const folded = name.toUpperCase();
  if (seen.has(folded)) return null;
  seen.add(folded);
  return folded;
}

// Exit 1 covers absence and errors. Require a successful listing without
// the value (or, for a missing policy key, without the child).
function confirmsAbsence(stdout, key, child) {
  if (typeof stdout !== 'string' || !stdout.startsWith('\r\n') || !stdout.endsWith('\r\n') || stdout.includes('\0')) return false;
  const name = key.replace(/^HKCU/, 'HKEY_CURRENT_USER').toUpperCase();
  let rows = stdout.slice(2, -2).split('\r\n');
  if (!uncertain.test(rows[0]) && rows[0].toUpperCase() === name) {
    // The header must be followed by values and a blank line, even
    // when immediate subkeys follow. A partial listing proves nothing.
    const end = rows.indexOf('');
    if (end < 2) return false;
    const labels = new Set();
    const field = /^    REG_(?:SZ|EXPAND_SZ|MULTI_SZ|DWORD|QWORD|BINARY|NONE|LINK|DWORD_BIG_ENDIAN|RESOURCE_LIST|FULL_RESOURCE_DESCRIPTOR|RESOURCE_REQUIREMENTS_LIST)    .*$/i;
    for (const row of rows.slice(1, end)) {
      // Data such as a wallpaper path can contain non-ASCII bytes.
      // Only interpret the label and type.
      const at = row.indexOf('    ', 4);
      if (!row.startsWith('    ') || at < 5 || !field.test(row.slice(at))) return false;
      const label = listingName(row.slice(4, at), labels);
      if (!label || (!child && label === VALUE)) return false;
    }
    rows = rows.slice(end + 1);
  }
  // reg.exe can also list subkeys alone, without a header or values.
  const subkeys = new Set();
  for (const row of rows) {
    if (uncertain.test(row) || !row.toUpperCase().startsWith(name + '\\')) return false;
    const subkey = listingName(row.slice(name.length + 1), subkeys);
    if (!subkey || subkey.includes('\\') || subkey === child) return false;
  }
  return true;
}

function createSelection(programs) {
  async function query(...args) {
    const { stdout } = await programs.run('reg.exe', ['query', ...args], { windowsHide: true });
    // Latin-1 preserves each byte. Never interpret high bytes as part of
    // a selected path, or mistake a replacement '?' for a real character.
    return Buffer.isBuffer(stdout) ? stdout.toString('latin1') : stdout;
  }

  async function checkPolicy() {
    // The policy branch often does not exist. Stop at the first readable
    // parent. An existing but unreadable child must never count as absent.
    let key = POLICY;
    let child;
    for (;;) {
      let reply;
      try {
        reply = await query(key);
      } catch (err) {
        if (err.code !== 1 || key === 'HKCU\\Software') throw err;
        const at = key.lastIndexOf('\\');
        child = key.slice(at + 1).toUpperCase();
        key = key.slice(0, at);
        continue;
      }
      if (!confirmsAbsence(reply, key, child)) throw new Error('Could not rule out a Windows screensaver policy');
      return;
    }
  }

  async function current() {
    let reply;
    try {
      reply = await query(DESKTOP, '/v', VALUE);
    } catch (err) {
      if (err.code !== 1 || !confirmsAbsence(await query(DESKTOP), DESKTOP)) throw err;
      return { type: null, value: '' };
    }
    const match = typeof reply === 'string' && setting.exec(reply);
    if (!match || uncertain.test(match[2])) throw new Error('Unexpected SCRNSAVE.EXE reply');
    const type = match[1].toUpperCase();
    const value = withoutQuotes(match[2]);
    // Windows may expand variables in a different environment.
    if (value === null || (type === 'REG_EXPAND_SZ' && value)) return null;
    return { type, value };
  }

  return { checkPolicy, current };
}

module.exports = { createSelection };
