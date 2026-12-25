// PreToolUse (Edit|Write): asks before changing a migration that is already
// committed. Databases that ran it would never see the change.
import { execFileSync } from 'node:child_process';
import { readFileSync } from 'node:fs';
import { basename, dirname } from 'node:path';

const file = JSON.parse(readFileSync(0, 'utf8')).tool_input?.file_path ?? '';
if (/[\\/]database[\\/]migrations[\\/][^\\/]+\.ts$/.test(file)) {
  let committed = false;
  try {
    execFileSync('git', ['cat-file', '-e', `HEAD:./${basename(file)}`], { cwd: dirname(file), stdio: 'ignore' });
    committed = true;
  } catch {
    // Not in HEAD: a new migration, free to edit.
  }
  if (committed) {
    console.log(
      JSON.stringify({
        hookSpecificOutput: {
          hookEventName: 'PreToolUse',
          permissionDecision: 'ask',
          permissionDecisionReason: `${basename(file)} is already committed and may have run. Add a new migration instead.`,
        },
      }),
    );
  }
}
