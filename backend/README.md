# LearNerd backend

The API and background worker for the LearNerd app: Node.js, Express 5,
TypeORM on PostgreSQL, Redis, and BullMQ.

## Run it with Docker

```sh
cd backend
docker compose up --build
```

That starts five containers:

| Service    | What it does                                                    | Host port |
| ---------- | --------------------------------------------------------------- | --------- |
| `postgres` | PostgreSQL 16                                                   | 5433      |
| `redis`    | Redis 7: queues, rate limits, sign-in code limits               | 6380      |
| `migrate`  | Runs the migrations, seeds the level-check items and Resources content, then exits | none      |
| `api`      | The REST API                                                    | 3000      |
| `worker`   | BullMQ jobs: building plans, sending SMS codes, daily reminders, nightly Resources picks | none      |

The `api` and `worker` containers start after `migrate` finishes successfully.

To check it's up:

```sh
curl http://localhost:3000/health
# {"status":"ok","db":true,"redis":true}
```

No `.env` is needed: every setting has a development default. To change one,
copy `.env.example` to `.env`. To change host ports, set `POSTGRES_PORT`,
`REDIS_PORT` or `API_PORT`.

To stop it, run `docker compose down`. Add `-v` to also delete the database
and Redis data.

## Run it on your machine (hot reload)

Start only the data services in Docker, and run the code with `tsx`:

```sh
docker compose up -d postgres redis
npm install
npm run dev:migrate   # migrations + seed
npm run dev           # API on :3000
npm run dev:worker    # in a second terminal
```

The defaults point at `localhost:5433` and `localhost:6380`. For readable
logs, set `LOG_PRETTY=true` in `.env`.

## Scripts

| Script                                  | Does                                     |
| --------------------------------------- | ---------------------------------------- |
| `npm run dev` / `dev:worker` / `dev:migrate` | Run from source with `tsx`          |
| `npm run build`                         | Compile to `dist/`                       |
| `npm start` / `start:worker` / `migrate`     | Run the compiled code               |
| `npm run typecheck`                     | Type-check the code and tests            |
| `npm test`                              | Unit and in-process attack tests (Vitest) |
| `npm run test:attack`                   | Attack simulation against the running stack |
| `npm run audio:listening`               | Generate missing listening clips with Gemini TTS (`--force`, `--verify`, or clip codes) |
| `npm run audio:review`                  | Gemini listens to every clip: voice, accent, pace, glitches, extra words |
| `npm run audio:sora`                    | Generate Sora's bundled lines into `mobile/assets/audio/sora/` |

## API

Every route is under `/api/v1`. Successful responses look like
`{ "data": ..., "meta": { "requestId": ... } }`. Errors look like
`{ "error": { "code", "message", "details"? }, "meta": ... }`. Validation
errors are `422`, with `details` listing each field and its problem.

Send `Authorization: Bearer <accessToken>` with each request. Guests can use
the onboarding routes (profile, level check, plans and notification
preferences).

### Auth (`/auth`)

| Route                       | Body                                   | Notes |
| --------------------------- | -------------------------------------- | ----- |
| `POST /guest`               | `{ displayName?, timezone?, explanationLanguage? }` | First screen. Returns tokens for a guest. |
| `POST /sso/google`          | `{ idToken, guestToken? }`             | Needs `GOOGLE_CLIENT_IDS`, otherwise `503`. |
| `POST /sso/apple`           | `{ idToken, guestToken? }`             | Needs `APPLE_CLIENT_IDS`, otherwise `503`. |
| `POST /phone/start`         | `{ phone }` (E.164, e.g. `+8801…`)     | `202`. The worker log prints the code in development. |
| `POST /phone/verify`        | `{ phone, code, guestToken? }`         | 6 digits, 5 minutes, 5 tries. |
| `POST /refresh`             | `{ refreshToken }`                     | Rotates the token. Reusing an old one signs that device out. |
| `POST /logout`              | `{ refreshToken }`                     | `204` |
| `GET /me`                   |                                        | Status and linked accounts. |

Sign-in returns `{ accessToken, refreshToken, expiresIn, user, isNew }`.
`guestToken` is the guest's access token:

- If the identity is new, the guest becomes the account.
- If the identity already has an account, the guest's level checks and plans
  move into it, along with any modes and name the account doesn't have.
  The guest's language and preferences replace the account's. The guest is
  then deleted.

### Profile (`/profile`)

- `GET` and `PATCH /`: `displayName`, `timezone` (IANA, e.g. `Asia/Dhaka`), `explanationLanguage`.

`explanationLanguage` is the learner's own language (`bn` or `en`). Only
languages in `AVAILABLE_LANGUAGES` (default `bn`) are accepted; others get
`422 validation_failed`.
- `GET` and `PATCH /preferences`: `interests`, `learningStyles`, `daysPerWeek`, `minutesPerDay`, `reminderTime` (`"HH:MM"`), `remindersEnabled`, `referralSource`.
- `GET /modes`: started modes with their levels.
- `GET /mode`: the active mode.
- `PUT /mode` with `{ mode }`: set the active mode. Only `professional` exists.

### Level check (`/assessments`)

The server picks and scores every item; the app never sees an answer key.
Guests can take the check before signing in: `POST /` returns a `token`,
sent as `X-Assessment-Token` on the session's other calls. The only mode is
`professional`.

| Route                            | Notes |
| -------------------------------- | ----- |
| `POST /`                         | Public. `{ mode, beginner? }` → `{ session, token }`. `beginner: true` records an A1 result straight away. |
| `POST /:id/next-item`            | `{ section, index, total, item }`, or `{ done: true }`. Listening items carry `audioUrl` when a recorded clip exists. |
| `POST /:id/responses`            | `{ itemId, answer }`, where `answer` is one of `{choice}`, `{notSure:true}`, `{seconds}`, `{skip:true}` (speaking only) or `{text}` (writing). |
| `POST /:id/pause`, `/:id/resume` | |
| `POST /:id/complete`             | Section scores, overall score, level and range. Safe to repeat. |
| `POST /:id/claim`                | Signed in. `{ token }` moves a guest check and its result to the account. `409 already_claimed` if another account has it. |
| `GET /:id`, `/:id/results`, `/history` | `/history` needs sign-in. |

8 grammar items, 5 listening, 2 speaking (skippable) and 1 writing task, from
a bank of 53 Professional English items. Grammar and listening adapt to the learner (doc §8.8).

### Audio

| Route                     | Notes |
| ------------------------- | ----- |
| `GET /audio/listening/<code>.mp3` | Recorded listening clips (`public/audio/listening`), cached for a week. |
| `POST /api/v1/sora/greeting` | Public. `{ name }` (a first name only) → WAV of Sora saying "Great work, {name}!". Cached on disk in `var/tts-cache`, limited by `RATE_LIMIT_SORA_VOICE_PER_HOUR`. Needs `GEMINI_API_KEY`. |

Clips are made with Gemini TTS (`GEMINI_TTS_MODEL`). Gemini appends a short
full-volume beep to each clip; `cleanSpeech` cuts it off. Voices per clip are
in `src/database/seeds/listening-voices.ts`; scripts in `.docs/listening-scripts.md`.

### Plans (`/learning-plans`)

| Route                        | Notes |
| ---------------------------- | ----- |
| `POST /initial`              | `202` with a `building` plan. The worker builds week 1 and the 12-week forecast. Poll until the status is `ready`. |
| `GET /current`               | The active plan for the active mode, or else the newest draft. |
| `GET /:id`, `/:id/activities`, `/history` | |
| `POST /:id/confirm`          | Makes a `ready` plan active. |
| `POST /:id/recalculate`      | Builds a new version from the current level and schedule. |

### Home (`/home`)

Guests too.

| Route | Answer |
| --- | --- |
| `GET /recommendations` | `{ skills, focus, levelLabel, nextCheckInDays, items }`. `skills` is the latest check's `{ grammar, listening, speaking, writing }` (0..100, null if skipped), or null before any check. `focus` is the lowest skill (null if none, or all within 5 points). `nextCheckInDays` counts to 28 days after the latest check. `items` (up to 4): `{ id, kind, title, reason, situation, route }`, `kind` one of `situation`, `lesson`, `phrase`, `polish`, `check`. Rules are in `services/recommendation-rules.ts`. |

### Practice (`/practice`)

Guests too.

| Route | Body | Answer |
| --- | --- | --- |
| `POST /polish` | `{ text, tone? }`, text 1..1500 chars, tone `polite` (default), `direct` or `friendly` | `{ polished, changes: [{ before, after, why }] }`, at most 6 changes. Changes are kept for `GET /resources/mistakes`. `503 ai_unavailable` when Gemini is off or fails. Limited by `RATE_LIMIT_POLISH_PER_HOUR` per learner. |
| `GET /situations` | | `[{ id, title, blurb }]` for `meeting`, `interview`, `client_email`, `presentation`, `phone_call`, `small_talk`. |
| `GET /situations/:id` | | `{ id, title, intro, phrases: [{ phrase, meaning, bangla }], dialogue: [{ speaker, line }] }`. Written by Gemini at the learner's level (B1 before any check), cached in Redis for 7 days per situation and level. Without Gemini, a fixed pack. Unknown id: `404`. |

### Resources (`/resources`)

Guests too. Content is in `database/seeds/resources.ts`, upserted on every migrate. Ids are `word:<slug>` and `phrase:<slug>`. A word is `{ id, word, ipa, partOfSpeech, meaning, bangla, example, topic, saved }`; a phrase is `{ id, phrase, meaning, bangla, example, usage, kind, topic, saved }`, `usage` one of `casual`, `work`, `both` and `kind` one of `daily`, `idioms`, `verbs`. Topics: Meetings, Email, Interviews, Presentations, Phone calls, Small talk, Negotiation, Office life.

| Route | Answer |
| --- | --- |
| `GET /` | `{ wordOfTheDay, phraseOfTheDay, todayPick, picks, counts: { words, daily, idioms, verbs, mistakes, saved }, topics }`. Word and phrase of the day change at midnight in `DAILY_PICKS_TZ` (the phrase is a `daily` one). `todayPick` is `{ type, word, phrase, mistake }`, `type` one of `word`, `phrase`, `mistake`, with the matching object filled and the others null. It is stored per learner per day in `daily_picks`: the worker's `daily-picks` job writes it for every signed-in learner at `DAILY_PICKS_CRON` (default `0 2 * * *`) in `DAILY_PICKS_TZ` (default `Asia/Dhaka`) and prunes rows older than 30 days. A learner the job hasn't reached yet (guests, new sign-ups) gets one decided on first request. The rule is `decideDailyPick` in `services/daily-pick.service.ts`. If the stored item is gone, the word of the day is shown. `picks` (up to 3): `{ id, title, reason, topic, target }`, `target` `words` or `phrases`, mapped from the home recommendations in `services/resource-rules.ts` and filled with other topics. |
| `GET /words?topic=&q=&saved=1` | Words; `meta.total`. `q` matches word or meaning. Unknown topic: `422`. |
| `GET /phrases?kind=&topic=&q=&saved=1` | Phrases; `meta.total`. |
| `PUT /saved/:id`, `DELETE /saved/:id` | `{ id, saved }`. Safe to repeat. Bad id format: `422`; unknown id: `404`. |
| `GET /mistakes` | `[{ id, source, before, after, why, createdAt }]`, newest 100; `meta.total`. `source` is `polish` for now. |

### Notification inbox (`/notifications`)

Signed-in learners only.

| Route | Body | Answer |
| --- | --- | --- |
| `GET /` | | `{ unread, items: [{ id, type, title, body, read, createdAt }] }`, newest 50. `type` is `welcome`, `plan_ready` or `daily_reminder`. |
| `POST /:id/read` | | 204. Marks one entry read. |
| `DELETE /:id` | | 204. Hides one entry for good. |
| `POST /devices` | `{ token, platform }` | `{ pushEnabled }`. Call on every launch and when the FCM token changes. |
| `POST /devices/remove` | `{ token }` | 204. Call before logging out. |
| `POST /test` | | `{ pushed }`. Temporary, and `404` in production. Adds a test entry and pushes it; `pushed` is false when push is off or no phone is registered. |

Each entry is also pushed through Firebase when `FCM_PROJECT_ID`, `FCM_CLIENT_EMAIL` and `FCM_PRIVATE_KEY` are set.

### Notifications (`/notification-preferences`)

`GET` and `PATCH` with `{ remindersEnabled, reminderTime }`. For signed-in
learners, this keeps a daily BullMQ job scheduled in their time zone.

## Layout (MVC)

```
src/
  models/            M: TypeORM models, one file each (user.model.ts, learning-plan.model.ts, ...)
  views/             V: what each response looks like (profile.view.ts, ...) and the { data, meta } envelope
  controllers/       C: read the request, validate, call a service, render a view
  routes/            URL → middleware → controller; index.ts mounts them under /api/v1
  services/          business logic and data access (auth, tokens, level check, plans, reminders)
  validators/        zod schemas for bodies and params
  middlewares/       auth, rate limits, compression, timeouts, load shedding, security, errors
  config/            env, logger, Redis, BullMQ queues
  database/          data source, migrations, seeds, migrate.ts
  workers/           BullMQ workers and their jobs
  utils/             tokens, crypto, levels, errors
  app.ts             the Express app and middleware order
  http-server.ts     the HTTP server with connection limits
  server.ts          starts the API
scripts/attack-test.ts   attack simulation against a running stack
test/                unit and in-process attack tests
```

A request goes **route → middlewares → controller → service → model**, and
the controller answers with a **view**. Controllers never query the
database, and services never build HTTP responses.

## Protection

Middleware order in `app.ts`. Cheap rejections come first:

| Layer | What it stops | Default |
| --- | --- | --- |
| Load shedding | CPU saturation: answers `503` + `Retry-After` straight away when the event loop lags | over 200 ms |
| Security headers (helmet) and CORS | Sniffing, framing, cross-site calls | strict CSP; no web origins |
| Request timeout | Slow handlers piling up | `503` after 15 s |
| Compression | Bandwidth: gzip/brotli over 1 KB (auth responses are never compressed, because of BREACH) | |
| API rate limit, before the body is read | Floods from one client | 300 a minute |
| Body limit | Huge payloads | 100 KB, then `413` |
| Auth rate limit | Sign-in and refresh brute force | 60 per 15 min |
| SMS rate limit | SMS cost abuse, on top of the per-number limits (30 s cooldown, 5 an hour) | 10 an hour |
| Polish rate limit | Gemini cost abuse on `/practice/polish`, per learner | 30 an hour |
| `/health` limit and 2 s cache | Using health checks to hammer the database (Docker's own checks are exempt) | 60 a minute |
| Validation (zod, strict) | Unknown fields, bad values | `422` |

The HTTP server (`http-server.ts`) also drops:
- clients that send headers too slowly (slowloris, after 10 s);
- connections that stay silent;
- idle keep-alive sockets after 65 s.

It caps connections at 10,000.

Limits are counted per client in Redis, so they hold across API instances.
They key on the user when signed in, and otherwise on the IP (a whole IPv6
/56 counts as one client). `X-Forwarded-For` is ignored unless
`TRUST_PROXY` is set. If Redis goes down, limits fail open and the API keeps
serving; a Redis outage can't hang requests.

**These protections don't replace edge protection.** They stop abuse and
single-source floods, and keep one instance alive under load. A real
distributed DDoS has to be absorbed before it reaches the server: put the
API behind a load balancer or CDN with DDoS and WAF protection, and set
`TRUST_PROXY=1`.

## Tests

```sh
npm test               # unit tests + in-process attack tests (no Docker needed)
npm run test:attack    # attack simulation against the running stack
```

`npm test` runs the real app in-process and checks:
- security headers;
- 400, 413 and 422 handling;
- rate limits, and that a spoofed `X-Forwarded-For` doesn't bypass them;
- slowloris and silent sockets being dropped while normal requests are still served;
- request timeouts;
- compression;
- load shedding under a saturated event loop.

`npm run test:attack` needs `docker compose up -d --build` first. It runs:
- oversized, malformed and deeply nested bodies;
- 200 slowloris sockets and 200 silent sockets;
- 80 sign-in guesses;
- a spoofed-IP attempt;
- a 15-second flood with 200 connections.

It passes when the API rejects the abuse cheaply, never errors and is still
healthy afterwards. Your IP stays rate-limited for a while afterwards. To
clear it locally:

```sh
docker compose exec redis sh -c "redis-cli --scan --pattern 'rl:*' | xargs -r redis-cli del"
```

## Not built yet

- Lessons, resources, progress and gamification (XP, streaks).
- SMS goes through sms.net.bd (`SMS_PROVIDER=smsnetbd`); `log` prints codes for development.
- Billing.
- A real speaking score. For now it's based on recording length.
- The full item bank. Only a starter set is seeded.
- `/learning-path`, and goals from doc §12.

Before production, set `JWT_SECRET` and `OTP_SECRET`, plus a real
`SMS_PROVIDER`. Without these, the server won't start.
