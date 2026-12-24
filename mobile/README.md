# LearNerd mobile

The Flutter app for LearNerd ("Learn and Speak English Confidently"). It is
built from the design on the LearNerd canvas, screen for screen, with Sora the
mascot. There is no backend yet, so the app runs on demo data.

## Run it

Flutter 3.47 (Dart 3.13) or newer.

```sh
cd mobile
flutter pub get
flutter run              # a connected phone or emulator
flutter run -d chrome    # quick look in the browser
```

## Check it

```sh
flutter analyze
flutter test
```

To render screens to PNGs at phone size (useful for comparing with the
design), list the routes without the leading slash (`root` is the splash):

```sh
flutter test test/screenshots/screenshots_test.dart --dart-define=SHOTS=home,path,resources
flutter test test/screenshots/screenshots_test.dart --dart-define=SHOTS=home --dart-define=SIZE=360x640
```

Files land in `build/shots/`. Bangla text shows as boxes in these shots only,
because tests have no fallback font; phones render it.

## How it is organised

```
lib/
  main.dart, app.dart        app entry, theme and router
  core/
    theme/                   colours, text styles, LearningMode
    widgets/                 shared UI: ChunkyButton, AppCard, TopBar,
                             AppIcon (the design's own line icons), Sora
    router/                  routes.dart (every route, named after its
                             design board), app_router.dart, main_shell.dart
                             (the five tabs)
    services/speech.dart     text to speech for listen buttons
  state/session.dart         onboarding answers, the signed-in learner, prefs
  features/<area>/           one folder per area, one file per screen
assets/
  sora/                      Sora mood cut-outs (body + star layers), the
                             waving clip and the droplet app icon
  illustrations/             welcome-slide illustrations
  fonts/                     Nunito 600 to 900
```

Screens import `core/widgets/widgets.dart`, which brings in the tokens, the
shared widgets and `Routes`.

## Flow

Splash → Welcome (3 slides) → Name → Choose mode → Level check (intro,
grammar, listening, speaking, writing, result) → Sign in (Google, Apple or
phone + code) → Customise (interests, schedule, reminder, referral) → Profile
ready → Building your plan → Plan ready → Home.

The signed-in app has five tabs: **Home**, **Path** (this week; only
tomorrow is previewed), **Resources** (vocabulary, grammar rules, idioms and
phrases for the active mode), **Progress** and **Profile**. Lessons, settings,
achievements, leagues, quests, weekly review and learning mode open full
screen above the tabs.

## Rules the design sets

- One active learning mode at a time. Home never shows all four.
- Sign-in is SSO or a phone code only. No email or password.
- Sora appears in moods (happy, clap, excited, confused) or waving. The
  droplet is the app icon and only appears on the splash and app-icon spots.
- Lessons and reading resources earn XP only; only tests change levels.

## Not done yet

- No backend: sign-in, the level-check scoring, plans and resources use demo
  data. Look for `TODO(backend)`.
- Speaking does not record yet (needs a recording package and the speech
  scoring API).
- Dark theme is not designed; Settings stores the choice but the app stays
  light.
