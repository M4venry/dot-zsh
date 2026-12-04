import test from 'node:test';
import assert from 'node:assert/strict';
import { mkdtempSync, readFileSync, writeFileSync, rmSync, mkdirSync, existsSync } from 'node:fs';
import { tmpdir } from 'node:os';
import { resolve, dirname } from 'node:path';
import { fileURLToPath } from 'node:url';
import { spawn, spawnSync } from 'node:child_process';

const root = resolve(dirname(fileURLToPath(import.meta.url)), '..');
const command = resolve(root, 'tests/fixtures/window-stack-command.mjs');
const normalize = 'configs/yabai/normalize-maximized-window.sh';
const layout = 'configs/yabai/window-layout.sh';
const quit = 'configs/yabai/quit-app-on-last-window.sh';
const apps = 'configs/sketchybar/plugins/workspace_apps.sh';
const move = 'configs/yabai/move-window.sh';
const fullWindow = {
  id: 42, pid: 1234, display: 1, space: 1, app: 'Helium',
  role: 'AXWindow', subrole: 'AXStandardWindow',
  frame: { x: 0, y: 0, w: 1920, h: 1200 },
  'is-floating': false, 'is-visible': true, 'is-minimized': false, 'has-focus': true,
};

function fixture(t, spec = {}) {
  const dir = mkdtempSync(resolve(tmpdir(), 'window-stack-test-'));
  t.after(() => rmSync(dir, { recursive: true, force: true }));
  const base = {
    display: { id: 99, index: 1, frame: { x: 0, y: 0, w: 1920, h: 1200 } },
    focused: { ...fullWindow, id: 99 }, windows: { 42: fullWindow }, ...spec,
  };
  const update = value => writeFileSync(`${dir}/spec.json`, JSON.stringify({ ...base, ...value }));
  update({});
  const env = {
    ...process.env, TMPDIR: `${dir}/`, WINDOW_STACK_TEST_DIR: dir,
    YABAI: command, SKETCHYBAR: command, OSASCRIPT: command,
    YABAI_WINDOW_ID: '42',
  };
  const calls = () => existsSync(`${dir}/calls.jsonl`)
    ? readFileSync(`${dir}/calls.jsonl`, 'utf8').trim().split('\n').filter(Boolean).map(JSON.parse)
    : [];
  function run(script, args = [], overrides = {}) {
    const result = spawnSync('/bin/bash', [resolve(root, script), ...args], {
      env: { ...env, ...overrides }, encoding: 'utf8', timeout: 10000,
    });
    assert.equal(result.status, 0, result.stderr || result.error?.message);
    return calls();
  }
  const start = script => {
    const child = spawn('/bin/bash', [resolve(root, script)], { env });
    let error = '';
    child.stderr.on('data', data => { error += data; });
    const done = new Promise((resolve, reject) => {
      child.on('error', reject);
      child.on('exit', code => code === 0 ? resolve() : reject(new Error(error)));
    });
    return { child, done };
  };
  return { dir, env, update, calls, run, start };
}
const mutations = calls => calls.filter(args => args[0] === '-m' && args[1] === 'window');

test('normalization always targets the triggering window, even after focus changes', t => {
  const f = fixture(t);
  assert.deepEqual(mutations(f.run(normalize)), [
    ['-m', 'window', '42', '--toggle', 'float', '--grid', '1:1:0:0:1:1'],
  ]);
  assert.ok(f.calls().some(args => args.join(' ') === '-m query --displays --display 1'));
});

test('a destroyed window never falls back to a newly focused window', t => {
  const f = fixture(t, { windows: {} });
  assert.deepEqual(mutations(f.run(normalize)), []);
  assert.deepEqual(f.calls(), [['-m', 'query', '--windows', '--window', '42']]);
});

test('missing window ID causes no queries or mutations', t => {
  assert.deepEqual(fixture(t).run(normalize, [], { YABAI_WINDOW_ID: '' }), []);
});

for (const [name, changes] of [
  ['native fullscreen', { 'is-native-fullscreen': true }],
  ['minimized', { 'is-minimized': true }],
  ['helper', { subrole: 'AXDialog' }],
]) {
  test(`normalization leaves ${name} windows alone`, t => {
    const f = fixture(t, { windows: { 42: { ...fullWindow, ...changes } } });
    assert.deepEqual(mutations(f.run(normalize)), []);
  });
}

test('ordinary windows have bounded retries and are never resized', t => {
  const f = fixture(t, { windows: { 42: { ...fullWindow, frame: { x: 50, y: 80, w: 900, h: 600 } } } });
  assert.deepEqual(mutations(f.run(normalize)), []);
  assert.equal(f.calls().filter(args => args[2] === '--windows').length, 3);
});

test('repeated maximize does not toggle a floating window back to tiled', t => {
  const f = fixture(t, { focused: { ...fullWindow, 'is-floating': true } });
  assert.deepEqual(mutations(f.run(layout, ['maximize'])), [
    ['-m', 'window', '42', '--grid', '1:1:0:0:1:1'],
  ]);
});

test('Option+Down recognizes a maximized frame below the bar', t => {
  const f = fixture(t, { focused: { ...fullWindow, frame: { x: 0, y: 30, w: 1920, h: 1170 } } });
  assert.deepEqual(mutations(f.run(layout, ['toggle-down'])), [
    ['-m', 'window', '42', '--toggle', 'float', '--grid', '10:10:1:1:8:8'],
  ]);
});

test('a minimized window on another space cannot pull the user there', t => {
  const f = fixture(t, { windows: { 42: { ...fullWindow, space: 3, 'is-minimized': true } } });
  const state = `${f.dir}/yabai-window-layout-${process.getuid()}`;
  mkdirSync(state);
  writeFileSync(`${state}/last-minimized`, '42 1234\n');
  assert.deepEqual(mutations(f.run(layout, ['toggle-down'])), [
    ['-m', 'window', '99', '--toggle', 'float', '--grid', '10:10:1:1:8:8'],
  ]);
});

test('restoration stays attached to the saved window through deminimize/focus/grid', t => {
  const f = fixture(t, { windows: { 42: { ...fullWindow, 'is-minimized': true } } });
  const state = `${f.dir}/yabai-window-layout-${process.getuid()}`;
  mkdirSync(state);
  writeFileSync(`${state}/last-minimized`, '42 1234\n');
  assert.deepEqual(mutations(f.run(layout, ['toggle-down'])), [
    ['-m', 'window', '42', '--deminimize', '--focus', '--toggle', 'float', '--grid', '10:10:1:1:8:8'],
  ]);
});

for (const [name, spec] of [
  ['minimized browser on another space', { allWindows: [{ ...fullWindow, space: 3, 'is-minimized': true }] }],
  ['failed yabai query', { failQuery: true }],
  ['malformed yabai reply', { malformed: true }],
]) {
  test(`quit handler fails closed for ${name}`, t => {
    const f = fixture(t, spec);
    assert.ok(f.run(quit).every(args => args[0] === '-m'));
  });
}

test('quit handler checks the application itself without launching it', t => {
  const f = fixture(t, { allWindows: [] });
  const script = f.run(quit).find(args => args[0] === '-e').join(' ');
  assert.match(script, /if application "Helium" is running/);
  assert.match(script, /if \(count of windows\) is 0 then quit/);
  assert.match(script, /with timeout of 2 seconds/);
});

test('workspace summary counts app windows but excludes helpers/minimized windows', t => {
  const f = fixture(t, { spaceWindows: [fullWindow, fullWindow,
    { ...fullWindow, app: 'Orca' }, { ...fullWindow, app: 'Helper', subrole: 'AXDialog' },
    { ...fullWindow, app: 'Hidden', 'is-minimized': true }] });
  assert.deepEqual(f.run(apps).filter(args => args[0] === '--set'), [
    ['--set', 'workspace_apps', 'label=Helium (2)  |  Orca'],
  ]);
});

test('overlapping refreshes cannot publish a stale workspace summary', async t => {
  const f = fixture(t, { spaceWindows: [{ ...fullWindow, app: 'Old' }], delay: 200 });
  const first = f.start(apps);
  for (let i = 0; i < 100 && f.calls().length === 0; i++)
    await new Promise(resolve => setTimeout(resolve, 10));
  assert.equal(f.calls().length, 1, 'first query started');
  f.update({ spaceWindows: [{ ...fullWindow, app: 'Latest' }], delay: 0 });
  const second = f.start(apps);
  await Promise.all([first.done, second.done]);
  assert.deepEqual(f.calls().filter(args => args[0] === '--set'), [
    ['--set', 'workspace_apps', 'label=Latest'],
  ]);
  const state = `${f.dir}/sketchybar-workspace-apps-${process.getuid()}`;
  assert.equal(existsSync(`${state}/lock`), false);
  assert.equal(existsSync(`${state}/pending`), false);
});

test('move-and-follow fixes the window identity and numeric destination before changing focus', t => {
  const f = fixture(t, { focused: fullWindow });
  const commands = f.run(move, ['next']).filter(args => args[1] !== 'query');
  assert.deepEqual(commands, [
    ['-m', 'window', '42', '--space', '2'],
    ['-m', 'space', '--focus', '2'],
    ['-m', 'window', '--focus', '42'],
  ]);
});

test('closing a window during its move never focuses a replacement or switches desktops', t => {
  const f = fixture(t, { focused: fullWindow, destroyOnMove: true });
  assert.deepEqual(f.run(move, ['next']).filter(args => args[1] !== 'query'), [
    ['-m', 'window', '42', '--space', '2'],
  ]);
});

test('moving left at the first desktop is a no-op', t => {
  const f = fixture(t, { focused: fullWindow });
  assert.deepEqual(mutations(f.run(move, ['prev'])), []);
});

test('native fullscreen destinations are never selected for a moved window', t => {
  const f = fixture(t, { focused: fullWindow,
    spaces: [{ index: 1 }, { index: 2, 'is-native-fullscreen': true }] });
  assert.deepEqual(mutations(f.run(move, ['next'])), []);
});

test('all move shortcuts use the serialized, identity-bound helper', () => {
  const config = JSON.parse(readFileSync(resolve(root, 'configs/karabiner/karabiner.json'), 'utf8'));
  const commands = config.profiles.flatMap(p => p.complex_modifications.rules)
    .flatMap(rule => rule.manipulators).flatMap(m => m.to ?? [])
    .map(action => action.shell_command ?? '').filter(c => c.includes('move-window.sh') || c.includes('window --space'));
  assert.equal(commands.length, 8);
  for (const command of commands)
    assert.match(command, /^exec "\$HOME\/\.config\/yabai\/move-window.sh" (prev|next)$/);
});
