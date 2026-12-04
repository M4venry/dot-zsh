// Explicit live smoke test: temporarily switches Spaces using disposable windows.
// Compile window-stack-probe.m first and pass the binary path as argv[2].
import assert from 'node:assert/strict';
import { execFileSync, spawn } from 'node:child_process';
import { once } from 'node:events';
import { fileURLToPath } from 'node:url';

const probe = process.argv[2];
const moveScript = fileURLToPath(new URL('../configs/yabai/move-window.sh', import.meta.url));
const guardedYabai = fileURLToPath(new URL('./fixtures/window-stack-live-command.mjs', import.meta.url));
assert.ok(probe, 'pass the compiled probe path');
const yabai = (...args) => execFileSync('/opt/homebrew/bin/yabai', ['-m', ...args], { encoding: 'utf8', timeout: 5000 }).trim();
const query = (...args) => JSON.parse(yabai('query', ...args));
const item = name => JSON.parse(execFileSync('/opt/homebrew/bin/sketchybar', ['--query', name], { encoding: 'utf8', timeout: 5000 }));
const pause = ms => new Promise(resolve => setTimeout(resolve, ms));
const originalSpace = query('--spaces', '--space').index;
const originalWindows = query('--windows');
const originalFocus = originalWindows.find(w => w['has-focus'])?.id;
assert.ok(query('--spaces').length >= 4, 'four existing Spaces needed');
const children = [];
async function createWindows() {
  const child = spawn(probe, ['windows'], { stdio: ['ignore', 'pipe', 'inherit'] });
  children.push(child);
  const [buffer] = await once(child.stdout, 'data');
  const info = JSON.parse(buffer.toString().split('\n')[0]);
  for (let i = 0; i < 50; i++) {
    if (info.windows.every(id => query('--windows').some(w => w.id === id))) return info;
    await pause(20);
  }
  throw new Error('test windows did not register with yabai');
}
async function checkSpace(id, expected) {
  for (let i = 0; i < 50; i++) {
    if (query('--windows', '--window', String(id)).space === expected) return;
    await pause(10);
  }
  assert.equal(query('--windows', '--window', String(id)).space, expected);
}

try {
  const first = await createWindows();
  const [a, b] = first.windows;
  yabai('window', String(a), '--space', '1');
  yabai('window', String(b), '--space', '3');
  yabai('space', '--focus', '3');
  yabai('window', '--focus', String(b));
  await checkSpace(b, 3);
  yabai('window', String(a), '--close');
  await pause(150);
  await checkSpace(b, 3);

  for (const [direction, expected] of [['next', 4], ['prev', 3], ['prev', 2], ['next', 3]]) {
    // Closing another window can briefly transfer focus to a user application.
    // Reestablish test focus, and independently guard all helper mutations.
    yabai('window', '--focus', String(b));
    for (let i = 0; i < 50 && query('--windows', '--window').id !== b; i++) await pause(10);
    assert.equal(query('--windows', '--window').id, b, 'disposable test window has focus');
    execFileSync('/bin/bash', [moveScript, direction], {
      timeout: 5000,
      env: { ...process.env, YABAI: guardedYabai, WINDOW_STACK_LIVE_WINDOW: String(b) },
    });
    await checkSpace(b, expected);
    assert.equal(query('--spaces', '--space').index, expected);
  }
  console.log('PASS: same-app sibling close and repeated move/follow retain the intended Space');

  const second = await createWindows();
  yabai('window', String(second.windows[0]), '--space', '2');
  yabai('window', String(second.windows[1]), '--space', '4');
  yabai('window', '--focus', String(b));
  children[1].kill('SIGTERM');
  await pause(150);
  await checkSpace(b, 3);
  console.log('PASS: indirect closure by terminating another instance leaves the survivor on Space 3');

  yabai('window', String(b), '--resize', 'abs:600:260');
  await pause(50);
  yabai('window', String(b), '--move', 'abs:500:0');
  await pause(80);
  const hit = (x, y) => JSON.parse(execFileSync(probe, ['hit', String(x), String(y)], { encoding: 'utf8' }));
  assert.equal(hit(650, 15).window, b, 'empty bar background passes through');
  const prayer = item('prayer').bounding_rects['display-1'];
  const prayerX = prayer.origin[0] + prayer.size[0] / 2;
  assert.equal(hit(prayerX, 15).window, b, 'read-only prayer item passes through');
  const barPid = Number(execFileSync('/usr/bin/pgrep', ['-x', 'sketchybar'], { encoding: 'utf8' }).trim());
  assert.equal(hit(30, 15).pid, barPid, 'launcher receives mouse input');
  assert.equal(hit(125, 15).pid, barPid, 'workspace button receives mouse input');
  console.log('PASS: WindowServer routes clicks through empty/read-only areas and retains clickable buttons');

  // Modest CPU contention, bounded to 1.5 seconds; no memory-pressure test.
  for (let i = 0; i < 2; i++) {
    const child = spawn(process.execPath, ['-e', 'const end=Date.now()+1500; while(Date.now()<end) Math.sqrt(Math.random());']);
    children.push(child);
  }
  const timings = [];
  for (const target of [4, 3, 4, 3, 4, 3]) {
    const start = performance.now();
    yabai('space', '--focus', String(target));
    for (let i = 0; i < 100 && item(`space.${target}`).icon.highlight !== 'on'; i++) await pause(2);
    assert.equal(query('--spaces', '--space').index, target);
    assert.equal(item(`space.${target}`).icon.highlight, 'on');
    assert.equal(item(`space.${target === 3 ? 4 : 3}`).icon.highlight, 'off');
    timings.push(Math.round((performance.now() - start) * 10) / 10);
  }
  console.log(`PASS: Space switch plus verified correct highlight under two CPU workers: ${timings.join(', ')} ms`);
} finally {
  for (const child of children) if (child.exitCode === null) child.kill('SIGTERM');
  if (query('--spaces', '--space').index !== originalSpace)
    yabai('space', '--focus', String(originalSpace));
  if (originalFocus && query('--windows').some(w => w.id === originalFocus && !w['has-focus']))
    yabai('window', '--focus', String(originalFocus));
  const current = query('--windows');
  for (const original of originalWindows) {
    const window = current.find(w => w.id === original.id);
    if (window) assert.equal(window.space, original.space, `user window ${original.id} stayed on its Space`);
  }
  console.log('Restored original Space/focus; original window assignments unchanged.');
}
