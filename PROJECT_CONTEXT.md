# Project context

EBOL Mobile is a Flutter prototype for an EBOL (electronic bill of lading / logistics workflow) experience: first-run splash and onboarding, a main dashboard, and an eBOL module with mock shipments, map-based “find,” claim flow, and document/signature UI. The README describes it as a workflow-management prototype; users are implied to be field or operations staff on mobile or web. The stack is Flutter/Dart (`pubspec.yaml` SDK `>=3.2.0 <4.0.0`; README and CI reference Flutter 3.19.x), `go_router`, `flutter_riverpod`, `shared_preferences`, `supabase_flutter` (initialized in `main.dart` but not otherwise used in `lib/`), plus UI helpers (`google_fonts`, `flutter_svg`, `cached_network_image`, `hand_signature`, `flutter_map` / `latlong2`).

## Repository map

- **`android/`, `ios/`, `linux/`, `macos/`, `windows/`, `web/`** — Platform embedding, manifests, and Flutter web/static assets.
- **`assets/`** — Bundled images/icons (`pubspec.yaml` declares `assets/images/` and `assets/icons/`).
- **`lib/`** — All application Dart code: `main.dart`, `app/` (router, theme), `bootstrap/` (web URL strategy), `core/` (config, constants, extensions, widgets), `features/` (feature modules).
- **`test/`** — Flutter unit/widget tests (currently minimal).
- **`.github/workflows/`** — CI: GitHub Pages deploy (`deploy.yml`), PR quality (`pr_check.yml`), web build artifact + optional Vercel (`flutter-web.yml`).
- **`analysis_options.yaml`** — Analyzer and linter rules.
- **`devtools_options.yaml`** — DevTools extension config (sparse in repo).
- **`pubspec.yaml` / `pubspec.lock`** — Dependencies and lockfile.
- **`vercel.json`** — Vercel project settings: clones Flutter stable and runs `flutter build web --release`.
- **`README.md`** — Human setup and high-level structure (partially outdated vs current `lib/`; see Known sharp edges).

## How to run locally

- **Install dependencies:** `flutter pub get` (from repo root).
- **Run on a device or simulator:** `flutter run` (README).
- **Run on Chrome (web):** `flutter run -d chrome` (README).

**Ports:** Not specified in repo; Flutter’s web dev server chooses a port (observe CLI output when running). **Web routing:** `lib/bootstrap/url_strategy_web.dart` sets `HashUrlStrategy()` (hash-based URLs on web). **Proxy / dev server:** Unknown beyond Flutter defaults; no proxy config found in workspace.

## Build & test

| Goal | Command | Notes |
|------|---------|--------|
| Dependencies | `flutter pub get` | README, all workflows |
| Static analysis | `flutter analyze` | `deploy.yml`, `pr_check.yml` |
| Format (CI gate) | `dart format --output=none --set-exit-if-changed .` | `pr_check.yml` only |
| Tests | `flutter test` | `deploy.yml` |
| Tests + coverage | `flutter test --coverage` | `pr_check.yml` |
| Web release (local) | `flutter build web --release` | README |
| Web for GitHub Pages | `flutter build web --release --base-href /ebol-mobile/` | `deploy.yml` (path must match Pages project URL) |

**Codegen:** `build_runner` and `riverpod_generator` are listed in `pubspec.yaml`; there are no `*.g.dart` files under `lib/` in the current tree. `pr_check.yml` references `dart run build_runner build` if generated files are out of date.

**Typechecking:** Covered by `flutter analyze` (Dart analyzer); no separate `dart analyze` script.

**Lint:** `flutter_lints` via `analysis_options.yaml`. `custom_lint` and `riverpod_lint` are dev dependencies, but `analysis_options.yaml` does not configure a `analyzer` → `plugins` entry for `custom_lint`; whether Riverpod lints run depends on manual `dart run custom_lint` or IDE integration. **Confirm** by adding the plugin block per `custom_lint` docs or running `dart run custom_lint`.

## Configuration & secrets

| Kind | Detail |
|------|--------|
| **`.env` / dotenv** | No `.env` files in repo. **Unknown** if runtime env is used elsewhere; confirm with repo-wide search for `fromEnvironment`, `--dart-define`, or `dotenv`. |
| **Supabase** | `lib/core/config/supabase_config.dart` — `url` and `anonKey` are **Dart string constants** read from `SupabaseConfig` in `lib/main.dart` for `Supabase.initialize`. Not loaded from env in current code. |
| **SharedPreferences keys** | `onboarding_complete` (used in splash/onboarding), plus reserved names `auth_token`, `user_id` in `lib/core/constants/app_constants.dart` (no reads/writes found for the latter in `lib/` via search — **confirm** with full codebase if implementing auth). |
| **GitHub Actions (Vercel)** | Optional deploy in `flutter-web.yml` requires repository secrets `VERCEL_TOKEN`, `VERCEL_ORG_ID`, `VERCEL_PROJECT_ID` and variable `ENABLE_VERCEL_DEPLOY` equal to `true`. |

No invented secret values; anon key is present in source as a public client key (see comment in `supabase_config.dart`).

## Architecture

- **Bootstrap:** `lib/main.dart` — `WidgetsFlutterBinding`, web URL strategy, `Supabase.initialize`, portrait-only `SystemChrome`, `ProviderScope`, `EbolApp`.
- **App widget:** `lib/app/app.dart` — `ConsumerWidget` building `MaterialApp.router` with themes and `routerConfig` from `appRouterProvider`.
- **Routing:** `lib/app/router/app_router.dart` (part file `app_routes.dart`) — `GoRouter` with `initialLocation` splash; routes for onboarding, dashboard, eBOL home, shipment detail (`:shipmentId`), document signing (`:bolId` + `extra` map), claim shipment; `errorBuilder` routes users to dashboard or eBOL home and wraps `/ebol` paths in `EbolModuleShell`.
- **State management:** `flutter_riverpod` — e.g. `Provider` for `GoRouter`, `StateNotifierProvider` for claimed shipments, BOL signing state, signature state (including `.family` by `SignerRole`). No `@riverpod` / generated `*.g.dart` providers in current sources.
- **Data layer:** Mock/static data in `lib/features/ebol/data/mock_find_data.dart` and large const datasets inside presentation files (e.g. `ebol_home_screen.dart`). Session state for claimed shipments in memory via Riverpod. **No HTTP client** (e.g. `dio`, `http`) usage found in `lib/`.
- **Backend:** Supabase Flutter is initialized globally; **no** `Supabase.instance` usage located in other Dart files. **Unknown** production API contract; implementing real data would likely start from `supabase_flutter` or a new client layer under `features/*/data/`.

## Conventions

- **Folders:** Feature modules under `lib/features/<name>/` often use `presentation/` and sometimes `domain/` / `data/`; `lib/app/` for cross-cutting UI shell; `lib/core/` for shared non-feature code.
- **Files:** `snake_case.dart` for Dart files; types/widgets `PascalCase`.
- **Router paths:** Centralized in `AppRoutes` (`app_routes.dart`).
- **Formatting:** `dart format` enforced on pull requests (`pr_check.yml`).
- **Lint rules:** `analysis_options.yaml` — extends `flutter_lints`, excludes generated patterns, additional strictness rules (e.g. `prefer_const_constructors`, `avoid_print`).
- **IDE / AI rules:** No `.cursor/rules` in this repository. `.vscode/` exists; contents not enumerated here — **confirm** locally if settings matter.

## Known sharp edges

- **README vs tree:** README documents `lib/shared/`; that directory **does not exist** in current `lib/` — treat `lib/core/` and `lib/features/` as authoritative.
- **Overlapping CI on `main`:** `deploy.yml` and `flutter-web.yml` both trigger on pushes to `main`/`master` (overlap on `main`), causing duplicate web builds unless workflows are consolidated.
- **Flutter version drift:** `deploy.yml` and `pr_check.yml` pin `flutter-version: '3.19.x'`; `flutter-web.yml` uses Flutter `stable` without the same pin — local/CI behavior may differ.
- **GitHub Pages base href:** Production build uses `--base-href /ebol-mobile/`. Changing repo or Pages URL without updating this breaks asset loading — align with GitHub repo name and Pages settings.
- **Supabase:** Initialization runs on every app start; removing or re-keying requires editing `supabase_config.dart` and any future client usage. Anon key is in VCS; rotation is a source change, not env-only.
- **Android release:** `android/app/build.gradle.kts` contains Flutter template TODOs (application ID, release signing using debug keys) — not store-ready without changes.
- **PR generated-file check:** `pr_check.yml` runs `git diff --name-only | grep '\.g\.dart'` without running codegen first; on a clean checkout it may never fail — **verify** intent before relying on it.
- **Dashboard menu:** Several items have no `route` (placeholders) — only eBOL is wired to `AppRoutes.ebolHome` in the menu data in `dashboard_screen.dart`.
- **No TODO/FIXME comments** were found in `*.dart` / `*.yml` / `*.md` via workspace search — **confirm** periodically; absence may change as the codebase grows.
