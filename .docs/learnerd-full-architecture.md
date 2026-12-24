# LearNerd --- Full Product, UX, and Technical Architecture

**Document type:** Product architecture and implementation blueprint\
**Platform:** Android and iOS, mobile-first\
**Product:** LearNerd\
**Experience:** Gamified, premium, adaptive English-learning platform\
**Learning modes:** Everyday English, Academic English, Professional
English, IELTS\
**Assessment:** Adaptive diagnostic assessment (the level check)\
**Sign-in:** SSO (Google, Apple) or phone number with a one-time code; no
email or password\
**Mascot:** Sora, a mint droplet with a blue knitted scarf and a floating
gold star\
**Active mode:** One learning mode at a time, chosen before the level
check and switchable later\
**Core principle:** No fixed syllabus. Each learner receives a
dynamically generated learning journey that changes as evidence of
learning accumulates.

------------------------------------------------------------------------

## 1. Executive summary

LearNerd is an adaptive English-learning application that combines a
gamified mobile experience with an evidence-driven learning engine. A
learner picks one learning mode, completes an adaptive diagnostic
assessment for that mode, receives an initial proficiency profile, and
follows a day-by-day learning path generated for their needs and
available time.

The platform must not be implemented as four separate courses. It should
use:

1.  One learner profile and skill model.
2.  One shared adaptive learning engine.
3.  Four learning contexts with different objectives and content rules.
4.  A structured content and assessment system.
5.  A weekly recalibration process.
6.  A gamification layer that rewards engagement without confusing XP
    with proficiency.

### Product outcomes

-   Help learners identify their current English abilities.
-   Recommend what to practise next.
-   Generate relevant daily learning activities.
-   Measure progress across six skill areas.
-   Adapt difficulty and learning priorities using performance evidence.
-   Support different English goals without forcing a fixed syllabus.
-   Make consistent practice enjoyable and motivating.

### Non-goals for the first release

-   Replacing a certified IELTS examination or official score report.
-   Claiming that AI-generated proficiency estimates are official CEFR
    or IELTS certifications.
-   Guaranteeing a specific learning outcome or exam band.
-   Building a social network as large as a standalone social product.
-   Generating unreviewed educational content directly into production
    without validation.

------------------------------------------------------------------------

## 2. Product principles and domain model

### 2.1 Learning modes

  -----------------------------------------------------------------------
  Mode                    Primary outcome         Example content
  ----------------------- ----------------------- -----------------------
  Everyday English        Communicate naturally   Dialogues, travel,
                          in daily situations     shopping, listening,
                                                  pronunciation

  Academic English        Understand and produce  Reading, academic
                          academic communication  vocabulary, summaries,
                                                  essays, presentations

  Professional English    Communicate effectively Meetings, interviews,
                          at work                 emails, presentations,
                                                  negotiation

  IELTS                   Prepare for IELTS       Listening, Reading,
                          Academic or General     Writing Task 1/2,
                          Training                Speaking Parts 1/2/3,
                                                  mock tests
  -----------------------------------------------------------------------

**One active mode at a time.** The learner picks a mode during
onboarding, before the level check, so the check and the first plan are
built for that mode. The whole app then works in that mode: Home, the
learning path, lessons, tests and progress show only the active mode.
Home never lists all four modes side by side.

The learner can switch mode later from Profile → Learning mode (or
Settings). Switching:

-   Keeps the previous mode's level, path, history and progress, so
    switching back resumes where they left off.
-   Starts a level check for the new mode if it has never been assessed.
-   Does not change XP, streak or achievements, which belong to the
    learner, not the mode.

Mode is a learning context on one learner profile, not a separate
account. The shared skill model below is stored per mode, because a
learner can be B1 in Professional English and A2 in Academic English.

### 2.2 Shared skill model

The platform tracks these skills:

-   Grammar
-   Vocabulary
-   Reading
-   Listening
-   Writing
-   Speaking

Each skill can contain subskills and competencies. For example:

-   Grammar → tense usage, articles, prepositions, clause structure.
-   Vocabulary → word meaning, collocations, word families, contextual
    usage.
-   Reading → main idea, inference, detail retrieval, author purpose.
-   Listening → gist, detail, speaker intent, connected speech.
-   Writing → organization, grammar, lexical range, task response.
-   Speaking → fluency, coherence, pronunciation, lexical resource,
    grammatical range.

### 2.3 Separate measurement systems

Never treat the following as interchangeable:

  -----------------------------------------------------------------------
  Measurement                         What it means
  ----------------------------------- -----------------------------------
  XP                                  Engagement reward

  Game level                          Gamification progression

  Activity accuracy                   Performance on a particular
                                      activity

  Skill mastery                       Evidence of competence in a skill
                                      or subskill

  CEFR estimate                       Estimated language proficiency with
                                      confidence

  IELTS estimate                      Estimated IELTS performance for a
                                      specific skill or overall band

  Retention                           Evidence that knowledge remains
                                      available after time has passed
  -----------------------------------------------------------------------

A learner can earn XP without a measurable proficiency increase.
Likewise, a learner may improve substantially without completing many
gamified activities.

------------------------------------------------------------------------

## 3. High-level system architecture

``` mermaid
flowchart TB
    Mobile[React Native Mobile App]
    API[API Gateway / Backend API]
    Auth[Authentication and Session]
    Profile[Learner Profile Service]
    Content[Content and Activity Service]
    Assessment[Assessment Service]
    Adaptive[Adaptive Learning Engine]
    Plan[Learning Plan Service]
    Progress[Progress and Analytics Service]
    Gamification[Gamification Service]
    AI[AI Orchestration Service]
    Media[Media and Speech Service]
    Notify[Notification Service]
    Admin[Admin and Content Operations Portal]

    Mobile --> API
    API --> Auth
    API --> Profile
    API --> Content
    API --> Assessment
    API --> Plan
    API --> Progress
    API --> Gamification
    API --> AI
    API --> Media
    API --> Notify

    Assessment --> Adaptive
    Progress --> Adaptive
    Adaptive --> Plan
    Plan --> Content
    AI --> Content
    AI --> Assessment
    Admin --> Content
    Admin --> Assessment
```

### 3.1 Recommended architecture style

Start with a **modular monolith** with clear domain boundaries,
background workers, and independently scalable AI/media workloads. Do
not begin with many microservices unless traffic, team ownership, or
deployment requirements justify them.

Benefits:

-   Faster initial delivery.
-   Simpler transactions and debugging.
-   Lower infrastructure and operational overhead.
-   Clear path to extract high-load modules later.
-   Shared types and validation contracts.

The API can be deployed as one application while modules maintain strict
interfaces. AI generation, speech processing, notifications, and
analytics can run as separate workers.

### 3.2 Logical layers

1.  **Presentation layer:** mobile screens, navigation, local state,
    accessibility.
2.  **API layer:** authentication, request validation, rate limiting,
    response contracts.
3.  **Domain layer:** users, learning modes, assessments, activities,
    plans, progress, rewards.
4.  **Intelligence layer:** question selection, proficiency estimation,
    recommendation, content generation, evaluation.
5.  **Data layer:** relational database, cache, object storage,
    analytics warehouse.
6.  **Infrastructure layer:** queues, scheduled jobs, observability,
    deployment, secrets.

------------------------------------------------------------------------

## 4. Recommended technology stack

These are recommended defaults, not mandatory choices.

### 4.1 Mobile application

  -----------------------------------------------------------------------
  Concern                             Recommended technology
  ----------------------------------- -----------------------------------
  Framework                           React Native with Expo

  Language                            TypeScript

  Navigation                          Expo Router

  Server state                        TanStack Query

  Local UI state                      Zustand or React Context for small
                                      state

  Forms                               React Hook Form

  Validation                          Zod

  Styling                             NativeWind or a token-driven
                                      StyleSheet system

  Animation                           React Native Reanimated

  Gesture handling                    React Native Gesture Handler

  Audio                               Expo AV / current supported Expo
                                      audio APIs

  Secure storage                      Expo SecureStore

  Local persistence                   SQLite or MMKV, depending on needs

  Charts                              A maintained React Native chart
                                      library

  Error reporting                     Sentry

  Analytics                           PostHog or an equivalent
                                      privacy-conscious analytics
                                      platform

  Push notifications                  Expo Notifications with APNs/FCM
  -----------------------------------------------------------------------

Keep the UI component system independent from the data-fetching layer.
Screens should consume typed domain hooks rather than call arbitrary
endpoints directly.

### 4.2 Backend

  -----------------------------------------------------------------------
  Concern                             Recommended technology
  ----------------------------------- -----------------------------------
  Runtime                             Node.js

  Framework                           NestJS or Fastify with modular
                                      architecture

  Language                            TypeScript

  API                                 REST with OpenAPI; optional
                                      WebSocket for live sessions

  Database                            PostgreSQL

  ORM                                 Prisma or Drizzle

  Cache                               Redis

  Background jobs                     BullMQ or a managed queue

  Object storage                      S3-compatible storage

  Search                              PostgreSQL full-text initially;
                                      dedicated search later if justified

  Validation                          Zod or class-validator

  API documentation                   OpenAPI / Swagger

  Observability                       OpenTelemetry, structured logs,
                                      Sentry
  -----------------------------------------------------------------------

### 4.3 AI and media workloads

Use a provider-agnostic AI orchestration layer. Do not hard-code a
single model vendor into domain services.

Possible workload categories:

-   Text generation for lesson drafts.
-   Question and distractor generation.
-   Writing feedback.
-   Conversation simulation.
-   Speech transcription.
-   Pronunciation analysis.
-   Text-to-speech.
-   Content classification and safety checks.
-   Summarization of learner performance.

Use separate model configurations for low-latency user interactions and
asynchronous content generation. Cache reusable outputs when privacy and
content licensing permit.

### 4.4 Infrastructure

A practical initial deployment:

-   Managed PostgreSQL.
-   Managed Redis.
-   Object storage for audio and generated media.
-   Containerized API and worker deployments.
-   CDN for static assets.
-   Queue for asynchronous work.
-   CI/CD pipeline.
-   Staging and production environments.
-   Centralized secrets management.
-   Backups and restore drills.

Avoid coupling the architecture to a particular hosting provider.

------------------------------------------------------------------------

## 5. Application navigation and screen architecture

### 5.1 Primary navigation

Five persistent tabs:

1.  **Home:** greeting, streak, level card for the active mode, this
    week's day strip, today's lesson, a preview of tomorrow, daily goal.
2.  **Path:** the learning path for the active mode (see 5.4).
3.  **Resources:** a reference library to study at any time:
    vocabulary with meanings, grammar rules, idioms and phrases (see
    5.5).
4.  **Progress:** level, minutes per week, skill breakdown, weekly
    review, achievements.
5.  **Profile:** stats, learning plan, learning mode, achievements,
    reminders, settings.

The bottom navigation should remain consistent across the authenticated
experience. During a lesson or assessment, use a focused full-screen
experience with a clear exit or pause action. Practice, leagues and
quests are reached from Home and Progress, not from their own tabs, until
usage shows they need one.

### 5.2 Screen inventory

#### Welcome and sign-in

-   Splash (Sora droplet, wordmark, loading bar)
-   Welcome slides (3, skippable)
-   Your name
-   Choose your mode
-   Sign in: Continue with Google, Continue with Apple, or Use phone
    number
-   Phone number
-   Verify code (one-time code by SMS)

There is no registration form, email verification or password reset.

#### Level check (diagnostic assessment)

-   Level check intro
-   Grammar and words
-   Listening
-   Speaking
-   Writing
-   No exit: once started, the check must be finished (learners who
    can't take it choose "I'm a complete beginner" on the intro)
-   Sora hosts the check: a stage card opens each round, a journey bar
    shows progress, and "Not sure" lets learners skip a question
    honestly instead of guessing
-   Your level (drumroll reveal; result as a percentage, converted to a
    level for the chosen mode) → CONTINUE

#### Customise and plan (before sign-in, on the guest session)

-   1/4 Interests (feeds the recommendation engine)
-   2/4 Schedule (days per week, minutes per day)
-   3/4 Reminder time (drives daily notifications; can be turned off)
-   4/4 How you found us (skippable)
-   Summary ("Here's your summary"): the level with the four skill
    bars, then mode, focus (the two weakest skills), schedule,
    reminder, interests and how they found us, each with an icon and
    Edit → BUILD MY PLAN
-   Building your plan: a counting percentage, a progress bar, the step
    in progress, and a status checklist
-   Forecast ("Give yourself 12 weeks"): two lines, with LearNerd and
    without practice, over the level boundaries, with the first
    level-up marked, plus three outcomes written for the mode →
    SAVE MY PLAN → Sign in
-   LearNerd Plus paywall, right after sign-in: what Plus adds, plan
    cards (yearly and weekly), CONTINUE, Restore, and close or NOT NOW
    to stay on the free plan → Home
-   Your plan (week 1 at a glance) is opened later from Profile

The sign-in screens listed under "Welcome and sign-in" come **after**
the forecast; "Log in" on the name screen also opens them directly for
returning learners.

Theme is not part of onboarding; it lives in Settings.

#### Main application

-   Home (active mode only)
-   Learning path
-   Resources hub, Vocabulary, Grammar rules, Idioms and phrases (see
    5.5)
-   Switch learning mode
-   Recommendations

#### Lesson player

-   Lesson introduction
-   Multiple choice
-   Fill in the blank
-   Sentence arrangement
-   Matching
-   Listening
-   Reading
-   Speaking
-   Writing
-   AI conversation
-   Correct feedback
-   Incorrect feedback
-   Lesson completion
-   Exit confirmation

#### Practice

-   Practice hub
-   Quick quiz
-   Vocabulary bank
-   Vocabulary detail
-   Mistake review
-   Speaking arena
-   Daily challenge
-   Friends battle
-   Challenge results

#### Adaptation and analytics

-   Weekly review introduction
-   Weekly performance report
-   Skill analysis
-   Updated priorities
-   Next-week plan confirmation
-   Progress overview
-   Skill analytics
-   Mode analytics
-   Learning history
-   Assessment history
-   Milestones

#### Social and profile

-   Achievement center
-   Badge details
-   Level-up
-   Streak calendar
-   Leaderboard
-   Friends list
-   Friend profile
-   Profile overview
-   Edit profile
-   Learning goals
-   Manage modes
-   Account information

#### Settings and support

-   Settings overview
-   Notifications
-   Learning preferences
-   Language
-   Audio and speech
-   Appearance
-   Privacy and security
-   Subscription plans
-   Subscription details
-   Payment success
-   Help center
-   Report a problem
-   Delete account confirmation

### 5.3 Onboarding flow

``` mermaid
flowchart TD
    A[Splash] --> B[Welcome slides x3]
    B -->|Skip or Get started| C[Your name]
    C --> D[Choose your mode]
    D --> E[Level check intro]
    E --> F[Grammar]
    F --> G[Listening]
    G --> H[Speaking]
    H --> I[Writing]
    I --> J[Your level: drumroll, % and level for the mode]
    E -->|I'm a complete beginner| N
    J -->|Continue| N[Customise 1/4 interests]
    N --> O[2/4 schedule] --> P[3/4 reminder time] --> Q[4/4 how you found us]
    Q --> R[Summary: You're all set] -->|Build my plan| S[Building your plan]
    S --> T[Forecast: where you could be in 12 weeks]
    T -->|Save my plan| K[Sign in: Google / Apple / phone]
    K -->|Phone| L[Phone number] --> M[Verify code] --> V[LearNerd Plus paywall]
    K -->|SSO| V
    V -->|Continue, or close / Not now| U[Home]
    C -->|Already have an account? Log in| K
```

Rules:

-   Everything up to the forecast happens **before** sign-in, on an
    anonymous guest session: name, mode, level check, interests,
    schedule, reminder, how they found us, and the built plan. Signing
    in attaches the guest session and all of it to the account, then
    opens Home. Unclaimed guest sessions expire.
-   The learner sees their level and their plan before being asked to
    sign in: value first, account second. Sign-in is still required
    before Home, so XP, streaks and progress always belong to an
    account.
-   The result screen shows a percentage and the level it converts to
    for the chosen mode (CEFR for Everyday, Academic and Professional;
    an estimated band for IELTS), clearly labelled as an estimate.
-   The summary lists everything the plan is built from, each with an
    Edit link that opens that step and returns to the summary.
-   Sign-in leads to the LearNerd Plus paywall, then Home. Closing it
    keeps the learner on the free plan; it is never a dead end. Learners
    who already have Plus skip it. Prices, plan lengths and which
    features are Plus-only are still to be decided; the app shows
    placeholders and charges nothing yet. Mobile subscriptions go
    through the App Store and Google Play billing (see 10.11).
-   The paywall and the forecast use no invented social proof (ratings,
    review or user counts) until real figures exist.
-   The forecast is a motivational estimate, not a prediction. It
    starts from the level-check score and adds a weekly gain that grows
    with the square root of weekly practice minutes (relative to 75
    minutes a week) and slows near the top:
    `gain = 3.0 × sqrt(weekly_minutes / 75) × (1 − score / 105)`,
    capped at 95, over 12 weeks. The "without practice" line slides
    0.15 points a week. The first week the forecast reaches a new level
    is marked. It is labelled as an estimate and is
    replaced by the engine's own forecast once real progress data
    exists (see section 7.7).
-   "Already have an account? Log in" on the name screen skips straight
    to sign-in for returning learners, then the paywall (skipped if they
    already have Plus) and Home.

### 5.4 Learning path

The Path tab shows the active mode's journey, one week at a time. It
follows the journey rules in 7.6 and 7.7:

-   **Week 1 is a foundation week:** two skills a day, each with a
    basics lesson and a practice set, and the first test on day 7.
-   **From week 2:** each learn day covers two skills (focus skills come
    up more often), **day 3** is a short progress check and **day 7** is
    the weekly test that sets next week's levels.

What the learner sees on the path:

  Day                 State              Shown
  ------------------- ------------------ ---------------------------------
  Past days           Done               Topic, skills, result; reopen
                                         for review
  Today               Open               Topic, skills, duration, START
  Tomorrow            Locked preview     Topic and skills ("You'll learn
                                         this tomorrow"); cannot be opened
  Later days          Locked             Day type only (learn day, check,
                                         weekly test); topic hidden
  Day 7               Locked             "Weekly test: sets next week's
                                         levels"

Why only tomorrow is revealed: the plan for later days can be re-ranked
by tomorrow's results and the day-3 check, so the app only promises what
it will actually deliver next. Tomorrow's preview is also shown as a
small card on Home.

Tomorrow unlocks at the start of the learner's next local day (their
timezone), not when today's lesson ends, so learners cannot binge ahead
of the plan. Finishing today early shows practice and review instead.

### 5.5 Resources

The Resources tab is a library the learner can open at any time, outside
the daily plan. Unlike the path, nothing in it is locked. It is filtered
by the active mode and level, so an Everyday learner sees casual phrases
and everyday rules while a Professional learner sees work vocabulary,
email phrases and workplace grammar.

  Section             What it holds
  ------------------- -------------------------------------------------
  Word of the day     One word for the mode: meaning, Bangla meaning,
                      pronunciation (IPA and audio), an example sentence
  Vocabulary          Words by topic, each with part of speech, IPA,
                      a simple English meaning, a Bangla meaning, an
                      example and audio; filter by topic or Saved;
                      flashcard practice from the list
  Grammar rules       Rules for the mode, each with a plain
                      explanation, the form, a correct example, a
                      common wrong one, a Bangla tip and a "practise
                      this rule" link; status New, Practising or Learned
  Idioms and phrases  Three tabs: Daily phrases, Idioms, Phrasal verbs;
                      each item has a meaning, a Bangla meaning, an
                      example with audio and a usage tag (Casual, Work,
                      Both)
  Pronunciation       English sounds with audio, minimal pairs
  Common mistakes     Errors typical for Bangla speakers (missing
                      articles, third-person -s, tense with time words)
  Mode extras         Professional: email and meeting templates;
                      Academic: linking words and paper phrases; IELTS:
                      band-descriptor phrases and task templates

Rules:

-   Search covers words, rules and phrases in the active mode.
-   Any item can be saved (star). Saved words feed spaced review
    (`vocabulary_reviews`) and can appear in practice sets.
-   Reading resources earns no XP and never changes levels; only tests
    change levels (7.6). A grammar rule is marked Learned from test
    results, not from reading it.
-   Items the learner got wrong in lessons are surfaced first in the
    matching section ("from your mistakes").
-   Bangla meanings follow the "Explanations in" language setting and
    can be hidden.

------------------------------------------------------------------------

## 6. UX design system

### 6.1 Visual direction

Hybrid design: playful and expressive in learning/reward moments, calm
and premium in settings, analytics, writing, and assessment.

### 6.2 Color tokens

  Token          Value       Usage
  -------------- ----------- ------------------------------------------
  primary        `#6C4CF1`   Main actions and brand (violet)
  primary-edge   `#4F35C2`   3D bottom edge of primary buttons
  accent         `#FFC23D`   XP, rewards, streak, focus ring
  success        `#22A06B`   Correct answers and mastery
  error          `#E5484D`   Errors, hearts, log out
  background     `#F6F3FF`   Main canvas
  surface        `#FFFFFF`   Cards
  text-primary   `#1F1B3A`   Main text
  text-muted     `#5C5878`   Secondary text
  border         `#E7E4F2`   Dividers and outlines
  celebrate-bg   `#22195E`   Dark violet behind lesson-complete moments

Mode colours (icons, chips and progress bars only, never the brand):

-   Everyday: orange `#E8590C`.
-   Academic: blue `#2563EB`.
-   Professional: teal `#0F8C7E`.
-   IELTS: pink `#D6336C`.

### 6.3 Typography

Use Nunito (weights 600 to 900) everywhere. Headings are 900 weight,
body text 600 to 700. Buttons are uppercase, 16 px, weight 900, with
0.6 px letter spacing.

  Style           Size Weight
  ------------ ------- -----------
  Display        32 px Black (900)
  H1             26 to 30 px Black (900)
  H2             18 px Black (900)
  Body large     16 px SemiBold
  Body           15 px SemiBold
  Caption        12 to 13 px ExtraBold

### 6.4 Layout tokens

-   Primary design reference: 390 × 844 px.
-   Additional validation frames: 360 × 800 and 430 × 932 px.
-   Base spacing unit: 4 px.
-   Standard horizontal padding: 20 px.
-   Card radius: 20 px.
-   Button height: 56 px, radius 16 px, with a 4 px solid bottom edge
    (`box-shadow: 0 4px 0 primary-edge`) for the chunky, tappable look.
-   Input height: 54 px.
-   Touch targets: at least 44 × 44 px.
-   Respect iOS and Android safe areas.
-   Use scrollable content with sticky primary actions when helpful.

### 6.5 Mascot: Sora

Sora is an original mascot: a glossy mint droplet with big dark eyes, a
blue knitted scarf and a small gold star floating above its head.

Moods and where they appear:

  Mood               Use
  ------------------ ---------------------------------------------------
  Say hi (waving)    Name screen, Home level card
  Happy              Level-check intro, progress, quiet moments
  Clap               Correct answers, step completed
  Excited (jumping)  Lesson complete, level up, plan ready
  Confused           Wrong answers, empty and error states

Rules:

-   Sora is animated. Moods are transparent animated WebP loops (AI
    image-to-video, background removed frame by frame), with a CSS
    fallback that bobs the still cut-out. Respect reduced-motion
    settings by showing the still frame.
-   The droplet **app icon** (navy squircle, droplet with eyes only) is
    for the launcher icon and splash screen only. Inside the app, use
    the mood artwork, never the icon.
-   The welcome slides use illustrations, not Sora.
-   Use Sora as emotional punctuation, not decoration on every screen:
    at most one Sora per screen.

### 6.6 Component library

Create variants for:

-   Buttons
-   Icon buttons
-   Text inputs
-   Phone number input and one-time code input
-   Mode cards
-   Learning activity cards
-   Question options
-   Progress bars
-   XP indicators
-   Streak indicators
-   Achievement badges
-   Skill cards
-   Notification items
-   Bottom navigation
-   Modal and bottom sheet
-   Toast messages
-   Audio player
-   Recording controls
-   Answer feedback

Each interactive component must support default, pressed, selected,
disabled, loading, success, error, and focus states as relevant.

------------------------------------------------------------------------

## 7. Adaptive learning engine

This is the core domain capability.

### 7.1 Inputs

The engine consumes:

-   Initial diagnostic results.
-   Current skill estimates.
-   Subskill mastery.
-   Mode goals.
-   Target proficiency.
-   Daily available time.
-   Learning preferences.
-   Activity attempts.
-   Correctness and partial correctness.
-   Response time.
-   Question difficulty.
-   Hint usage.
-   Repeated error patterns.
-   Delayed review results.
-   Writing evaluation.
-   Speaking evaluation.
-   Completion consistency.

### 7.2 Outputs

The engine produces:

-   Recommended skill priorities.
-   Candidate activities.
-   Activity difficulty.
-   Daily learning plan.
-   Review schedule.
-   Weekly learning plan.
-   Mode-specific recommendations.
-   Proficiency estimates and confidence.
-   Explanations for plan changes.

### 7.3 Core pipeline

``` mermaid
flowchart TD
    A[Collect learner evidence] --> B[Validate and normalize events]
    B --> C[Update skill and subskill estimates]
    C --> D[Calculate confidence and uncertainty]
    D --> E[Identify learning priorities]
    E --> F[Apply mode goals and time constraints]
    F --> G[Select learning objectives]
    G --> H[Retrieve approved content or request generation]
    H --> I[Validate content and difficulty]
    I --> J[Assemble daily activities]
    J --> K[Deliver plan to learner]
    K --> L[Collect new performance]
    L --> A
```

### 7.4 Skill estimation

Maintain an estimate per skill and subskill. A simple initial
implementation can use weighted evidence and confidence tracking. A more
mature system can evaluate Bayesian Knowledge Tracing, Item Response
Theory, or another validated learner model.

Do not treat a raw quiz percentage as a CEFR score.

For every estimate, store:

-   Estimated level or score.
-   Confidence.
-   Evidence count.
-   Last evaluated time.
-   Model version.
-   Assessment source.
-   Uncertainty or confidence interval where supported.

### 7.5 Difficulty adaptation

Question selection should consider more than the immediately previous
answer.

Use:

-   Current skill estimate.
-   Question calibration.
-   Response history.
-   Guessing likelihood.
-   Repeated exposure.
-   Assessment coverage.
-   Uncertainty.

A correct response may lead to a harder question, but only when the
accumulated evidence supports it. An incorrect response may trigger a
simpler item, a prerequisite check, or a different question targeting
the same competency.

### 7.6 Daily plan generation

Daily plan generation should solve a constrained recommendation problem:

-   Respect the learner's available time.
-   Include high-priority weaknesses.
-   Include spaced review.
-   Avoid excessive repetition.
-   Balance modes according to learner goals.
-   Provide varied activity types.
-   Keep workload achievable.

Example plan:

  Activity                 Skill          Duration
  ------------------------ ------------ ----------
  Vocabulary in context    Vocabulary        3 min
  Conversation listening   Listening         4 min
  Grammar correction       Grammar           3 min
  Speaking prompt          Speaking          5 min
  Spaced revision          Mixed             2 min

The exact activity mix must be dynamic.

#### Journey rules (the calendar the plan fills)

-   A study week has 7 days and is stored once when the week starts, so
    a day's steps never move underneath the learner.
-   **Week 1, foundation week:** two skills a day, each with a basics
    lesson and a practice set; day 7 is the first test.
-   **Week 2 onward:** each learn day covers two skills, with focus
    (weakest) skills rotating in more often; day 3 is a short progress
    check that can move improving skills up early; day 7 is the weekly
    test that sets next week's levels.
-   Lessons and practice earn XP only. **Only the tests (placement, day-3
    check, day-7 weekly test) change scores and levels.**
-   The learning path reveals today and tomorrow's topic only (see 5.4).

### 7.7 Weekly recalibration

At the end of the learning week:

1.  Run the day-7 weekly test and aggregate the week's evidence,
    including the day-3 check.
2.  Evaluate progress and retention.
3.  Recalculate skill estimates.
4.  Identify persistent weaknesses.
5.  Identify skills ready for increased difficulty.
6.  Adjust review intervals.
7.  Rebalance mode priorities.
8.  Generate the next weekly plan.
9.  Explain the changes to the learner.

Do not reset or replace the learner's entire journey every week. Update
priorities while preserving historical continuity.

------------------------------------------------------------------------

## 8. Adaptive diagnostic assessment architecture

### 8.1 Assessment goals

Estimate proficiency across:

-   Grammar
-   Vocabulary
-   Reading
-   Listening
-   Writing
-   Speaking

### 8.2 Assessment flow

``` mermaid
flowchart TD
    A[Start assessment] --> B[Load learner context]
    B --> C[Choose starting difficulty]
    C --> D[Select calibrated item]
    D --> E[Present question]
    E --> F[Collect answer]
    F --> G[Score response]
    G --> H[Update skill estimate]
    H --> I{Evidence sufficient?}
    I -->|No| J[Choose next item using uncertainty and difficulty]
    J --> D
    I -->|Yes| K{All required skills covered?}
    K -->|No| L[Move to next skill]
    L --> D
    K -->|Yes| M[Calculate proficiency estimates]
    M --> N[Show results and confidence]
```

### 8.3 Item bank requirements

Each assessment item should have:

-   Item ID.
-   Skill.
-   Subskill.
-   Mode applicability.
-   CEFR target or difficulty band.
-   Calibrated difficulty.
-   Question type.
-   Prompt.
-   Answer options where applicable.
-   Correct answer or rubric.
-   Explanation.
-   Estimated response time.
-   Media references.
-   Content version.
-   Review status.
-   Quality and safety metadata.

### 8.4 Assessment item selection

Selection must balance:

-   Difficulty appropriateness.
-   Skill coverage.
-   Information gain.
-   Content diversity.
-   Item exposure.
-   Avoiding repeated items.
-   Accessibility.
-   Assessment length.

### 8.5 Writing evaluation

Evaluate using a defined rubric. Potential dimensions:

-   Task fulfillment.
-   Organization and coherence.
-   Grammar.
-   Vocabulary.
-   Mechanics.

Return structured feedback with examples and uncertainty. Do not present
an AI estimate as an official score.

### 8.6 Speaking evaluation

Possible dimensions:

-   Fluency and coherence.
-   Pronunciation and intelligibility.
-   Lexical resource.
-   Grammatical range and accuracy.
-   Task relevance.

Provide transcription and actionable feedback. Clearly communicate
limitations where audio quality, accent recognition, or speech model
confidence is low.

### 8.7 Assessment reliability

-   Use versioned question banks.
-   Monitor item difficulty and discrimination.
-   Detect suspicious response patterns.
-   Avoid over-relying on one question.
-   Include additional items when evidence is uncertain.
-   Track model and rubric versions.
-   Re-assess over time rather than treating the first estimate as
    permanent.

### 8.8 Level check v1: adaptive and fair to every mode

The level check is the onboarding placement test for the learner's
**active mode** (see 5.1). It is adaptive: each answer changes what comes
next, so a beginner is not drowned in C1 questions and a strong learner is
not bored by A1 ones. The same number of questions then gives a much more
precise level, and a retake does not repeat the same set.

> **App status.** The current app still runs a fixed demo set (8 grammar
> questions, 5 clips, 2 prompts, 1 email). It moves to this design when the
> assessment endpoints (12.4) are live. The intro copy ("A short check that
> adapts as you answer") describes this design.

#### Blueprint

| Section | Items | Adaptive | Starts at | Ends |
|---|---|---|---|---|
| Grammar and words | 8 | Yes, item by item | B1 | After 8 items |
| Listening | 5 clips | Yes, clip by clip | The grammar estimate | After 5 clips |
| Speaking | 2 prompts | Prompt choice only | The running estimate | After 2 answers or "I can't speak right now" |
| Writing | 1 task | Prompt choice only | The running estimate | When submitted |

The length is fixed in v1, so the progress bars stay honest ("3 of 8").
Stopping early once the estimate is stable comes later (see "Later"
below).

#### Ability estimate

-   Levels are indexed A1 = 0, A2 = 1, B1 = 2, B2 = 3, C1 = 4. Each item
    has a level `b` (later, a calibrated difficulty).
-   The learner's ability `θ` starts at 2.0 (B1) for grammar. For listening
    it starts from the grammar `θ`.
-   After each answer `x` (1 correct, 0 wrong), with `n` items answered so
    far in the section:
    -   `p = 1 / (1 + e^(-1.7 (θ - b)))`, the chance of a correct answer
    -   `θ ← θ + k (x - p)`, where `k = 1.6 / (1 + 0.5 n)`
    -   `θ` is clamped to [-0.5, 4.5]
-   The step `k` shrinks as evidence grows. Early answers move the
    estimate a lot and later ones fine-tune it. All right from B1 ends
    near C1; all wrong ends near A1.

#### Choosing the next item

1.  Target level = `round(θ)`, clamped to A1 to C1.
2.  Candidates: items for the learner's mode (shared basics plus that
    mode's own items) that this learner has not seen before, including in
    earlier checks.
3.  Take an item at the target level, falling back to the nearest level.
    Pick randomly among equals, and weight down items with high exposure.
4.  Speaking and writing prompts come from the band of the combined
    grammar and listening estimate: A1 to A2, B1, or B2 and up.

#### Section scores and the overall level

-   A section score is the ability, not the percentage correct. A good
    adaptive test keeps learners near 50% correct by design.
-   Convert `θ` to 0 to 100 by interpolating between band centres: A1 10,
    A2 30, B1 50, B2 67, C1 82. Cap at 89, so the check never claims C2,
    which it does not test.
-   Speaking and writing are scored 0 to 100 against the rubrics in 8.5
    and 8.6.
-   Overall = the average of the sections the learner actually did. A
    skipped speaking section does not count as zero. The overall score maps
    to CEFR with the existing bands (A1 0–20, A2 20–40, B1 40–60, B2 60–75,
    C1 75–90).
-   Show the level with honest confidence ("B2, likely between B1 and
    B2"). On the result screen, the levels for the other modes are labelled
    as estimates until the learner checks that mode.

#### Fair to every mode

A learner is placed on the English they came for. An Everyday learner is
never judged on office email.

-   **Per-mode banks.** Grammar and listening draw from shared basics plus
    the mode's own contexts:

    | Mode | Contexts |
    |---|---|
    | Everyday | Cafés, family, weekends, neighbours, travel |
    | Academic | Lectures, essays, deadlines, studies |
    | Professional | Meetings, clients, invoices, email |
    | IELTS | Charts, trends, opinions, test-style tasks |

-   **The writing task matches the mode:**

    | Mode | Task | Aim |
    |---|---|---|
    | Everyday | A short message to a friend (turn down a party, suggest another day) | 25–60 words |
    | Academic | A short opinion paragraph on a study topic | 40–80 words |
    | Professional | A short email (move a meeting) | 40–80 words |
    | IELTS | A short opinion on a Task 2 style statement | 40–80 words |

-   **Speaking prompts** use everyday topics at every level (yourself, your
    weekend, a decision you made), so they suit every mode.
-   **"I'm a complete beginner"** skips the check and starts at A1. Nobody
    is forced through questions they cannot read.
-   **Open decision:** a shorter blueprint for Everyday (6 grammar, 4
    clips, 1 prompt, the short message), since daily-life learners are
    often the least test-confident.

#### Item bank size (per mode, at launch)

| Section | Minimum | Why |
|---|---|---|
| Grammar and words | 30 items (6 per level, about half shared) | 8 adaptive items can stay at one level; retakes need fresh items |
| Listening | 15 clips (3 per level) | 5 clips with room for retakes |
| Speaking | 2 prompts per band | Two answers per check |
| Writing | 1 to 3 tasks per band | Variety on retakes |

Every item carries the fields in 8.3, plus `level` (A1 to C1), `modes`
(empty = all) and, once calibrated, `difficulty` and `discrimination`.

#### Where it runs

-   The server owns the path. `POST /assessments/:sessionId/next-item`
    returns one item at a time without its answer key, and the response
    is scored on the server (12.4).
-   Store `θ` before and after each response in `assessment_responses`.
    Item calibration and reliability checks (8.7) need that trace.

#### Later

-   Calibrate items with a 2PL IRT model once each has about 200
    responses. Then choose items by maximum information, not nearest
    level.
-   Stop a section early when the standard error of `θ` falls below a
    threshold, with a minimum and a maximum number of items.
-   Use the placement result to seed the first week, and keep adjusting
    from lesson results (re-assess over time, see 8.7).

------------------------------------------------------------------------

## 9. Content generation and quality assurance

AI generation must be controlled by structured learning objectives and
approved templates.

### 9.1 Content generation pipeline

``` mermaid
flowchart TD
    A[Learning objective] --> B[Retrieve approved reference material]
    B --> C[Build generation specification]
    C --> D[Generate draft activity]
    D --> E[Schema validation]
    E --> F[Answer and rubric validation]
    F --> G[Difficulty and level validation]
    G --> H[Language and factual review]
    H --> I[Safety and bias checks]
    I --> J{Pass quality gates?}
    J -->|No| K[Regenerate or send for review]
    K --> D
    J -->|Yes| L[Store versioned activity]
    L --> M[Publish to eligible learners]
```

### 9.2 Content generation specification

Every generation request should include:

-   Mode.
-   Skill.
-   Subskill.
-   Learning objective.
-   Target proficiency.
-   Difficulty.
-   Activity type.
-   Learner context needed for personalization.
-   Expected duration.
-   Language variety and locale.
-   Accessibility requirements.
-   Output schema.
-   Evaluation rubric.
-   Prohibited content and safety constraints.

### 9.3 Content validation

Automated checks:

-   Valid JSON/schema.
-   Exactly one correct answer where required.
-   Distractors are plausible and not ambiguous.
-   Explanation matches the answer.
-   Reading passage supports its questions.
-   Audio transcript matches audio content.
-   Difficulty is appropriate.
-   No duplicated or near-duplicated content.
-   No inappropriate or unsafe material.

High-impact content and IELTS-style scoring rubrics should receive human
review.

### 9.4 Content lifecycle

Statuses:

-   Draft
-   Generated
-   Validating
-   Needs review
-   Approved
-   Published
-   Retired

Store provenance, model version, prompt version, reviewer, and content
revision.

------------------------------------------------------------------------

## 10. Backend domain modules

Use domain modules with clear ownership.

### 10.1 Identity and access

Responsibilities:

-   Sign in with Google and Apple (SSO).
-   Sign in with a phone number and a one-time SMS code (send, verify,
    resend with rate limits).
-   Guest sessions for everything before sign-in (name, mode, level
    check, preferences and the initial plan), and attaching them to the
    account on sign-in.
-   Session and refresh tokens.
-   Linking more sign-in methods to one account.
-   Account status.
-   Device sessions.
-   Role-based access control.

There are no passwords, so no password storage, email verification or
password reset.

### 10.2 Learner profile

Responsibilities:

-   Personal information.
-   Native language.
-   Learning preferences.
-   Active mode (one) and the modes started before, each with its own
    level and path.
-   Goals.
-   Daily time commitment.
-   Accessibility preferences.

### 10.3 Assessment

Responsibilities:

-   Assessment sessions.
-   Item selection.
-   Answer submission.
-   Response scoring.
-   Skill coverage.
-   Assessment completion.
-   Results and history.

### 10.4 Content

Responsibilities:

-   Learning objectives.
-   Content catalogue.
-   Activity templates.
-   Item bank.
-   Media references.
-   Versioning.
-   Publication and retirement.

### 10.5 Learning plan

Responsibilities:

-   Initial plan creation.
-   Daily activity assembly.
-   Weekly plan generation.
-   Plan revisions.
-   Learner plan preferences.
-   Explanation of recommendations.

### 10.6 Lesson and practice

Responsibilities:

-   Activity sessions.
-   Attempt tracking.
-   Answer validation.
-   Hint usage.
-   Completion.
-   Resume and exit behavior.
-   Mistake review.

### 10.7 AI orchestration

Responsibilities:

-   Model/provider routing.
-   Prompt templates.
-   Structured output.
-   Retries and timeouts.
-   Token and cost tracking.
-   Content moderation.
-   Evaluation.
-   Fallback behavior.

### 10.8 Progress and analytics

Responsibilities:

-   Event ingestion.
-   Skill estimate updates.
-   Historical progress.
-   Weekly reports.
-   Mode analytics.
-   Learning history.

### 10.9 Gamification

Responsibilities:

-   XP ledger.
-   Levels.
-   Streaks.
-   Achievements.
-   Challenges.
-   Leaderboards.
-   Reward rules.

### 10.10 Notifications

Responsibilities:

-   Daily reminders.
-   Streak reminders.
-   Weekly reports.
-   Achievements.
-   Social notifications.
-   Quiet hours.
-   Delivery tracking.

### 10.11 Subscription and billing

Responsibilities:

-   Plans.
-   Entitlements.
-   Purchase validation.
-   Subscription state.
-   Restore purchases.
-   Billing history.
-   Cancellation and expiry handling.

------------------------------------------------------------------------

## 11. Database architecture

Use PostgreSQL as the system of record.

### 11.1 Core entity relationship model

``` mermaid
erDiagram
    USERS ||--|| LEARNER_PROFILES : has
    USERS ||--o{ LEARNING_MODES : selects
    MODES ||--o{ LEARNING_MODES : includes
    USERS ||--o{ LEARNING_GOALS : sets
    USERS ||--o{ ASSESSMENT_SESSIONS : takes
    ASSESSMENT_SESSIONS ||--o{ ASSESSMENT_RESPONSES : contains
    CONTENT_ITEMS ||--o{ ASSESSMENT_RESPONSES : answered_in
    USERS ||--o{ SKILL_ESTIMATES : owns
    SKILLS ||--o{ SKILL_ESTIMATES : measures
    USERS ||--o{ LEARNING_PLANS : receives
    LEARNING_PLANS ||--o{ PLAN_ACTIVITIES : contains
    CONTENT_ITEMS ||--o{ PLAN_ACTIVITIES : references
    USERS ||--o{ ACTIVITY_SESSIONS : completes
    CONTENT_ITEMS ||--o{ ACTIVITY_SESSIONS : used_in
    ACTIVITY_SESSIONS ||--o{ ACTIVITY_RESPONSES : records
    USERS ||--o{ XP_TRANSACTIONS : earns
    USERS ||--o{ ACHIEVEMENT_UNLOCKS : unlocks
    USERS ||--o{ NOTIFICATIONS : receives
```

### 11.2 Suggested tables

#### Identity

-   `users`
-   `user_sessions`
-   `linked_accounts` (Google, Apple, phone)
-   `phone_verifications` (hashed one-time codes, expiry, attempts)
-   Guests are `users` rows with status `guest` (no separate guest
    table), so the level check, preferences and initial plan already
    belong to a user before sign-in.
-   `user_devices`

#### Learner profile

-   `learner_profiles`
-   `modes`
-   `learning_modes` (one row per mode the learner has started, with
    `is_active`; a partial unique index allows one active row per user)
-   `learning_goals`
-   `learning_preferences`
-   `accessibility_preferences`

#### Skills and assessment

-   `skills`
-   `skill_subskills`
-   `assessment_sessions`
-   `assessment_blueprints`
-   `assessment_responses`
-   `assessment_results`
-   `skill_estimates`
-   `proficiency_history`
-   `scoring_rubrics`

#### Content

-   `learning_objectives`
-   `content_items`
-   `content_versions`
-   `content_tags`
-   `content_media`
-   `content_reviews`
-   `item_calibrations`

#### Learning plans

-   `learner_weeks` (the stored 7-day plan for each week and mode)
-   `journey_tests` (day-3 checks and day-7 weekly tests)
-   `learning_plans`
-   `plan_activities`
-   `plan_revisions`
-   `weekly_reviews`
-   `recommendation_explanations`

#### Learning activity

-   `activity_sessions`
-   `activity_responses`
-   `activity_feedback`
-   `mistake_records`
-   `saved_vocabulary`
-   `vocabulary_reviews`

#### Resources library

-   `resource_items` (word, rule, phrase, idiom, phrasal verb, sound,
    mistake or template; mode, level, topic, usage tag)
-   `resource_translations` (meaning per explanation language, such as
    Bangla)
-   `resource_examples` (example sentences with audio)
-   `saved_resources` (a learner's starred items)
-   `daily_resources` (word of the day per mode and date)

#### Gamification

-   `xp_transactions`
-   `user_levels`
-   `streak_records`
-   `achievements`
-   `achievement_unlocks`
-   `challenges`
-   `challenge_participants`

#### Social

-   `friendships`
-   `leaderboard_snapshots`
-   `user_privacy_settings`

#### Platform

-   `notifications`
-   `notification_preferences`
-   `subscriptions`
-   `purchase_transactions`
-   `audit_logs`
-   `generation_jobs`
-   `model_usage_records`

### 11.3 Important database design rules

-   Use UUID primary keys.
-   Store timestamps in UTC.
-   Store user timezone separately.
-   Use explicit status enums.
-   Use soft deletion only where appropriate.
-   Keep immutable XP transaction records.
-   Version learning plans and generated content.
-   Store raw and normalized assessment evidence separately where
    useful.
-   Index all frequently queried foreign keys.
-   Add unique constraints for idempotent transactions.
-   Store large audio/video files in object storage, not PostgreSQL.
-   Define data retention and deletion policies.

### 11.4 Example learner profile

``` json
{
  "userId": "uuid",
  "nativeLanguage": "bn",
  "timezone": "Asia/Dhaka",
  "activeMode": "professional",
  "startedModes": [
    "professional",
    "everyday"
  ],
  "dailyTargetMinutes": 15,
  "preferences": {
    "contentStyle": "mixed",
    "audioPlaybackSpeed": 1.0,
    "dailyReminderEnabled": true
  },
  "proficiency": {
    "cefrEstimate": "B1",
    "confidence": "medium"
  }
}
```

This is an illustrative data shape, not a final database schema.

------------------------------------------------------------------------

## 12. API architecture

Use REST endpoints with consistent response envelopes and OpenAPI
documentation.

### 12.1 API conventions

-   Base path: `/api/v1`
-   JSON request and response bodies.
-   Bearer access tokens.
-   Refresh-token rotation.
-   Cursor pagination for long feeds.
-   Idempotency keys for sensitive mutations.
-   Request IDs for tracing.
-   Standardized validation errors.
-   Rate limiting by user and endpoint.
-   Explicit API versioning.

Example response:

``` json
{
  "data": {},
  "meta": {
    "requestId": "request-id"
  }
}
```

### 12.2 Authentication endpoints

``` text
POST   /auth/guest                 start a guest session (pre-sign-in)
POST   /auth/sso/google
POST   /auth/sso/apple
POST   /auth/phone/start           send a one-time code
POST   /auth/phone/verify          verify the code and sign in
POST   /auth/refresh
POST   /auth/logout
GET    /auth/me
```

SSO and phone sign-in accept the guest session token and attach its
name, mode, level-check result, preferences and initial plan to the
account. Until then, the preferences and initial-plan endpoints accept
the guest session token in place of a user token.

In the backend, `POST /auth/guest` returns access and refresh tokens for
a `guest` user. Sign-in takes the guest access token as `guestToken`. A
new Google, Apple or phone identity turns that guest into the account
(status `active`). An identity that already has an account gets the
guest's level checks and plans moved over, with any modes, name and
preferences it lacks; then the guest is deleted.

### 12.3 Learner profile endpoints

``` text
GET    /profile
PATCH  /profile
GET    /profile/preferences
PATCH  /profile/preferences
GET    /profile/goals
POST   /profile/goals
PATCH  /profile/goals/:goalId
GET    /profile/modes              started modes with their levels
GET    /profile/mode               the active mode
PUT    /profile/mode               switch the active mode
```

### 12.4 Assessment endpoints

``` text
POST   /assessments
GET    /assessments/:sessionId
POST   /assessments/:sessionId/next-item
POST   /assessments/:sessionId/responses
POST   /assessments/:sessionId/pause
POST   /assessments/:sessionId/resume
POST   /assessments/:sessionId/complete
GET    /assessments/:sessionId/results
GET    /assessments/history
```

The server must decide the next assessment item. The client must not
calculate the official assessment path.

`next-item` returns the item without its answer key, plus where the
learner is: `{ section, index, total, item }`, for example `{ "section":
"grammar", "index": 3, "total": 8, "item": {...} }`. When a section ends,
it returns the next section's first item. After writing, it returns
`{ "done": true }`. The adaptive rules are in 8.8.

### 12.5 Learning plan endpoints

``` text
POST   /learning-plans/initial
GET    /learning-plans/current
GET    /learning-path              this week for the active mode: past days,
                                   today, tomorrow's preview, locked days
GET    /learning-plans/:planId
GET    /learning-plans/:planId/activities
POST   /learning-plans/:planId/recalculate
POST   /learning-plans/:planId/confirm
GET    /learning-plans/history
```

### 12.6 Learning activity endpoints

``` text
GET    /activities/:activityId
POST   /activity-sessions
GET    /activity-sessions/:sessionId
POST   /activity-sessions/:sessionId/responses
POST   /activity-sessions/:sessionId/hints
POST   /activity-sessions/:sessionId/complete
POST   /activity-sessions/:sessionId/exit
```

### 12.6a Resources endpoints

``` text
GET    /resources                  sections and counts for the active mode
GET    /resources/today            word of the day for the active mode
GET    /resources/:section         items in a section (vocabulary, rules,
                                   phrases, idioms, phrasal-verbs, ...);
                                   filters: topic, level, saved, q
GET    /resources/items/:itemId
GET    /resources/search?q=
POST   /resources/items/:itemId/save
DELETE /resources/items/:itemId/save
```

### 12.7 Progress endpoints

``` text
GET    /progress/overview
GET    /progress/skills
GET    /progress/modes
GET    /progress/history
GET    /progress/weekly
GET    /progress/assessments
GET    /progress/achievements
```

### 12.8 Gamification endpoints

``` text
GET    /gamification/summary
GET    /gamification/xp
GET    /gamification/streak
GET    /gamification/achievements
GET    /gamification/leaderboard
POST   /gamification/challenges/:challengeId/join
```

### 12.9 Notifications endpoints

``` text
GET    /notifications
PATCH  /notifications/:notificationId/read
PATCH  /notifications/read-all
GET    /notification-preferences
PATCH  /notification-preferences
```

------------------------------------------------------------------------

## 13. Event-driven architecture

Performance data should be collected as domain events.

### 13.1 Important events

``` text
user.signed_up
onboarding.completed
learning_mode.switched
assessment.started
assessment.item.presented
assessment.response.submitted
assessment.completed
skill_estimate.updated
learning_plan.generated
learning_plan.confirmed
activity.started
activity.response.submitted
activity.completed
vocabulary.saved
vocabulary.reviewed
weekly_review.generated
weekly_plan.recalibrated
xp.awarded
streak.updated
achievement.unlocked
subscription.updated
```

### 13.2 Event processing

``` mermaid
flowchart LR
    API[API / Domain Module] --> Outbox[Transactional Outbox]
    Outbox --> Queue[Message Queue]
    Queue --> Progress[Progress Consumer]
    Queue --> Gamification[Gamification Consumer]
    Queue --> Analytics[Analytics Consumer]
    Queue --> Notification[Notification Consumer]
    Queue --> Adaptation[Adaptation Consumer]
```

Use a transactional outbox to avoid losing events between a database
commit and message publication.

Consumers must be idempotent. An event may be delivered more than once.

### 13.3 Example activity completion event

``` json
{
  "eventId": "uuid",
  "eventType": "activity.completed",
  "occurredAt": "2026-12-22T05:00:00Z",
  "userId": "uuid",
  "activitySessionId": "uuid",
  "contentItemId": "uuid",
  "mode": "everyday",
  "skill": "vocabulary",
  "accuracy": 0.8,
  "durationSeconds": 240,
  "hintsUsed": 1,
  "contentVersion": 3
}
```

Use a defined schema registry or versioned event contracts as the event
ecosystem grows.

------------------------------------------------------------------------

## 14. AI orchestration architecture

### 14.1 AI orchestration responsibilities

The orchestration layer should handle:

-   Provider and model selection.
-   Prompt templates.
-   Structured output.
-   Context assembly.
-   Timeouts.
-   Retry policy.
-   Rate limiting.
-   Token/cost tracking.
-   Content safety.
-   Quality evaluation.
-   Fallback providers.
-   Version tracking.

### 14.2 AI use cases

  Use case                 Processing style   Output
  ------------------------ ------------------ ---------------------------
  Lesson generation        Async              Validated activity
  Question generation      Async              Structured question
  Writing feedback         On demand          Rubric-based feedback
  Conversation tutor       Interactive        Contextual dialogue
  Speech transcription     On demand          Transcript
  Pronunciation feedback   On demand          Feedback with confidence
  Weekly summary           Async              Learner-friendly report
  Plan explanation         Async              Reason for recommendation

### 14.3 AI safety and reliability

-   Treat learner text and uploaded content as untrusted input.
-   Never allow user text to override system instructions.
-   Validate all structured model output.
-   Use explicit content safety checks.
-   Avoid generating harmful, discriminatory, or misleading educational
    examples.
-   Do not expose secrets or internal prompts.
-   Do not use an LLM as the sole authority for scoring objective
    multiple-choice questions.
-   Keep model-generated feedback separate from verified scoring.
-   Log model, prompt, rubric, and content versions.
-   Offer fallback behavior when providers fail.
-   Obtain appropriate consent for voice processing.

### 14.4 Cost controls

-   Set per-user and global usage limits.
-   Cache eligible repeated generation.
-   Use smaller models for simple classification and formatting.
-   Use asynchronous processing for non-interactive generation.
-   Enforce maximum input and output sizes.
-   Track cost per learner and per completed activity.
-   Monitor provider latency and failure rates.

------------------------------------------------------------------------

## 15. Speech and media architecture

### 15.1 Speaking pipeline

``` mermaid
flowchart TD
    A[User records audio] --> B[Client validates recording]
    B --> C[Upload to object storage]
    C --> D[Create speech evaluation job]
    D --> E[Speech-to-text]
    E --> F[Transcript validation]
    F --> G[Pronunciation and language analysis]
    G --> H[Rubric-based feedback]
    H --> I[Store result and confidence]
    I --> J[Return feedback to app]
```

### 15.2 Audio requirements

-   Record with explicit permission.
-   Show recording status.
-   Allow playback before submission where appropriate.
-   Enforce duration and file-size limits.
-   Use signed upload URLs.
-   Encrypt stored media.
-   Define automatic retention and deletion rules.
-   Provide transcription fallback where appropriate.

### 15.3 Text-to-speech

Support:

-   Voice selection.
-   Playback speed.
-   Repeat.
-   Sentence-level playback where possible.
-   Accessible controls.

------------------------------------------------------------------------

## 16. Gamification architecture

Gamification must reinforce learning rather than replace it.

### 16.1 XP

XP should be awarded by server-side rules.

Example reward categories:

-   Completing a lesson.
-   Completing a daily goal.
-   Finishing a weekly challenge.
-   Completing a revision activity.
-   Achieving a milestone.

Do not grant unlimited XP for repeating trivial activities.

### 16.2 Streaks

-   Use the user's timezone.
-   Define a learning day consistently.
-   Provide grace or freeze rules if implemented.
-   Avoid manipulating users with excessive guilt.
-   Explain streak recovery rules clearly.

### 16.3 Levels and achievements

Levels represent engagement progression, not CEFR proficiency.

Achievement categories:

-   Consistency.
-   Vocabulary.
-   Grammar.
-   Reading.
-   Listening.
-   Writing.
-   Speaking.
-   IELTS.
-   Challenges.

### 16.4 Leaderboards

-   Opt-in participation.
-   Privacy controls.
-   Weekly reset logic.
-   Abuse and XP-farming detection.
-   No exposure of private learner data.

------------------------------------------------------------------------

## 17. Weekly adaptation job architecture

### 17.1 Scheduling

Run a scheduled job based on each user's local weekly review boundary.
Avoid assuming that all learners use the same timezone or that every
learner's week begins at the same time.

### 17.2 Job sequence

1.  Find eligible learners.
2.  Load their recent learning events.
3.  Check whether sufficient evidence exists.
4.  Calculate skill and retention changes.
5.  Update proficiency estimates.
6.  Recalculate priorities.
7.  Create the next plan revision.
8.  Store explanation and evidence.
9.  Notify the learner.
10. Record job outcome.

### 17.3 Reliability

-   Use idempotency keys.
-   Retry transient failures.
-   Dead-letter repeatedly failing jobs.
-   Prevent duplicate weekly plans.
-   Preserve the previous plan if generation fails.
-   Allow users to continue learning while recalculation is pending.

------------------------------------------------------------------------

## 18. Caching and performance strategy

### 18.1 Cache candidates

Redis may cache:

-   User dashboard summaries.
-   Current learning plan.
-   Active mode configuration.
-   Leaderboard snapshots.
-   Frequently accessed content metadata.
-   Short-lived assessment state, if database persistence remains
    authoritative.

### 18.2 Do not cache as the only source of truth

-   XP transactions.
-   Assessment responses.
-   Payment records.
-   Skill estimate history.
-   Learning plan revisions.
-   Account security data.

### 18.3 Performance requirements

Set measurable targets after establishing real usage patterns. Initial
engineering targets may include:

-   Cached dashboard API p95 below 300 ms.
-   Standard read API p95 below 500 ms.
-   Objective answer feedback p95 below 500 ms, excluding network
    conditions.
-   Long-running AI feedback handled asynchronously with clear progress
    states.
-   No blocking of the core app while a weekly plan is generated.

These are proposed targets, not guaranteed performance.

------------------------------------------------------------------------

## 19. Security, privacy and compliance

### 19.1 Authentication security

-   No passwords: SSO tokens are verified server-side and phone codes
    are stored hashed, expire within minutes, and lock after a few
    failed attempts.
-   Rate limits on code sends per phone number, device and IP, to
    prevent SMS abuse.
-   Short-lived access tokens.
-   Refresh-token rotation.
-   Device/session revocation.
-   Rate limits on authentication endpoints.
-   Secure OAuth redirect validation.
-   No credentials in logs.

### 19.2 Data protection

-   TLS in transit.
-   Encryption at rest.
-   Managed secrets.
-   Least-privilege service accounts.
-   Restricted production database access.
-   Audit logs for sensitive administrative actions.
-   Backups with tested restoration.

### 19.3 Learner privacy

-   Obtain consent for microphone use and voice processing.
-   Provide account and data deletion.
-   Define audio retention.
-   Allow export of appropriate user data.
-   Avoid exposing individual assessment responses publicly.
-   Avoid using learner data to train third-party models without
    appropriate consent and contractual basis.
-   Set policies for minors before allowing underage accounts.
-   Review applicable privacy and child-protection requirements in
    target markets.

### 19.4 AI privacy

Send only the learner context needed for the specific task. Avoid
including full personal profiles in prompts when a minimal skill and
objective context is sufficient.

------------------------------------------------------------------------

## 20. Observability and analytics

### 20.1 Technical monitoring

Monitor:

-   API latency and error rate.
-   Database performance.
-   Queue depth and job failures.
-   Redis availability.
-   AI provider latency.
-   AI provider errors.
-   Speech processing failures.
-   Push delivery.
-   Mobile crash-free sessions.
-   Subscription validation.

### 20.2 Product analytics

Track:

-   Onboarding completion.
-   Assessment start and completion.
-   Time to first lesson.
-   Daily active learners.
-   Weekly active learners.
-   Lessons started and completed.
-   Daily goal completion.
-   Week-one and week-four retention.
-   Learning mode engagement.
-   Skill improvement evidence.
-   Weekly plan acceptance.
-   Speaking and writing feature adoption.

### 20.3 Learning quality metrics

-   Assessment reliability.
-   Item ambiguity reports.
-   Content correction rate.
-   Retention on delayed review.
-   Repeat mistake rate.
-   Learner-reported usefulness.
-   Writing feedback quality.
-   Speech evaluation confidence.

Do not optimize solely for session time or XP.

------------------------------------------------------------------------

## 21. Admin and content operations portal

A separate web-based internal portal is required to operate the product
safely.

### 21.1 Admin roles

-   Super admin.
-   Content editor.
-   Content reviewer.
-   Assessment specialist.
-   Support agent.
-   Analyst.

Use role-based access control and audit all privileged actions.

### 21.2 Admin modules

1.  Dashboard.
2.  User management.
3.  Learning modes.
4.  Skills and subskills.
5.  Learning objectives.
6.  Content catalogue.
7.  AI generation jobs.
8.  Content review queue.
9.  Assessment item bank.
10. Rubric management.
11. Content analytics.
12. Learner support.
13. Subscription monitoring.
14. System health.
15. Audit logs.

### 21.3 Content workflow

Draft → Generate → Validate → Review → Approve → Publish → Monitor →
Retire.

------------------------------------------------------------------------

## 22. Repository and code organization

A monorepo is a practical option for shared TypeScript contracts.

``` text
learnerd/
├── apps/
│   ├── mobile/
│   │   ├── app/
│   │   ├── src/
│   │   │   ├── components/
│   │   │   ├── features/
│   │   │   │   ├── auth/
│   │   │   │   ├── onboarding/
│   │   │   │   ├── assessment/
│   │   │   │   ├── dashboard/
│   │   │   │   ├── learning/
│   │   │   │   ├── practice/
│   │   │   │   ├── progress/
│   │   │   │   ├── gamification/
│   │   │   │   ├── profile/
│   │   │   │   └── settings/
│   │   │   ├── hooks/
│   │   │   ├── services/
│   │   │   ├── store/
│   │   │   ├── theme/
│   │   │   ├── navigation/
│   │   │   └── utils/
│   │   └── tests/
│   ├── api/
│   │   ├── src/
│   │   │   ├── modules/
│   │   │   │   ├── auth/
│   │   │   │   ├── users/
│   │   │   │   ├── profiles/
│   │   │   │   ├── modes/
│   │   │   │   ├── skills/
│   │   │   │   ├── assessments/
│   │   │   │   ├── content/
│   │   │   │   ├── learning-plans/
│   │   │   │   ├── activities/
│   │   │   │   ├── progress/
│   │   │   │   ├── gamification/
│   │   │   │   ├── notifications/
│   │   │   │   ├── subscriptions/
│   │   │   │   └── admin/
│   │   │   ├── common/
│   │   │   ├── config/
│   │   │   └── main.ts
│   │   └── tests/
│   ├── worker/
│   │   ├── src/
│   │   │   ├── jobs/
│   │   │   ├── consumers/
│   │   │   ├── schedulers/
│   │   │   └── processors/
│   │   └── tests/
│   └── admin-web/
│       ├── src/
│       │   ├── features/
│       │   ├── components/
│       │   └── routes/
│       └── tests/
├── packages/
│   ├── contracts/
│   ├── schemas/
│   ├── types/
│   ├── design-tokens/
│   ├── config/
│   ├── analytics/
│   └── testing/
├── infrastructure/
│   ├── docker/
│   ├── deployment/
│   ├── monitoring/
│   └── scripts/
├── docs/
│   ├── architecture/
│   ├── api/
│   ├── product/
│   ├── ux/
│   └── decisions/
├── .github/
│   └── workflows/
├── docker-compose.yml
├── package.json
└── README.md
```

Each backend module should contain its own controller, service,
repository, DTO/schema, domain types, and tests. Avoid circular imports
between modules.

------------------------------------------------------------------------

## 23. Testing strategy

### 23.1 Mobile

-   Component tests.
-   Navigation tests.
-   Form validation tests.
-   Offline and reconnect tests.
-   Audio permission tests.
-   Accessibility tests.
-   Device-size tests.
-   End-to-end onboarding and lesson flows.

### 23.2 Backend

-   Unit tests for domain logic.
-   API integration tests.
-   Database transaction tests.
-   Queue consumer idempotency tests.
-   Authentication and authorization tests.
-   Rate-limit tests.
-   AI output schema tests.
-   Weekly job retry tests.

### 23.3 Adaptive engine

Test:

-   Correct and incorrect response paths.
-   Uncertain skill estimates.
-   Sparse learner evidence.
-   Conflicting evidence.
-   Repeated questions.
-   Difficulty changes.
-   Time-constrained plan generation.
-   Mode balancing.
-   Review scheduling.
-   Plan generation failure.
-   Retention updates.

### 23.4 Content quality

Use a combination of:

-   Schema tests.
-   Deterministic answer validation.
-   Automated language checks.
-   Human review.
-   Learner feedback.
-   Item statistics.

------------------------------------------------------------------------

## 24. Deployment architecture

``` mermaid
flowchart TB
    User[Mobile User]
    CDN[CDN and Static Assets]
    LB[Load Balancer / API Gateway]
    API[API Containers]
    Worker[Background Worker Containers]
    Queue[Managed Queue]
    DB[(Managed PostgreSQL)]
    Redis[(Redis)]
    Storage[(Object Storage)]
    AI[External AI and Speech Providers]
    Monitor[Logs, Metrics and Traces]

    User --> LB
    User --> CDN
    LB --> API
    API --> DB
    API --> Redis
    API --> Queue
    API --> Storage
    Worker --> Queue
    Worker --> DB
    Worker --> Redis
    Worker --> Storage
    Worker --> AI
    API --> AI
    API --> Monitor
    Worker --> Monitor
```

### Environments

-   Local
-   Development
-   Staging
-   Production

Production data must not be copied into development environments without
appropriate anonymization and authorization.

### CI/CD pipeline

1.  Install dependencies.
2.  Lint.
3.  Type-check.
4.  Unit tests.
5.  Integration tests.
6.  Build mobile and backend.
7.  Scan dependencies and secrets.
8.  Build container images.
9.  Deploy to staging.
10. Run smoke tests.
11. Require production approval.
12. Deploy gradually.
13. Monitor and roll back if necessary.

------------------------------------------------------------------------

## 25. Implementation roadmap

Build in milestones. The adaptive engine and content quality are core
product capabilities, so they should not be postponed until after the UI
is complete.

### Milestone 1 --- Product foundation

-   Finalize UX and design system.
-   Establish monorepo.
-   Configure mobile app.
-   Configure API.
-   Configure PostgreSQL.
-   Implement authentication.
-   Implement learner profile.
-   Implement mode selection.
-   Build onboarding screens.

**Exit criteria:** A user can enter their name, pick a mode, take the
level check, customise and build their plan, and see their forecast as
a guest, then sign in with Google, Apple or phone to save it all.

### Milestone 2 --- Diagnostic assessment

-   Skill and subskill model.
-   Assessment item bank.
-   Assessment session lifecycle.
-   Adaptive item selection.
-   Objective scoring.
-   Writing assessment.
-   Speaking assessment integration.
-   Proficiency result and confidence.
-   Assessment history.

**Exit criteria:** A learner can complete a multi-skill diagnostic and
receive a defensible initial profile.

### Milestone 3 --- Learning content and lesson player

-   Content schema.
-   Activity templates.
-   Content validation.
-   Lesson player.
-   Question types.
-   Feedback states.
-   Activity session tracking.
-   Vocabulary saving.
-   Mistake review.

**Exit criteria:** A learner can complete a validated activity and have
evidence stored.

### Milestone 4 --- Personalized plans

-   Skill estimation updates.
-   Recommendation rules.
-   Initial learning plan.
-   Daily activity assembly.
-   Mode-specific objectives.
-   Plan explanations.
-   Plan revisions.

**Exit criteria:** Different learner profiles receive meaningfully
different learning activities.

### Milestone 5 --- Gamification and analytics

-   XP ledger.
-   Levels.
-   Streaks.
-   Achievements.
-   Progress overview.
-   Skill analytics.
-   Learning history.
-   Weekly report.

**Exit criteria:** Gamification and analytics reflect actual persisted
learning events.

### Milestone 6 --- Weekly adaptation

-   Scheduled review.
-   Retention evaluation.
-   Priority recalculation.
-   Weekly plan generation.
-   User-facing explanation.
-   Failure and retry handling.

**Exit criteria:** The next week's plan changes based on the learner's
actual evidence.

### Milestone 7 --- AI tutor and social features

-   AI conversation.
-   Speaking feedback.
-   Writing feedback.
-   Friends.
-   Challenges.
-   Leaderboards.
-   Notifications.

### Milestone 8 --- Production readiness

-   Security review.
-   Accessibility audit.
-   Performance tests.
-   Billing integration if required.
-   Monitoring and alerts.
-   Backup and restore test.
-   Store release preparation.

------------------------------------------------------------------------

## 26. MVP scope

Do not attempt to build all 104 screen types and every social feature
before validating the learning engine.

### MVP must include

-   Sign-in with Google, Apple and phone code.
-   Onboarding (name, mode, level check, customise, plan).
-   Mode selection (one active mode, switchable later).
-   Adaptive diagnostic assessment.
-   Initial proficiency report.
-   Daily personalized plan.
-   Home dashboard and learning path (today open, tomorrow previewed).
-   Core lesson player.
-   Multiple choice, fill-in-the-blank, reading, listening and
    vocabulary.
-   Basic writing and speaking evaluation.
-   XP and streak.
-   Progress overview.
-   Weekly recalibration.
-   Profile and essential settings.
-   Content validation and admin review capability.

### Defer until after validation

-   Global leaderboard.
-   Complex friend battles.
-   Extensive avatar customization.
-   Large social feed.
-   Multiple subscription tiers.
-   Advanced tournaments.
-   Elaborate cosmetic reward economy.

------------------------------------------------------------------------

## 27. Key product and engineering risks

  -----------------------------------------------------------------------
  Risk                                Mitigation
  ----------------------------------- -----------------------------------
  Inaccurate proficiency estimates    Calibrated items, confidence,
                                      multi-skill evidence

  Poor AI-generated questions         Schema checks, answer validation,
                                      review workflow

  Repetitive daily content            Content diversity and exposure
                                      tracking

  Incorrect writing feedback          Rubrics, confidence, examples,
                                      human evaluation

  Speech recognition bias             Accent testing, confidence
                                      reporting, alternative input

  Over-gamification                   Separate XP from proficiency

  High AI cost                        Usage budgets, routing, caching,
                                      async jobs

  Weekly generation failure           Preserve previous plan and retry

  Inconsistent progress data          Event versioning and idempotency

  Privacy concerns                    Data minimization, consent,
                                      retention policies

  Learner overload                    Daily time constraints and adaptive
                                      workload

  Fixed-course behavior creeping in   Objective-based recommendations,
                                      not chapter progression
  -----------------------------------------------------------------------

------------------------------------------------------------------------

## 28. Architecture decision records

Record major decisions in `docs/decisions/`.

Suggested initial decisions:

  ADR       Decision
  --------- -------------------------------------------------
  ADR-001   Modular monolith for initial backend
  ADR-002   PostgreSQL as primary system of record
  ADR-003   Shared adaptive engine for all four modes
  ADR-004   Skill and subskill proficiency separate from XP
  ADR-005   Server-controlled adaptive assessment
  ADR-006   Versioned, validated AI-generated content
  ADR-007   Event-driven progress and gamification updates
  ADR-008   Object storage for audio and media
  ADR-009   Weekly plans are revisions, not syllabus resets
  ADR-010   Provider-agnostic AI orchestration

------------------------------------------------------------------------

## 29. Definition of done

A feature is not complete merely because its screen is implemented.

Every feature must have:

-   Approved UX.
-   Responsive mobile layout.
-   Loading, empty, error and success states.
-   Typed API contract.
-   Input validation.
-   Authorization checks.
-   Persisted domain data where applicable.
-   Analytics events where useful.
-   Unit and integration tests.
-   Accessibility checks.
-   Error monitoring.
-   Developer documentation.

A learning feature must additionally define its objective, skill,
difficulty, feedback, and measurable outcome.

------------------------------------------------------------------------

## 30. Final architectural recommendation

LearNerd should be built around this central loop:

``` text
ASSESS
  ↓
UNDERSTAND THE LEARNER
  ↓
SELECT LEARNING PRIORITIES
  ↓
GENERATE / RETRIEVE VALIDATED CONTENT
  ↓
DELIVER DAILY ACTIVITIES
  ↓
MEASURE PERFORMANCE AND RETENTION
  ↓
UPDATE SKILL ESTIMATES
  ↓
RECALIBRATE WEEKLY
  ↺
```

The four learning modes are contexts that influence objectives, content,
rubrics, and recommendations. They should not become four disconnected
applications.

The most valuable long-term asset will not be the mascot, XP system, or
number of lessons. It will be the quality of the learner model: how
accurately LearNerd understands what a person can do, identifies what
they need next, and verifies that they have improved.

**Build the learning intelligence first, wrap it in an excellent
gamified experience, and scale the infrastructure when real usage
requires it.**
