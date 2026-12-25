# Mobile

## Formatting

Line width is 140. Always `dart format --line-length=140 <files>`: the default of 80 would rewrite nearly every file. A hook does this after each edit.

## Conventions

- One folder per area in `lib/features/`, one file per screen. Screens import `core/widgets/widgets.dart` for tokens, shared widgets and `Routes`.
- Use `AppColors`, `AppText` and `AppSpace`; no raw hex or text styles in screens. Reuse `ChunkyButton`, `AppCard`, `TopBar`, `AppIcon`.
- Light and dark are both live. Most `AppColors` tokens are getters that change with the theme, so they can't be used in `const` widgets or cached in fields.
- Pages have transparent scaffolds; `PageBackdrop` in `app.dart` paints the background.
- State is Riverpod `Notifier`s. Server access goes through an abstract API class with an `Http...` implementation and a provider (see `plan_api.dart`), so tests can override it.
- Show `ApiException.message` to learners; it is written for them.
- Button labels and headings are sentence case.
- Sora: at most one per screen. The droplet app icon is for the splash and launcher only.

## What is real

The level check, Sora's greeting, the first plan, phone sign-in, the plan on Home and Path, and the notification inbox call the API. Google and Apple sign-in are shown as upcoming. Lessons, XP, streaks, resources, progress and billing are not on the server yet; look for `TODO(...)`. Until finished lessons are recorded, Home always shows day 1.

Make signed-in calls through `authSessionProvider.notifier.run(...)`: it refreshes expired tokens once for all callers, because the server ends the session if a refresh token is used twice.

Push goes through Firebase and is off unless the build has `--dart-define` values for `FIREBASE_API_KEY`, `FIREBASE_APP_ID`, `FIREBASE_SENDER_ID` and `FIREBASE_PROJECT_ID` (there is no `google-services.json`). The server needs `FCM_PROJECT_ID`, `FCM_CLIENT_EMAIL` and `FCM_PRIVATE_KEY`. The inbox works without either. The phone's own daily reminder is cancelled only once the server confirms it can push, so learners don't get two.

In development, phone codes are printed in the worker log.

The API defaults to `http://localhost:3000/api/v1`. On a USB phone run `adb reverse tcp:3000 tcp:3000`; otherwise pass `--dart-define=API_URL=...`.

## Checking UI changes

Render screens to `build/shots/` and look at them, in dark and on a small phone too:

```sh
flutter test test/screenshots/screenshots_test.dart --dart-define=SHOTS=home,path
# add --dart-define=DARK=true or --dart-define=SIZE=360x640
```

Omit the leading slash in routes; `root` is the splash. Bangla shows as boxes in shots only.
