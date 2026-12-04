#!/usr/bin/env node
// Safety fuse for testing a shortcut that ordinarily captures the focused window.
// Never let a focus change turn a live test into a mutation of a user's window.
import { execFileSync } from 'node:child_process';

const args = process.argv.slice(2);
const expected = Number(process.env.WINDOW_STACK_LIVE_WINDOW);
if (!Number.isInteger(expected) || expected <= 0) process.exit(2);
if (args[0] !== '-m') process.exit(2);
if (args[1] === 'window') {
  const target = args[2] === '--focus' ? args[3] : args[2];
  if (Number(target) !== expected) process.exit(2);
} else if (args[1] !== 'query' && args[1] !== 'space') {
  process.exit(2);
}

try {
  const result = execFileSync('/opt/homebrew/bin/yabai', args, { encoding: 'utf8', timeout: 5000 });
  if (args[1] === 'query' && args.includes('--windows') && args.at(-1) === '--window') {
    if (JSON.parse(result).id !== expected) process.exit(1);
  }
  process.stdout.write(result);
} catch (error) {
  process.exit(error.status || 1);
}
