# Bytk Tamam

Home-services portfolio project: two Flutter apps, a React admin panel, and a Supabase backend. The provider app and the admin panel live in their own folders next to this one: `home_services_provider_app` and `home_services_admin`.

## Structure

| Path | Contents |
|---|---|
| `lib`, `android`, `ios`, `test` | Customer app (Flutter, Android and iOS) |
| `packages/shared` | Dart code shared by both Flutter apps. The provider app reads it by relative path, so keep the two folders side by side |
| `supabase/migrations` | Database migrations |
| `supabase/tests` | Database tests on PGlite, no Docker needed |
| `scripts` | Creates the demo accounts and their data |

The repository root is the customer app. It forms one Dart pub workspace with `packages/shared`, with a single `pubspec.lock` at the root. The database tooling has its own npm lockfile.

## Prerequisites

- Flutter 3.50.4
- Node.js 22
- Android SDK and JDK 17 or newer, for Android builds
- macOS with Xcode, for iOS builds

## Run the customer app

Copy `env.example.json` to `env.json` in the repository root and fill in the values. `env.json` is ignored by Git.

`DEMO_CUSTOMER_PHONE`, `DEMO_PROVIDER_PHONE` and `DEMO_OTP` are optional. They are public demo accounts, not secrets: phones in international format (`+20...`) and their code, added as test numbers in Supabase Auth. Without them the "Try the demo" button is hidden.

`GOOGLE_MAPS_ANDROID_KEY` and `GOOGLE_MAPS_IOS_KEY` are optional too. The Android and iOS builds read them from the same file. Without the key of a platform, the button that puts a pin on the map is hidden there. A key ends up inside the app, so restrict it to the app and to the Maps SDK of its platform.

```bash
flutter pub get
flutter run --dart-define-from-file=env.json
```

## Demo data

Copy `.env.example` to `.env` and fill in the values. `.env` is ignored by Git, and it is the only place for the secret key. The two phones are the same as in `env.json`, and the email and password are for the demo account of the admin panel.

```bash
npm ci
npm run seed
```

The script creates the demo accounts, uploads their images, and calls `reset_demo_data()`. Running it again repeats nothing. It cannot give the admin account its role, so the first time it prints a statement for the SQL editor.

Anyone can use the demo accounts, so a daily job calls `reset_demo_data()` too. It deletes everything that belongs to them and adds the original data again, with times relative to that moment.

## Checks

CI runs the same commands, with the empty values in `env.example.json`.

The iOS build needs macOS, so a separate workflow, `ios.yml`, runs it without code signing. It runs when the app changes on `main`, or by hand from the Actions tab.

```bash
npm ci
node --test "supabase/tests/**/*.test.mjs"

dart format --output=none --set-exit-if-changed lib test packages
flutter analyze
flutter test            # in the root and in packages/shared
flutter build apk --debug --dart-define-from-file=env.example.json
```

Database tests skip migrations whose name contains `_cron_`, because PGlite has no `pg_cron`.
