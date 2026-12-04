#!/usr/bin/env node
import { appendFileSync, readFileSync, writeFileSync } from 'node:fs';

const args = process.argv.slice(2);
const dir = process.env.WINDOW_STACK_TEST_DIR;
appendFileSync(`${dir}/calls.jsonl`, `${JSON.stringify(args)}\n`);
const spec = JSON.parse(readFileSync(`${dir}/spec.json`, 'utf8'));
if (args[0] !== '-m' || args[1] !== 'query') {
  if (args[1] === 'window' && args[3] === '--space') {
    const id = args[2];
    if (spec.destroyOnMove) delete spec.windows[id];
    else spec.windows[id] = { ...(spec.windows[id] ?? spec.focused), space: Number(args[4]) };
    writeFileSync(`${dir}/spec.json`, JSON.stringify(spec));
  }
  process.exit(0);
}
if (spec.failQuery) process.exit(1);
if (spec.malformed) { process.stdout.write('['); process.exit(0); }
let response;
if (args[2] === '--displays') response = spec.display;
else if (args[2] === '--spaces') response = args[3] === '--space'
  ? { index: spec.space ?? 1 }
  : spec.spaces ?? [1, 2, 3, 4, 5].map(index => ({ index, 'is-native-fullscreen': false }));
else if (args[3] === '--window') {
  response = args[4] ? spec.windows?.[args[4]] : spec.focused;
  if (!response) process.exit(1);
} else response = args[3] === '--space' ? spec.spaceWindows : spec.allWindows;
if (spec.delay) await new Promise(resolve => setTimeout(resolve, spec.delay));
process.stdout.write(JSON.stringify(response ?? []));
