# LearNerd

Gamified, adaptive English-learning app. Two independent packages, no root build:

- `backend/`: Node 22+, Express 5, TypeORM/Postgres, Redis, BullMQ worker, Gemini. See `backend/CLAUDE.md`.
- `mobile/`: Flutter, Riverpod 3, go_router. See `mobile/CLAUDE.md`.
- `.docs/learnerd-full-architecture.md`: product and technical blueprint (2,600 lines). Grep its headings and read only the section you need.

## Checks

`node .claude/scripts/check.mjs [backend|mobile]` runs typecheck, Vitest, `flutter analyze` and `flutter test`. Don't run other heavy commands beside it: the backend timing tests fail on a busy machine. Run it for each package you touched before calling work done. There is no CI.

## Which source wins

Code beats docs where they disagree. Known drift:

- The blueprint's stack and repo layout (NestJS/Fastify, `apps/`, `packages/`) were not adopted.
- Its design values are partly outdated (uppercase buttons, radii, padding, heading weights). Use the tokens in `mobile/lib/core/theme/`.
- `mobile/README.md` says there is no backend and no dark theme. Both exist now.

## Product rules

- Professional English is the only mode. The others were removed; `mode` stays in the API and is always `professional`.
- Learners pick the language they come from. Only Bangla (`bn`) is open; others show as "Upcoming". This is set twice and must match: `AVAILABLE_LANGUAGES` (backend) and `NativeLanguage.available` (mobile).
- XP and streaks never affect level. Only tests change levels.
- Sign-in is by phone code only for now; Google and Apple are shown as upcoming. No email or password.
- Learners reach the level check and first plan before signing in; the guest's data moves into the account at sign-in.
- The server picks and scores level-check items. Never send an answer key to the app.
- Never present scores as official CEFR or IELTS results.

## API contract

Responses are `{ data, meta }` or `{ error: { code, message, details? }, meta }` under `/api/v1`. When a response shape changes, update together: `backend/src/views/`, the Dart `fromJson`, the fake in `mobile/test/support/`, and the route tables in `backend/README.md`.

## Style

- Comments and UI copy are short, plain English. Comments say why, not what.
- Never read or print `backend/.env`. New settings go in both `backend/src/config/env.ts` and `backend/.env.example`.
