// Explicit live test: posts scrolls across the bar and into disposable windows.
import assert from 'node:assert/strict';
import { execFileSync, spawn } from 'node:child_process';

const probe = process.argv[2];
assert.ok(probe, 'pass the compiled window-stack-probe path');
const run = (command, args) => execFileSync(command, args, { encoding: 'utf8', timeout: 5000 }).trim();
const yabai = (...args) => run('/opt/homebrew/bin/yabai', ['-m', ...args]);
const query = (...args) => JSON.parse(yabai('query', ...args));
const bar = (...args) => run('/opt/homebrew/bin/sketchybar', args);
const item = name => JSON.parse(bar('--query', name));
const pause = ms => new Promise(resolve => setTimeout(resolve, ms));
const currentSpace = () => query('--spaces', '--space').index;
const originalSpace = currentSpace();
const originalWindows = query('--windows');
const originalFocus = originalWindows.find(w => w['has-focus'])?.id;
const originalBar = item('bar');
const received = [];
let child;

async function waitSpace(expected) {
  for (let i = 0; i < 50 && currentSpace() !== expected; i++) await pause(10);
  assert.equal(currentSpace(), expected);
  assert.equal(item(`space.${expected}`).icon.highlight, 'on');
}
async function scroll(x, y, delta) {
  // Respect the bar's existing 150ms scroll repeat limiter.
  await pause(180);
  run(probe, ['scroll', String(x), String(y), String(delta)]);
}

try {
  assert.equal(originalBar.click_through, 'on');
  assert.ok(originalBar.scroll_state.regions.length > 0);
  const barPid = run('/usr/bin/pgrep', ['-x', 'sketchybar']);
  const hsPid = run('/usr/bin/pgrep', ['-x', 'Hammerspoon']);
  const taps = JSON.parse(run(probe, ['taps', hsPid]));
  assert.ok(taps.some(tap => tap.enabled && tap.scroll_only), 'active tap contains only wheel events');
  assert.ok(taps.every(tap => tap.scroll_only), 'no clicks, drags, or keyboard events are intercepted');
  assert.ok(query('--spaces').length >= 3, 'three existing Spaces needed');
  if (currentSpace() !== 2) yabai('space', '--focus', '2');

  child = spawn(probe, ['windows'], { stdio: ['ignore', 'pipe', 'inherit'] });
  const ready = new Promise((resolve, reject) => {
    let buffer = '';
    child.on('error', reject);
    child.stdout.on('data', chunk => {
      buffer += chunk;
      let end;
      while ((end = buffer.indexOf('\n')) >= 0) {
        const message = JSON.parse(buffer.slice(0, end));
        buffer = buffer.slice(end + 1);
        if (message.windows) resolve(message);
        else received.push(message);
      }
    });
  });
  const fixture = await ready;
  const target = fixture.windows[1];
  for (let i = 0; i < 50 && !query('--windows').some(w => w.id === target); i++) await pause(20);
  yabai('window', String(target), '--resize', 'abs:600:260');
  await pause(50);
  yabai('window', String(target), '--move', 'abs:500:0');
  await pause(80);

  const hit = (x, y) => JSON.parse(run(probe, ['hit', String(x), String(y)]));
  assert.equal(hit(650, 15).window, target, 'blank area remains click-through');
  const center = name => {
    const rect = item(name).bounding_rects['display-1'];
    return rect.origin[0] + rect.size[0] / 2;
  };
  assert.equal(hit(center('prayer'), 15).window, target, 'read-only widget remains click-through');
  assert.equal(hit(center('app.helium'), 15).pid, Number(barPid), 'launcher remains clickable');

  await scroll(650, 100, -1);
  await pause(100);
  assert.equal(currentSpace(), 2, 'scrolling below the bar does not switch Spaces');
  assert.ok(received.some(e => e.input === 'scroll'), 'application receives scrolling below the bar');
  const before = received.length;
  const width = query('--displays', '--display', '1').frame.w;
  for (const [label, x] of [
    ['left padding', 5], ['empty middle', 650], ['prayer', center('prayer')],
    ['CPU widget', center('cpu')], ['separator', center('app_launchers.separator')],
    ['launcher', center('app.helium')], ['space button', center('space.3')],
    ['right padding', width - 2],
  ]) {
    await scroll(x, 15, -1);
    await waitSpace(3);
    await scroll(x, 15, 1);
    await waitSpace(2);
    console.log(`PASS: scroll both directions over ${label}, exactly one Space per event`);
  }
  assert.equal(received.length, before, 'bar scrolling is consumed instead of also scrolling the app');

  bar('--bar', 'hidden=on');
  await scroll(650, 15, -1);
  await pause(100);
  assert.equal(currentSpace(), 2, 'hidden bar does not capture scrolling');
  bar('--bar', 'hidden=off');
  assert.equal(hit(650, 15).window, target, 'click-through persists after hiding/showing the bar');
  console.log('PASS: outside/hidden-bar scrolling is unchanged; click/drag targets and app scrolling remain correct');
} finally {
  bar('--bar', `hidden=${originalBar.hidden}`);
  if (child && child.exitCode === null) child.kill('SIGTERM');
  if (currentSpace() !== originalSpace) yabai('space', '--focus', String(originalSpace));
  if (originalFocus && query('--windows').some(w => w.id === originalFocus && !w['has-focus']))
    yabai('window', '--focus', String(originalFocus));
  const current = query('--windows');
  for (const original of originalWindows) {
    const window = current.find(w => w.id === original.id);
    if (window) assert.equal(window.space, original.space);
  }
  console.log('Restored original Space/focus; original window assignments unchanged.');
}
