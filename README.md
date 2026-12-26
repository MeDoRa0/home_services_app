# Bytk Tamam

Home-services portfolio project: two Flutter apps, a React admin panel, and a Supabase backend.

## Structure

| Path | Contents |
|---|---|
| `apps/customer` | Customer app (Flutter, Android) |
| `apps/provider` | Provider app (Flutter, Android) |
| `apps/admin` | Admin panel (Vite, React, TypeScript) |
| `packages/shared` | Dart code shared by both Flutter apps |
| `supabase/migrations` | Database migrations |
| `supabase/tests` | Database tests on PGlite, no Docker needed |

The Flutter projects form one Dart pub workspace with a single `pubspec.lock` at the root. The admin panel and the database tooling each have their own npm lockfile.

## Prerequisites

- Flutter 3.50.4
- Node.js 22
- Android SDK and JDK 17 or newer, for Android builds

## Run the Flutter apps

Copy `env.example.json` to `env.json` in the repository root and fill in the values. `env.json` is ignored by Git.

`DEMO_CUSTOMER_PHONE`, `DEMO_PROVIDER_PHONE` and `DEMO_OTP` are optional. They are public demo accounts, not secrets: phones in international format (`+20...`) and their code, added as test numbers in Supabase Auth. Without them the "Try the demo" button is hidden.

```bash
flutter pub get
cd apps/customer        # or apps/provider
flutter run --dart-define-from-file=../../env.json
```

## Run the admin panel

Copy `apps/admin/.env.example` to `apps/admin/.env` and fill in the values.

```bash
npm --prefix apps/admin ci
npm --prefix apps/admin run dev
```

## Checks

CI runs the same commands, with the empty values in `env.example.json`.

```bash
npm ci
node --test "supabase/tests/**/*.test.mjs"

dart format --output=none --set-exit-if-changed apps packages
flutter analyze
flutter test            # in packages/shared, apps/customer and apps/provider
flutter build apk --debug --dart-define-from-file=../../env.example.json    # in each app

npm --prefix apps/admin run lint
npm --prefix apps/admin run typecheck
npm --prefix apps/admin run test
npm --prefix apps/admin run build
```

Database tests skip migrations whose name contains `_cron_`, because PGlite has no `pg_cron`.
