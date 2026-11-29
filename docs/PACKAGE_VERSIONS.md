# Flutter PDF Reader — Package Versions

**Original snapshot:** 2026-10-17. **Reviewed:** 2026-10-17.
This is a **snapshot, not a guarantee.** Package versions below were carried over from the original list; the "Verified" column says which ones were re-checked against pub.dev during review. Everything else must be confirmed before use.

## Rules

1. Inspect `flutter --version`, `pubspec.yaml`, and `pubspec.lock` first.
2. `pdfrx 2.6.5` requires **Dart 3.13 / Flutter 3.47 or newer** (raised in pdfrx 2.6.0; see its changelog). Treat this as the primary SDK floor, then confirm every other package's SDK constraint resolves with it.
3. Prefer `flutter pub add <pkg>` (it picks the latest version compatible with your SDK) over pasting version strings from this file. Use this file as the **expected** version, and investigate if `pub add` picks something very different.
4. Use latest **stable** versions. No beta/dev/prerelease without an explicit reason recorded in the progress file.
5. Add dependencies **per phase** (see "Phase mapping"). Do not install the whole list at once.
6. Commit `pubspec.lock` for an application. Never force `dependency_overrides` to silence a conflict; stop and report.
7. Upgrade one dependency family at a time, read its changelog, then run `flutter pub get`, `dart format .`, `flutter analyze`, `flutter test`, and the relevant build.

## Packages

| Package | Constraint (snapshot) | Role | Status | Verified |
|---|---|---|---|---|
| `pdfrx` | `^2.6.5` | PDF render/navigation/native text | Required | ✅ 2.6.5 confirmed |
| `flutter_bloc` | `^9.1.1` | Cubit/Bloc Flutter widgets | Required | ✅ 9.1.1 confirmed |
| `bloc` | `^9.2.1` | Core library (transitive via flutter_bloc) | Direct only if imported | ⚠️ not re-checked |
| `go_router` | `^18.1.0` | Navigation/deep links | Required | ⚠️ not re-checked |
| `dio` | `^5.11.1` | HTTP, streaming, cancellation | Required | ⚠️ not re-checked |
| `google_mlkit_text_recognition` | `^1.0.3` | OCR (Android all scripts; iOS Latin only) | Required for OCR | ✅ 1.0.3 confirmed (was `^0.17.1`) |
| `file_picker` | `^13.1.0` | Pick PDFs | Required | ✅ 13.x API docs exist (v12 moved to a federated plugin; re-read the API docs, older tutorials are outdated) |
| `path_provider` | `^2.1.6` | App directories | Required | ⚠️ not re-checked |
| `path` | `^1.9.1` | Path operations | Required | ⚠️ not re-checked |
| `flutter_secure_storage` | `^11.2.0` | API keys | Required | ✅ major 11 exists; exact minor not re-checked |
| `drift` | `^2.35.2` | Relational local DB | Recommended | ⚠️ not re-checked |
| `drift_flutter` | `^0.3.1` | Open Drift DB in Flutter | Recommended | ⚠️ not re-checked |
| `get_it` | `^9.3.0` | Dependency injection | Recommended | ⚠️ not re-checked |
| `flutter_markdown_plus` | `^1.0.12` | Render AI Markdown | Recommended | ⚠️ not re-checked |
| `url_launcher` | `^6.3.3` | Open **confirmed** links | Optional | ⚠️ not re-checked |
| `crypto` | any compatible | SHA-256 of PDF bytes for book identity/cache keys | Recommended | already a pdfrx dependency; add directly if imported |
| `shared_preferences` | `^2.5.6` | Small non-critical prefs only | Optional | ⚠️ not re-checked |
| `equatable` | `^3.0.0` | Value equality | Optional | ⚠️ not re-checked |
| `flutter_dotenv` | `^6.0.1` | Non-secret dev defaults only | Optional (avoid) | ⚠️ not re-checked |
| `connectivity_plus` | `^7.3.2` | Interface status (not proof of internet) | Optional | ⚠️ not re-checked |
| `internet_connection_checker_plus` | `^3.1.2` | Reachability checks | Optional | ⚠️ not re-checked |

**Dev dependencies**

| Package | Constraint (snapshot) | Role | Verified |
|---|---|---|---|
| `flutter_lints` | `^6.0.0` | Lints | ⚠️ |
| `drift_dev` | `^2.35.1` | Drift codegen | ⚠️ |
| `build_runner` | `^2.17.1` | Codegen runner | ⚠️ |
| `bloc_test` | latest compatible with `bloc ^9` | Cubit/Bloc tests | ⚠️ **was missing from original list** |
| `mocktail` | latest | Mocks without codegen | ⚠️ **was missing** |
| `json_annotation` / `json_serializable` | `^4.12.0` / `^6.14.1` | Only if JSON codegen is used | ⚠️ |

### Notes on choices

- **Connectivity packages:** do not add either by default. Network failure is detected from Dio errors. Use one of them only for a UX hint (e.g. "you appear to be offline"), never as a gate before sending a request. Pick one, not both.
- **`flutter_dotenv`:** discouraged. It would only ever hold non-secret defaults; plain Dart constants are simpler and cannot leak secrets into assets.
- **`bloc_concurrency`:** add only if you move to `Bloc` with event transformers (`droppable`, `restartable`) for AI requests.
- **pdfrx + `material_ui`:** pdfrx ≥ 2.5.0 depends on `material_ui` for its Material widgets. Basic viewing needs nothing extra; provide `material_ui` localizations/theme only if you want localized PDF menu labels.
- **sqlite:** do **not** add `sqlite3_flutter_libs` by default (its `0.6.0+eol` release is marked obsolete after the move to `sqlite3` 3.x). Start from the current `drift_flutter` README. Do not add `sqlite3` directly unless the chosen setup requires importing it. For VM unit tests with an in-memory DB, make sure a native SQLite library is available to the test runner; check the Drift testing docs.

## Platform floors to check before adding (not exhaustive)

| Package | Check |
|---|---|
| `flutter_secure_storage` ≥ 10 | Android minSdk 23; Web works only on HTTPS/localhost; **v11 removed the old-data migration tool**, so a project coming from < 10 must go through v10 first. Review Android Auto Backup behavior so restored backups don't contain undecryptable data. iOS Keychain entries can survive an uninstall; decide whether to clear on first launch. |
| `google_mlkit_text_recognition` | Android/iOS only. **Android:** minSdk 21, compile/target 36; add `text-recognition-devanagari:16.0.1` (etc.) in Gradle for non-Latin scripts. **iOS:** 15.0+, Xcode 15.3+, Swift Package Manager + linker flags + `LatinOCRResources.bundle`; **Latin only** (other scripts fall back to Latin). See `OCR_DEVANAGARI_MULTISCRIPT_GUIDE.md`. |
| `pdfrx` | Windows build needs Developer Mode; macOS needs App Sandbox entitlements for file/network access. |
| `file_picker` ≥ 12 | Federated plugin; per-platform setup in README. On Web there is no file path, only bytes. |
| `dio` | Android cleartext HTTP (for local endpoints like Ollama) needs explicit manifest/network-security config; iOS needs ATS exceptions. Only for debug/dev. |

## Suggested starting `pubspec.yaml`

Use only if the SDK satisfies all constraints and `flutter pub add` agrees. Remove anything the current phase does not need.

```yaml
dependencies:
  flutter:
    sdk: flutter
  pdfrx: ^2.6.5
  flutter_bloc: ^9.1.1
  go_router: ^18.1.0
  dio: ^5.11.1
  google_mlkit_text_recognition: ^1.0.3
  file_picker: ^13.1.0
  path_provider: ^2.1.6
  path: ^1.9.1
  flutter_secure_storage: ^11.2.0
  drift: ^2.35.2
  drift_flutter: ^0.3.1
  get_it: ^9.3.0
  flutter_markdown_plus: ^1.0.12
  url_launcher: ^6.3.3
  crypto: ^3.0.0

dev_dependencies:
  flutter_test:
    sdk: flutter
  flutter_lints: ^6.0.0
  drift_dev: ^2.35.1
  build_runner: ^2.17.1
  bloc_test: ^10.0.0   # verify compatible with bloc ^9
  mocktail: ^1.0.4     # verify latest
```

## Phase mapping (align with `IMPLEMENTATION_PLAN.md`)

| Phase (suggested) | Add |
|---|---|
| P0 Foundation | `flutter_bloc`, `go_router`, `get_it`, `path`, `path_provider`, `flutter_lints`, `bloc_test`, `mocktail` |
| Storage/library | `drift`, `drift_flutter`, `drift_dev`, `build_runner`, `file_picker`, `crypto` |
| Reader | `pdfrx` |
| Secrets/settings | `flutter_secure_storage` |
| AI | `dio`, `flutter_markdown_plus`, `url_launcher` |
| OCR | `google_mlkit_text_recognition` |
| Polish | `shared_preferences`, one connectivity package (optional) |

## Official package pages

https://pub.dev/packages/pdfrx · /flutter_bloc · /bloc · /go_router · /dio · /google_mlkit_text_recognition · /file_picker · /path_provider · /path · /flutter_secure_storage · /drift · /drift_flutter · /drift_dev · /get_it · /flutter_markdown_plus · /url_launcher · /crypto · /bloc_test · /mocktail · /connectivity_plus · /shared_preferences · /equatable · /flutter_lints · /build_runner

## Refresh procedure

```bash
flutter pub outdated
flutter pub upgrade --major-versions   # only deliberately, one family at a time
flutter pub get && dart format . && flutter analyze && flutter test
```

Before upgrading: check latest stable, SDK floor, changelog/migration notes, platform support, API docs. After upgrading: update this file with the date, versions, and reason, and mark the "Verified" column.
