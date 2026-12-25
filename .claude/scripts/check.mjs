// Runs every check: node .claude/scripts/check.mjs [backend|mobile]
// Prints one line per check, plus the end of the output for any that fail.
//
// Groups run one after another, and checks inside a group run together. All
// at once is slower on an 8 GB machine (it swaps), and the backend tests that
// measure response times fail when other work competes for the CPU.
import { spawn } from 'node:child_process';
import { fileURLToPath } from 'node:url';

const root = fileURLToPath(new URL('../../', import.meta.url));
// FLUTTER_BIN is the SDK's bin folder, for machines where flutter isn't on PATH.
const flutter = process.env.FLUTTER_BIN ? `"${process.env.FLUTTER_BIN}/flutter"` : 'flutter';

const groups = [
  [['backend', 'vitest', 'npm test --silent']],
  [
    ['backend', 'typecheck', 'npm run -s typecheck'],
    ['mobile', 'analyze', `${flutter} analyze --no-pub`],
  ],
  [['mobile', 'flutter test', `${flutter} test --no-pub --reporter failures-only`]],
];

const only = process.argv[2];
if (only && only !== 'backend' && only !== 'mobile') {
  console.error(`Unknown package "${only}". Use backend or mobile.`);
  process.exit(2);
}

const run = ([pkg, name, command]) =>
  new Promise((resolve) => {
    const started = Date.now();
    let out = '';
    const child = spawn(command, { cwd: root + pkg, shell: true });
    child.stdout.on('data', (d) => (out += d));
    child.stderr.on('data', (d) => (out += d));
    child.on('close', (code) => {
      console.log(`${code === 0 ? 'PASS' : 'FAIL'}  ${pkg} ${name} (${Math.round((Date.now() - started) / 1000)}s)`);
      resolve({ label: `${pkg} ${name}`, ok: code === 0, out });
    });
  });

const failed = [];
for (const group of groups) {
  const results = await Promise.all(group.filter(([pkg]) => !only || pkg === only).map(run));
  failed.push(...results.filter((r) => !r.ok));
}
for (const f of failed) console.log(`\n--- ${f.label}\n${f.out.trim().slice(-6000)}`);
process.exitCode = failed.length ? 1 : 0;
