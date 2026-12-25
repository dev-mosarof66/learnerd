---
name: check
description: Run LearNerd's checks (typecheck, Vitest, flutter analyze, flutter test) and report. Use before calling work done, before a commit, or when asked whether the build or tests pass.
---

1. Run `node .claude/scripts/check.mjs` from the repo root. Add `backend` or `mobile` if only that package changed.
2. For each failure, find the cause and say whether the current change introduced it or it was there before.
3. Fix failures the current change caused, then run it again. Report earlier ones without fixing them unless asked. Never weaken or skip a test to make it pass.
4. If a screen changed, also render it as described in `mobile/CLAUDE.md` and look at the PNG.
