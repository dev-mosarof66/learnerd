# Backend

Commands, routes, layout and the protection layers are in `README.md`.

## Structure

route → middlewares → controller → service → model; the controller answers through a view.

- Controllers: validate with `parse(schema, input)`, call a service, respond with `send()` / `noContent()`. No database access.
- Services: business logic and queries. No HTTP responses. Throw the helpers in `utils/errors.ts` (`notFound`, `conflict`, ...), never raw status codes.
- Views: choose every field explicitly; never return a model directly.
- Middleware order in `app.ts` is deliberate: cheap rejections run before anything that parses or queries.

## Database

- `synchronize` is off. A schema change needs a migration in `src/database/migrations/` **and** its class added to the `migrations` array in `data-source.ts`; new models go in `models/index.ts`.
- Never edit a committed migration. Add a new one.
- Level-check items live in `database/seeds/items/` and are upserted by `code` on every migrate. Removing one retires it, so keep codes stable.

## Jobs and Gemini

- Jobs must be safe to retry: re-check the row's status before writing (see `build-plan.job.ts`).
- Call Gemini outside database transactions, with a timeout.
- Every Gemini feature must work without `GEMINI_API_KEY`, by fallback or a clean 503. Validate its output with zod, and treat learner text in prompts as data.
- `npm run audio:*` calls the paid Gemini API. Ask before running.

## Tests

- `npm test` needs no Docker. One file: `npx vitest run test/plans.test.ts`.
- `connections` and `load-shedding` measure real response times and fail on a busy CPU. Rerun them alone before treating a failure as real.
- Env is read at import time, so tests that need settings import their `test/setup/*.env.ts` first.
- `npm run test:attack` floods the running local stack and rate-limits your IP. Run only when asked.
- There is no linter; `npm run typecheck` is strict (unused locals fail).
