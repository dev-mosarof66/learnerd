# LearNerd: AI content generation and recommendation engine (LLD)

Low-level design for three things:

1. A fully automated, AI-powered content pipeline for Professional English (listening, speaking, reading, writing).
2. Recommender A: picks content from the learner's preferences (job sector, role, interests).
3. Recommender B: picks content from the learner's tracked mistakes.

Status: proposal. Nothing here is built yet. Written 2026-12-25.

---

## 1. Where we start from

Read from the code and `.docs/learnerd-full-architecture.md` (sections 7, 9, 14).

| Area | What exists today | Gap this design closes |
|---|---|---|
| Stack | Node 22, Express 5, Postgres (TypeORM), Redis, BullMQ, Gemini | Adds one Python service (FastAPI) with MongoDB |
| Content | 6 fixed situations; Gemini writes a phrase pack per situation and level band, cached in Redis 7 days (`practice.service.ts`) | No stored content bank, no reading, no exercises with answers, no per-sector content |
| Plans | Gemini writes week 1 lesson titles from level-check evidence (`plan-ai.ts`) | Lessons are titles only; there is no activity behind them |
| Recommendations | 8 hand-written rules on the home screen (`recommendation-rules.ts`) | Rules don't learn and can't rank a content bank |
| Mistakes | `learner_mistakes`: `before`, `after`, `why`, source `polish` or `lesson` | No error category, so mistakes can't be counted or matched to content |
| Preferences | `interests[]`, `learning_styles[]`, minutes and days | No job sector or role is stored |
| Skills | Level check scores grammar, listening, speaking, writing | No reading score |
| Blueprint | Section 9 lists the generation steps and quality gates; section 7 lists engine inputs | Gives the "what"; this document gives the "how" |

Three gaps block everything else and are called out again in section 15:
**job sector is not collected, mistakes have no category, and reading is not assessed.**

---

## 2. Decisions

| # | Decision | Why |
|---|---|---|
| D1 | One new service, the **Learning Engine** (FastAPI). It owns content generation and both recommenders. | The recommenders rank the content bank, so they belong beside it. One service, not three. |
| D2 | The engine owns **MongoDB**. Postgres stays the system of record for accounts, plans, level checks. | Content items differ in shape per activity type; documents fit. Neither service reads the other's database. |
| D3 | The mobile app talks **only to Node**. Node calls the engine over a private network. | Keeps auth, rate limits, the `{ data, meta }` envelope and guest handling in one place. |
| D4 | Node tells the engine what happened through a **BullMQ outbox** (events), not direct writes. | Engine downtime never fails a learner request; events retry. |
| D5 | Content is **generated ahead of time** into a bank, not per request. | Fast screens, known cost, every item passes quality gates before a learner sees it. |
| D6 | Both recommenders start as **scored rules**, not trained models. | Too little data per learner at launch. Rules are testable and explainable. A learned ranker can replace the scoring function later behind the same interface. |
| D7 | Recommender B runs in **shadow mode** per learner until it has enough evidence. | You asked to keep it and improve by testing: it logs what it would have shown from day one. |
| D8 | Answer keys never leave the server. The engine scores attempts. | Existing product rule. |
| D9 | Recommendations never change a learner's level. | Existing product rule: only tests change levels. |

Cost of D2: two databases to run and back up. It is acceptable because the engine's data (content, events, learner model) can be rebuilt or lost without touching accounts.

---

## 3. System context

```mermaid
flowchart LR
    App[Flutter app]

    subgraph Node["Node backend (exists)"]
        API[Express API /api/v1]
        Worker[BullMQ worker]
        PG[(Postgres)]
    end

    subgraph Engine["Learning Engine (new, FastAPI)"]
        EAPI[Internal API]
        Gen[Content pipeline workers]
        RecA[Recommender A: preferences]
        RecB[Recommender B: mistakes]
        Blend[Feed blender]
        Tagger[Mistake tagger]
        Mongo[(MongoDB)]
    end

    Redis[(Redis)]
    Gemini[[Gemini: text, TTS, audio in]]
    Files[(Audio storage)]

    App -->|HTTPS| API
    API --> PG
    API -->|GET feed, POST attempts| EAPI
    API -->|enqueue events| Redis
    Worker -->|deliver events| EAPI
    EAPI --> Blend
    Blend --> RecA
    Blend --> RecB
    EAPI --> Tagger
    RecA --> Mongo
    RecB --> Mongo
    Tagger --> Mongo
    Gen --> Mongo
    Gen --> Gemini
    Gen --> Files
    Tagger --> Gemini
    EAPI --> Redis
    Gen --> Redis
```

### 3.1 Engine layout

```
engine/
  app/
    main.py                  FastAPI app, health, service-token auth
    config.py                settings (pydantic-settings), mirrors .env.example
    api/
      events.py              POST /internal/v1/events
      feed.py                GET  /internal/v1/feed/{learner_id}
      activities.py          GET activity, POST attempt
      learners.py            POST merge, DELETE learner
      content_admin.py       coverage, requests, retire
    content/
      taxonomy.py            skills, activity types, sectors, bands, error tags
      planner.py             finds gaps in the bank, creates generation requests
      specs.py               builds the generation spec for one request
      prompts/               versioned prompt files, one per activity type
      generator.py           calls Gemini with a JSON schema
      validators.py          schema, answer, level, duplicate, safety checks
      judge.py               second-pass LLM review
      audio.py               TTS for listening items
      publish.py             state changes, versioning
    learner/
      events.py              validates and stores events
      tagger.py              gives each mistake an error tag
      model.py               updates interest and mistake profiles
      review.py              spaced-repetition schedule
    recommend/
      candidates.py          fetches items the learner may see
      interest.py            Recommender A scoring
      mistakes.py            Recommender B scoring and activation gate
      blend.py               mixes both into one feed
      explain.py             the one-line reason on each card
    scoring/
      objective.py           multiple choice, gap fill, ordering
      rubric.py              writing and speaking, by LLM rubric
    workers/
      queue.py               job queue on the existing Redis (arq)
      jobs.py                generate, validate, tts, nightly planner, nightly feeds
    db/
      mongo.py               motor client, index creation
  tests/
```

---

## 4. Taxonomy (the shared vocabulary)

Everything below is keyed by these lists. They live in `content/taxonomy.py`; Node gets them from `GET /internal/v1/taxonomy` so the two never drift.

### 4.1 Skills and activity types

| Skill | Activity type | What the learner does | Scored by |
|---|---|---|---|
| Listening | `listen_mcq` | Hears a work audio clip, answers 3 to 5 questions | Key |
| Listening | `listen_gap` | Fills missing words in the transcript | Key |
| Listening | `listen_note` | Writes the key points heard (who, what, when) | Rubric |
| Reading | `read_mcq` | Reads an email, report or notice, answers questions | Key |
| Reading | `read_scan` | Finds specific facts under time | Key |
| Reading | `read_tone` | Picks the writer's intent or tone | Key |
| Writing | `write_reply` | Replies to a work message | Rubric |
| Writing | `write_fix` | Corrects a text with planted errors | Key |
| Writing | `write_rephrase` | Rewrites a sentence in a given tone | Rubric |
| Speaking | `speak_roleplay` | Takes a turn in a work dialogue | Rubric |
| Speaking | `speak_repeat` | Says a model sentence (rhythm, stress) | Rubric |
| Speaking | `speak_update` | Gives a 30 to 60 second update on a prompt | Rubric |

`write_fix` is the main carrier for Recommender B: its planted errors are tagged, so one item can target one error tag exactly.

### 4.2 Context axes

- **Sector** (new, to collect at onboarding): `tech`, `finance`, `healthcare`, `garments_manufacturing`, `customer_support`, `sales_marketing`, `education`, `hospitality`, `logistics`, `government_ngo`, `general`.
- **Role level**: `entry`, `mid`, `lead`, `executive`.
- **Situation**: the six in `situations.ts` (`meeting`, `interview`, `client_email`, `presentation`, `phone_call`, `small_talk`) plus `status_update`, `negotiation`, `feedback`, `complaint`, `report`, `onboarding`.
- **Topic**: the interest list the app already shows (Business, Technology, Travel, ...).
- **Band**: `A1`, `A2`, `B1`, `B2`, `C1`. Internal only, mapped from the app's level score. Never shown as an official CEFR result.

### 4.3 Error taxonomy (for mistakes)

Two levels: `category.tag`. About 40 tags at launch; the list is versioned.

| Category | Example tags |
|---|---|
| `grammar` | `tense_past`, `tense_perfect`, `articles`, `prepositions`, `subject_verb`, `plurals`, `word_order`, `conditionals`, `modals`, `passive` |
| `vocabulary` | `word_choice`, `collocation`, `false_friend_bn`, `phrasal_verb`, `sector_term` |
| `register` | `too_informal`, `too_direct`, `too_wordy`, `missing_politeness`, `hedging` |
| `structure` | `email_opening`, `email_closing`, `paragraphing`, `linking_words`, `unclear_request` |
| `mechanics` | `spelling`, `punctuation`, `capitalisation` |
| `pronunciation` | `word_stress`, `final_consonant`, `v_w_b`, `th_sound`, `intonation` |
| `fluency` | `long_pause`, `filler`, `incomplete_sentence` |
| `comprehension` | `missed_detail`, `missed_number`, `missed_intent`, `inference` |

`false_friend_bn` and the pronunciation tags exist because learners come from Bangla; more are added when other languages open.

---

## 5. Data model (MongoDB)

```mermaid
erDiagram
    GENERATION_REQUESTS ||--o{ CONTENT_ITEMS : produces
    CONTENT_ITEMS ||--o{ ATTEMPTS : "is attempted in"
    LEARNERS ||--o{ ATTEMPTS : makes
    LEARNERS ||--o{ MISTAKES : makes
    ATTEMPTS ||--o{ MISTAKES : yields
    LEARNERS ||--|| LEARNER_MODELS : has
    LEARNERS ||--o{ REVIEW_CARDS : has
    LEARNERS ||--o{ FEEDS : gets
    FEEDS ||--o{ IMPRESSIONS : logs
```

### 5.1 `content_items`

```json
{
  "_id": "ci_01JG...",
  "version": 1,
  "status": "published",
  "skill": "writing",
  "type": "write_fix",
  "band": "B1",
  "sectors": ["tech", "general"],
  "role_levels": ["entry", "mid"],
  "situation": "status_update",
  "topics": ["Technology"],
  "targets": ["grammar.tense_past", "grammar.articles"],
  "minutes": 4,
  "title": "Fix the sprint update",
  "body": { "text": "Yesterday we deploy a new build ...", "audio_url": null, "questions": [] },
  "key": { "corrections": [{ "span": [13, 19], "answer": "deployed", "tag": "grammar.tense_past" }] },
  "rubric": null,
  "explain": { "en": "...", "bn": "..." },
  "fingerprint": "simhash:9f3a...",
  "provenance": { "request_id": "gr_...", "model": "<GEMINI_MODEL>", "prompt": "write_fix@3", "judge_score": 0.91 },
  "stats": { "shown": 0, "started": 0, "completed": 0, "avg_score": null, "reports": 0 },
  "created_at": "...", "published_at": "..."
}
```

`key` and `rubric` are never returned by any endpoint Node forwards to the app.

Indexes:
- `{ status, skill, band, sectors, situation }` for candidate fetch.
- `{ status, targets, band }` for Recommender B.
- `{ fingerprint }` unique within `{ type, band }`, for duplicates.

### 5.2 `generation_requests`

One row per item wanted. `cell` is the coverage key.

```json
{
  "_id": "gr_...",
  "cell": "writing|write_fix|B1|tech|status_update",
  "targets": ["grammar.tense_past"],
  "reason": "coverage_gap",
  "state": "validating",
  "attempts": 1,
  "last_error": null,
  "item_id": null,
  "idempotency_key": "coverage_gap:2026-12-25:writing|write_fix|B1|tech|status_update:0"
}
```

`reason` is one of `coverage_gap`, `mistake_demand`, `interest_demand`, `replacement`.

### 5.3 `learners`

A copy of what the engine needs, fed by events. Keyed by the Node user id (guests included).

```json
{
  "_id": "<user uuid>",
  "is_guest": false,
  "band": { "listening": "B1", "reading": "B1", "speaking": "A2", "writing": "B1" },
  "sector": "tech", "role_level": "mid",
  "interests": ["Technology", "Travel"],
  "minutes_per_day": 15,
  "explanation_language": "bn"
}
```

### 5.4 `events` (append only, 180-day TTL)

```json
{ "_id": "<event id from Node>", "learner_id": "...", "type": "attempt.completed",
  "at": "...", "payload": { } }
```

`_id` is the Node-side event id, so a retried delivery is a no-op.

### 5.5 `attempts`

```json
{ "_id": "at_...", "learner_id": "...", "item_id": "ci_...", "feed_id": "fd_...",
  "response": { }, "score": 0.6, "seconds": 210, "status": "scored", "at": "..." }
```

### 5.6 `mistakes`

The engine's tagged copy. Node's `learner_mistakes` table stays as the learner-facing "Review mistakes" list.

```json
{ "_id": "mk_...", "learner_id": "...", "source": "polish",
  "skill": "writing", "before": "I am agree with you", "after": "I agree with you",
  "why": "Agree is a verb; it does not need 'am'.",
  "tag": "grammar.subject_verb", "tag_confidence": 0.86, "severity": 2,
  "tagger": "rules@1+llm@2", "attempt_id": null, "at": "..." }
```

### 5.7 `learner_models`

One document per learner, updated on every event. This is what the recommenders read.

```json
{
  "_id": "<learner id>",
  "interest": {
    "sector": { "tech": 1.0, "general": 0.4 },
    "situation": { "status_update": 0.7, "client_email": 0.5 },
    "topic": { "Technology": 1.0, "Travel": 0.6 },
    "type": { "write_fix": 0.5, "speak_roleplay": 0.2 }
  },
  "weakness": {
    "grammar.tense_past": { "w": 3.4, "n": 6, "days": 4, "last": "...", "fixed": 1 },
    "register.too_direct": { "w": 1.1, "n": 2, "days": 2, "last": "...", "fixed": 0 }
  },
  "mistake_rec": { "state": "shadow", "since": "..." },
  "skill_minutes_7d": { "listening": 12, "reading": 4, "speaking": 0, "writing": 18 },
  "seen": { "ci_...": "2026-12-20" }
}
```

### 5.8 `review_cards`, `feeds`, `impressions`

- `review_cards`: `{ learner_id, tag, box (1..5), due, lapses }`: one per weak tag.
- `feeds`: `{ _id, learner_id, day, surface, slots: [{ item_id, source: "interest"|"mistake"|"balance", score, reason }], model_versions }`.
- `impressions`: `{ feed_id, item_id, slot, shown_at, started_at, completed_at, dismissed, shadow }`. Shadow rows are what Recommender B would have shown.

---

## 6. Content generation pipeline

### 6.1 Flow

```mermaid
flowchart TD
    A[Nightly planner] --> B[Coverage matrix: count published items per cell]
    D1[Mistake demand: weak tags with few items] --> C
    D2[Interest demand: popular sector and situation cells running low] --> C
    B --> C[Create generation requests, capped by daily budget]
    C --> E[Build spec: cell + targets + band rules + sector brief]
    E --> F[Generate with Gemini, JSON schema enforced]
    F --> G{Schema and limits ok?}
    G -->|no| R[Retry up to 2 times, then fail]
    G -->|yes| H[Deterministic checks]
    H --> I[Duplicate check]
    I --> J[Judge pass: second LLM call]
    J --> K{Judge score}
    K -->|0.8 or more| L{Has audio?}
    K -->|0.6 to 0.8| M[Regenerate with the judge's notes, once]
    K -->|under 0.6| R
    M --> F
    L -->|yes| N[TTS, check length, store file]
    L -->|no| P[Publish]
    N --> P
    P --> Q[Live monitor: learner stats can retire an item]
```

### 6.2 Request state machine

```mermaid
stateDiagram-v2
    [*] --> queued
    queued --> generating
    generating --> validating
    generating --> failed: 3 attempts
    validating --> judging
    validating --> generating: schema or check failed
    judging --> rendering_audio: listening item
    judging --> published: text item
    judging --> generating: judge asked for a rewrite
    judging --> failed
    rendering_audio --> published
    rendering_audio --> failed
    published --> retired: bad live stats or report
    failed --> [*]
    retired --> [*]
```

Every job re-reads the request's state before writing, so a retried job does nothing twice (same rule as `build-plan.job.ts`).

### 6.3 Planner

Runs nightly, then tops up during the day when demand appears.

1. **Coverage.** A cell is `skill | type | band | sector | situation`. Target depth per cell: 8 items for `general`, 5 for a named sector, 0 for combinations marked nonsensical in the taxonomy. Missing items become `coverage_gap` requests.
2. **Mistake demand.** For each error tag, `active learners weak on it` divided by `published items targeting it at their band`. Above 20 learners per item, request more.
3. **Interest demand.** Cells where more than 30% of eligible learners have already seen every item.
4. **Budget.** Requests are ordered by learners affected and cut at `CONTENT_DAILY_ITEM_BUDGET`. Listening items count triple (TTS cost).

Launch seeding is the same planner run with a larger budget, sector `general` and `tech` first, bands A2 to B2 first (where the learners are).

### 6.4 Spec and prompt

The spec is the blueprint's section 9.2 list made concrete:

```json
{
  "type": "write_fix", "skill": "writing", "band": "B1",
  "sector": "tech", "role_level": "mid", "situation": "status_update",
  "targets": ["grammar.tense_past"],
  "band_rules": { "max_sentence_words": 18, "vocab": "top 3000 words plus sector terms", "text_words": [60, 90] },
  "sector_brief": "Software teams: sprints, releases, bugs, stand-ups, client demos.",
  "locale": "International English; workplace in Bangladesh or a global company",
  "explain_languages": ["en", "bn"],
  "avoid_titles": ["Fix the sprint update", "..."],
  "prompt_version": "write_fix@3"
}
```

Rules for prompts:
- One prompt file per activity type, versioned (`write_fix@3`). A changed prompt is a new version; items record which version made them.
- The system prompt carries the tutor persona: an experienced Professional English tutor writing for working adults. It is fixed text; nothing from a learner is ever put in a generation prompt.
- Output is held to a JSON schema and checked again with pydantic, as the Node code does with zod.
- `avoid_titles` lists items already in the cell, to push variety.

### 6.5 Quality gates

| Gate | How | Fails when |
|---|---|---|
| Schema | pydantic model per type | Missing or extra fields, wrong lengths |
| Answer integrity | Code | MCQ has not exactly one key; a correction span doesn't match the text; a gap answer is not in the transcript |
| Target coverage | Code | A requested error tag has no planted error |
| Level fit | Code: sentence length, word-frequency list | Outside the band's rules |
| Bangla present | Code: Bangla script check (as `practice-ai.ts` does) | `explain.bn` is not Bangla |
| Duplicate | SimHash of normalised text, compared inside `{ type, band }` | Hamming distance under 6 |
| Solvability | Judge LLM answers the item **without** the key | Its answer differs from the key |
| Judge review | Judge LLM scores naturalness, workplace realism, level, bias and safety, 0 to 1 | Score under 0.8 |
| Audio | Duration within range; file non-empty | TTS failed or too long |

The solvability gate is the important one: if a second model can't reach the stored answer from the item alone, the item is ambiguous.

"Fully automated" means no human sits in the publish path. Humans still get a weekly sample (see 12.3) and a kill switch per prompt version.

### 6.6 Live monitoring

After publish, learner data is the final judge. An item is retired automatically when, after 30 attempts:
- average score is under 0.25 or over 0.97 (broken or trivial), or
- more than 5% of attempts end in a learner report, or
- completion rate is under half its cell's median.

A retired item raises a `replacement` request.

### 6.7 Cost controls

- Daily item budget and a hard monthly token ceiling in config.
- One generation call returns one item; no long multi-item calls that fail as a whole.
- TTS only after the text has passed every gate.
- The judge uses the cheapest model that passes the calibration set (section 12.3).

---

## 7. Events from Node

Node adds one queue, `engine-events`. A service call enqueues; the worker POSTs batches to the engine.

| Event | Sent when | Payload |
|---|---|---|
| `learner.upserted` | Profile, preferences or level changes | sector, role level, interests, minutes, bands, language |
| `learner.merged` | A guest signs in | `from_id`, `to_id` |
| `learner.deleted` | Account deleted | id |
| `mistake.recorded` | `recordMistakes()` runs (polish today, lessons later) | source, before, after, why |
| `feed.shown` | The app displays a feed | feed id, item ids |
| `item.dismissed` / `item.saved` | Learner taps "not for me" or saves | item id |

Attempts are not events: they go through the engine synchronously because the learner is waiting for a score.

Delivery is at-least-once; the engine dedupes on event id.

---

## 8. Mistake pipeline

```mermaid
flowchart LR
    S1[Polish changes] --> N[Normalise]
    S2[write_fix and MCQ misses: tag known from the item] --> U
    S3[Writing and speaking rubric feedback] --> N
    S4[Level-check misses] --> N
    N --> T1[Rule tagger: patterns for common cases]
    T1 -->|confident| U[Store tagged mistake]
    T1 -->|unsure| T2[LLM tagger: picks one tag from the list]
    T2 -->|confidence 0.6 or more| U
    T2 -->|lower| X[Stored as untagged, not used for ranking]
    U --> W[Update weakness weights]
    W --> V[Create or move review card]
```

- **Tagging.** The LLM tagger gets `before`, `after`, `why` and the tag list, and must return one tag from the list plus a confidence. Learner text is fenced as data. Mistakes from keyed items skip tagging: the item already knows the tag.
- **Severity.** 1 for mechanics, 2 for grammar and vocabulary, 3 when the meaning or politeness is damaged.
- **Backfill.** A one-off job sends existing `learner_mistakes` rows through as `mistake.recorded` events.

### 8.1 Weakness weight

For learner `u` and tag `t`, recomputed on each event:

```
w(u,t) = Σ over mistakes m with tag t of  severity(m) · confidence(m) · 0.5^(age_days(m) / 14)
         −  0.5 · Σ over correct uses c of 0.5^(age_days(c) / 14)
w(u,t) = max(0, w(u,t))
```

A 14-day half-life means a mistake from a month ago counts a quarter. A "correct use" is a passed item that targets the tag.

### 8.2 Spaced review

Each weak tag has a card in a five-box schedule: due after 1, 3, 7, 14, 30 days. Passing a targeted item moves the card up a box; a new mistake with that tag sends it back to box 1. A card that clears box 5 is closed and the tag stops being recommended until it reappears.

---

## 9. Recommender A: preferences

Answers: "of the items at this learner's level, which fit their job and interests?"

### 9.1 Candidates

Published items where `band` is the learner's band for that skill or one above, not seen in the last 30 days, not dismissed, and `sectors` contains the learner's sector or `general`.

### 9.2 Score

```
scoreA = 0.30 · sector_fit
       + 0.20 · situation_affinity
       + 0.20 · topic_affinity
       + 0.10 · type_affinity
       + 0.10 · level_fit
       + 0.10 · quality
```

| Term | Value |
|---|---|
| `sector_fit` | 1.0 exact sector, 0.5 `general`, plus 0.1 if role level matches |
| `situation_affinity`, `topic_affinity`, `type_affinity` | Read from `learner_models.interest`, 0 to 1 |
| `level_fit` | 1.0 at band, 0.7 one above |
| `quality` | Judge score until 30 attempts, then completion rate against the cell median |

### 9.3 How affinity is learned

Explicit choices set the starting value; behaviour moves it.

- Start: chosen sector and interests = 1.0; everything else = 0.3. Situations get a prior from the sector (for example `customer_support` starts high on `phone_call` and `complaint`).
- Update after each interaction, for every attribute of the item: `a ← a + 0.15 · (signal − a)`

| Interaction | `signal` |
|---|---|
| Saved | 1.0 |
| Completed | 0.8 |
| Started, not finished | 0.4 |
| Shown twice, never opened | 0.1 |
| Dismissed | 0.0 |

- Explicit choices never drop below 0.5, so three skipped items don't erase what the learner told us.

### 9.4 Cold start

A new learner or guest has only sector, interests and band. The formula still works: affinities are at their starting values and `quality` separates the candidates. No sector yet: treat as `general`.

### 9.5 Exploration

One slot in five is filled from outside the top results (a random item from the next 20), so new items get shown and affinities can change.

---

## 10. Recommender B: mistakes

Answers: "which items make this learner practise what they keep getting wrong?"

### 10.1 Activation gate

Per learner. State lives in `learner_models.mistake_rec.state`.

```mermaid
stateDiagram-v2
    [*] --> collecting
    collecting --> shadow: first tagged mistake
    shadow --> active: 8 tagged mistakes, on 3 different days, one tag seen 3 times
    active --> shadow: no tagged mistake and no open card for 30 days
```

- `collecting`: nothing to rank.
- `shadow`: B runs and its picks are logged to `impressions` with `shadow: true`, but the feed is filled by A. This is the data used to tune B before learners see it.
- `active`: B's picks enter the feed.

The thresholds are config values; expect to change them after the first weeks of shadow data.

### 10.2 Score

Candidates: published items at the learner's band whose `targets` include one of the learner's top five weak tags.

```
scoreB = Σ over tags t the item targets of  ŵ(u,t) · due(u,t)
         × level_fit × quality × variety
```

| Term | Value |
|---|---|
| `ŵ(u,t)` | `w(u,t)` divided by the learner's largest weight, so 0 to 1 |
| `due(u,t)` | 1.5 if the review card is due or overdue, 1.0 if no card yet, 0.3 if not due |
| `variety` | 0.5 if the last B item shown had the same activity type |

### 10.3 Limits

- At most two items per tag per day: practice, not punishment.
- The card says why, quoting the learner: `You wrote "I am agree": practise verbs without "am"`. The quote comes from the learner's own mistake record and is shown only to them.
- If the bank has no item for a weak tag at the learner's band, a `mistake_demand` request is raised and the slot goes to A.

---

## 11. Feed blender

One feed per learner per day per surface (`home`, `path`).

1. **Size.** Slots = items that fit `minutes_per_day` (about one per 4 minutes, minimum 3, maximum 8).
2. **Split.** B's share is 0 unless `active`. When active: 40%, rising to 60% when three or more review cards are due.
3. **Fill.** Take B's top items for its share, then A's top items for the rest, skipping repeats.
4. **Balance.** If a skill has had under 10% of the last seven days' minutes, swap the lowest-scored slot for A's best item in that skill. All four skills appear every week.
5. **Order.** A short easy item first, the hardest in the middle, a speaking or review item last.
6. **Reasons.** `explain.py` writes one plain line per slot from the highest-scoring term.
7. **Fallback.** No engine, or an empty feed: Node serves today's rule-based cards from `recommendation-rules.ts`. That code stays.

Feeds are built by the nightly job and stored in `feeds`, cached in Redis until the end of the learner's day. An attempt or a new mistake marks the feed stale; it is rebuilt on the next request, keeping completed slots.

---

## 12. Scoring, quality and measurement

### 12.1 Scoring attempts

- **Keyed types**: compared to `key` in code. Returns score, the right answers and the explanation, only after the attempt is submitted.
- **Writing**: Gemini with the item's rubric (task done, clarity, tone, accuracy) returns a score per criterion plus up to 6 corrections in the same `before / after / why` shape Polish uses. Corrections flow into the mistake pipeline.
- **Speaking**: audio goes to Gemini for a transcript and delivery notes, then the same rubric step. Audio is deleted after scoring unless the learner opted in to keep it.
- A failed LLM call returns a clean 503 from Node, as Polish does today. Keyed types never depend on Gemini.

These scores are practice feedback. They do not change the learner's level.

### 12.2 Metrics

| Layer | Metric |
|---|---|
| Content | Pass rate per gate and per prompt version; cost per published item; retire rate |
| Recommender A | Start rate and completion rate per slot, against the rule-based fallback |
| Recommender B | Repeat-mistake rate: share of a learner's mistakes on a tag in the 14 days after B served it, against the 14 days before |
| Learner | Minutes per active day; day-7 and day-28 retention; skill balance |
| System | Feed p95 latency (target under 150 ms from cache, 600 ms rebuilt); event lag |

### 12.3 Testing the recommenders

- **Shadow logs** give "what B would have shown" against "what the learner then got wrong", before B is switched on.
- **Holdout**: 10% of learners keep the rule-based home cards for comparison.
- **Weights** in sections 9.2 and 10.2 are config, versioned as `model_versions` on every feed, so a change can be compared across cohorts.
- **Judge calibration**: 100 items hand-marked by a tutor once; the judge prompt must agree on at least 90% before any prompt version goes live. A sample of 20 published items is hand-checked each week.

---

## 13. API contracts

### 13.1 Engine (internal, Node only)

Auth: `Authorization: Bearer <ENGINE_SERVICE_TOKEN>`, private network. Errors use the same `{ error: { code, message } }` shape as Node.

| Method | Path | Purpose |
|---|---|---|
| POST | `/internal/v1/events` | Batch of up to 100 events; returns accepted ids |
| GET | `/internal/v1/feed/{learner_id}?surface=home` | Today's feed, built if missing |
| GET | `/internal/v1/activities/{item_id}?learner_id=` | Item body without `key` or `rubric` |
| POST | `/internal/v1/activities/{item_id}/attempts` | Scores an attempt; returns score, feedback, corrections |
| POST | `/internal/v1/learners/merge` | Moves a guest's model, attempts and mistakes to the account |
| DELETE | `/internal/v1/learners/{learner_id}` | Removes all learner data |
| GET | `/internal/v1/taxonomy` | Sectors, situations, types, error tags, with version |
| GET | `/internal/v1/content/coverage` | Items per cell, for monitoring |
| POST | `/internal/v1/content/items/{item_id}/retire` | Manual kill switch |

Feed response:

```json
{
  "feed_id": "fd_...",
  "day": "2026-12-25",
  "slots": [
    { "item_id": "ci_...", "skill": "writing", "type": "write_fix", "title": "Fix the sprint update",
      "minutes": 4, "source": "mistake", "reason": "You wrote \"we deploy yesterday\": practise past forms" },
    { "item_id": "ci_...", "skill": "listening", "type": "listen_mcq", "title": "A client call about a delay",
      "minutes": 5, "source": "interest", "reason": "Picked for software teams" }
  ]
}
```

### 13.2 Node (public, proposed)

| Method | Path | Notes |
|---|---|---|
| GET | `/api/v1/feed` | Wraps the engine feed in `{ data, meta }`; falls back to rule cards |
| GET | `/api/v1/activities/:id` | View strips anything not listed explicitly |
| POST | `/api/v1/activities/:id/attempts` | Rate limited like Polish; multipart for speaking audio |
| POST | `/api/v1/feed/:feedId/items/:itemId/feedback` | `saved` or `dismissed` |
| PATCH | `/api/v1/profile/preferences` | Gains `sector` and `roleLevel` |

Each new response needs the four usual updates: `backend/src/views/`, the Dart `fromJson`, the fake in `mobile/test/support/`, and `backend/README.md`.

---

## 14. Main flows

### 14.1 Learner opens home

```mermaid
sequenceDiagram
    participant App
    participant Node
    participant Engine
    participant Redis
    participant Mongo
    App->>Node: GET /api/v1/feed
    Node->>Engine: GET /internal/v1/feed/{id}
    Engine->>Redis: cached feed?
    alt hit and not stale
        Redis-->>Engine: feed
    else miss or stale
        Engine->>Mongo: learner model + candidates
        Engine->>Engine: score A, score B, blend
        Engine->>Mongo: store feed, shadow impressions
        Engine->>Redis: cache
    end
    Engine-->>Node: feed
    Node-->>App: { data, meta }
    Note over Node,App: Engine down or slow (over 800 ms): rule-based cards instead
```

### 14.2 Learner submits a writing task

```mermaid
sequenceDiagram
    participant App
    participant Node
    participant Engine
    participant Gemini
    participant Mongo
    App->>Node: POST /activities/:id/attempts
    Node->>Engine: POST /internal/v1/activities/{id}/attempts
    Engine->>Mongo: load item with rubric
    Engine->>Gemini: score against rubric (learner text as data)
    Gemini-->>Engine: scores + corrections
    Engine->>Mongo: store attempt
    Engine-->>Node: score, feedback, corrections
    Node-->>App: result
    Engine->>Engine: background: tag corrections
    Engine->>Mongo: mistakes, weakness weights, review cards
    Engine->>Mongo: mark feed stale
```

---

## 15. What must change outside the engine

| Change | Where | Why |
|---|---|---|
| Collect **sector** and **role level** | Onboarding customise step, `learning_preferences`, profile API, Dart model | Recommender A's strongest signal does not exist yet |
| Add a **reading** section to the level check, or seed the reading band from grammar | Assessment items and scoring | Reading has no starting level |
| `engine-events` queue and delivery job | `config/queues.ts`, `workers/jobs/` | Section 7 |
| Send `mistake.recorded` from `recordMistakes()` | `resource.service.ts` | Feeds the tagger |
| Send `learner.merged` in the guest-to-account move | `auth.service.ts` | Guest practice must follow the account |
| `ENGINE_URL`, `ENGINE_SERVICE_TOKEN`, `ENGINE_TIMEOUT_MS` | `config/env.ts` and `.env.example` | New settings go in both |
| Engine and MongoDB containers | `backend/docker-compose.yml` | Local run |

Plan lessons (`plan_activities`) can later point at a `content_items` id, so a lesson title opens a real activity. That link is outside this design.

---

## 16. Reliability, security, privacy

- **Engine down**: feeds fall back to rules; attempts return 503; events wait in the queue. No learner request fails because of the engine except starting a new activity.
- **Gemini down**: generation pauses and retries later; the published bank keeps serving. Rubric scoring returns 503; keyed items still work.
- **Idempotency**: events by id; generation requests by `idempotency_key`; attempts by a client-supplied attempt id.
- **Prompt injection**: learner text appears only in scoring and tagging prompts, fenced as data, and the output is schema-checked. Generation prompts contain no learner text.
- **Privacy**: the engine stores the user id but no phone number or name. Deleting an account removes the learner's documents; `events` expire after 180 days. Speaking audio is deleted after scoring by default.
- **Answer keys**: enforced in the engine's response models (no `key` field exists on them) and again in Node's views.
- **Memory**: the engine runs no local ML model. Scoring is arithmetic over at most a few hundred candidates, so it runs comfortably on a small VPS.

---

## 17. Rollout

| Phase | Ships | Done when |
|---|---|---|
| 0. Foundations | Taxonomy, sector and role in onboarding, engine skeleton, Mongo, events queue, mistake tagger with backfill | Existing mistakes are tagged; tagger agrees with a hand-marked sample of 200 on 85% |
| 1. Content bank | Pipeline for reading and writing types, quality gates, judge calibration | 1,500 published items across `general` and `tech`, A2 to B2; weekly sample passes |
| 2. Recommender A | Feed API, blender, fallback, activity player and scoring in the app | Completion rate beats the rule-based holdout |
| 3. Listening and speaking | TTS items, audio scoring | All four skills in every weekly feed |
| 4. Recommender B live | Gate flips learners from shadow to active | Repeat-mistake rate drops for served tags; no drop in completion |
| 5. Learned ranking | Replace the fixed weights with a model trained on impressions | Only if phases 2 and 4 plateau and there are enough impressions to train on |

Phase 0 comes first because both recommenders are only as good as their inputs: sector for A, error tags for B.

---

## 18. Open questions

1. **Sector list.** Is the list in 4.2 right for the first learners, and should a learner be able to pick more than one?
2. **Reading level.** Add reading items to the level check now, or start reading at the grammar band and let practice data correct it?
3. **Where MongoDB runs.** Atlas or the VPS beside Postgres? It changes backup and cost, not the design.
4. **Speaking audio.** Keep recordings for the learner to replay, or always delete after scoring?
5. **Budget.** The daily item budget and monthly ceiling need real numbers before phase 1.
6. **Human sample.** Who does the weekly 20-item check and the one-off judge calibration?
