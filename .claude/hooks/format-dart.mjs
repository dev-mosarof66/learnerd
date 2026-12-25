// PostToolUse (Edit|Write): formats the edited Dart file at the project's width.
// Never blocks: a half-finished edit that doesn't parse is left as it is.
import { spawnSync } from 'node:child_process';
import { readFileSync } from 'node:fs';

const file = JSON.parse(readFileSync(0, 'utf8')).tool_input?.file_path ?? '';
if (/[\\/]mobile[\\/](lib|test)[\\/].*\.dart$/.test(file)) {
  const dart = process.env.FLUTTER_BIN ? `"${process.env.FLUTTER_BIN}/dart"` : 'dart';
  // The path goes through the environment, so the shell never parses it.
  const ref = process.platform === 'win32' ? '"%DART_FILE%"' : '"$DART_FILE"';
  spawnSync(`${dart} format --line-length=140 ${ref}`, { shell: true, stdio: 'ignore', env: { ...process.env, DART_FILE: file } });
}
