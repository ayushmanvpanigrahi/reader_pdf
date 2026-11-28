# Package Implementation Guide — AI Coding Agent

**Reviewed:** 2026-10-17. Read this with the master specification, `ANTIGRAVITY_PACKAGE_RULES.md`, and the progress file.

## Required reading order

1. `docs/MASTER_SPEC.md`
2. `docs/IMPLEMENTATION_PLAN.md`
3. `docs/IMPLEMENTATION_PROGRESS.md`
4. `docs/package_guides/ANTIGRAVITY_PACKAGE_RULES.md`
5. `docs/package_guides/PACKAGE_VERSIONS.md`
6. `docs/package_guides/PACKAGE_IMPLEMENTATION_GUIDE.md` (this file)
7. `docs/package_guides/BLOC_ROUTING_STORAGE_GUIDE.md`
8. `docs/package_guides/OCR_ML_KIT_GUIDE.md`
9. `docs/package_guides/AI_PROVIDER_DIO_GUIDE.md`
10. `docs/package_guides/pdfrx-2.6.5-agent-guide.md`

If the pdfrx guide is elsewhere, locate it and update the path. Preserve the user's existing guide; do not overwrite it.

## Source-of-truth order

1. Actual repository, `pubspec.yaml`, `pubspec.lock`, installed package source.
2. Dart analyzer/compiler for the resolved version.
3. Official pub.dev docs and changelog for that version.
4. These guides.
5. General model knowledge.

Never invent package APIs, constructor names, callback signatures, platform support, or test results. Code in these guides is **illustrative**; the analyzer decides.

## Package map

| Need | Package | Implementation rule |
|---|---|---|
| PDF rendering/navigation/selection/native text | `pdfrx` | Follow `pdfrx-2.6.5-agent-guide.md` |
| Import PDFs | `file_picker` | Copy durable content to app-managed storage; validate by opening with pdfrx |
| Persistent paths | `path_provider`, `path` | Store **relative** paths under a managed base directory |
| Book identity/cache keys | `crypto` | SHA-256 of file content computed by streaming |
| OCR | `google_mlkit_text_recognition` | Render page/region to an image first; Android/iOS only |
| HTTP/AI | `dio` | Provider adapters; no HTTP in widgets or Cubits |
| State | `flutter_bloc` | Immutable states; repositories/use cases; stale-response guards |
| Navigation | `go_router` | Pass stable IDs, never entities or secrets |
| Structured data | `drift`, `drift_flutter` | Migrations, foreign keys (enable the pragma), indexes, transactions |
| API keys | `flutter_secure_storage` | Never log or serialize keys |
| DI | `get_it` | Screen-scoped Cubits are factories |
| AI Markdown | `flutter_markdown_plus` | Untrusted content; no network images; confirm links |
| External links | `url_launcher` | Validate scheme/host; ask the user first |
| Tests | `flutter_test`, `bloc_test`, `mocktail` | No live keys, no network |

## Suggested structure (feature-first)

```
lib/
  app/            # di (get_it composition root), router, theme, bootstrap
  core/           # errors (AppFailure), logging (redacting), utils, result types
  features/
    library/      # data/ domain/ presentation/
    reader/       # pdf viewer screen, reader cubit, text extraction
    ocr/          # PdfOcrService + ML Kit adapter
    ai/           # provider adapters, orchestrator, chat
    settings/     # provider profiles, secure key store
    bookmarks/  highlights/  history/
```

Widgets render and forward actions. Cubits orchestrate use cases. Repositories own persistence and data-source coordination. Provider quirks live in adapters. **No widget or Cubit calls Dio, Drift, ML Kit, or a provider endpoint directly.** Only the composition root touches `getIt`; everything else receives dependencies via constructors.

## Typed errors

Normalize exceptions at service/repository boundaries.

```dart
sealed class AppFailure {
  const AppFailure(this.message);
  final String message; // safe, user-presentable; never contains secrets or book text
}
final class PdfOpenFailure extends AppFailure { const PdfOpenFailure(super.message, {this.missingFile = false}); final bool missingFile; }
final class TextExtractionFailure extends AppFailure { const TextExtractionFailure(super.message); }
final class OcrFailure extends AppFailure { const OcrFailure(super.message); }
final class ProviderAuthenticationFailure extends AppFailure { const ProviderAuthenticationFailure(super.message); }
final class ProviderRateLimitFailure extends AppFailure { const ProviderRateLimitFailure(super.message, {this.retryAfter}); final Duration? retryAfter; }
final class ProviderQuotaExceededFailure extends AppFailure { const ProviderQuotaExceededFailure(super.message); }
final class ProviderModelUnavailableFailure extends AppFailure { const ProviderModelUnavailableFailure(super.message); }
final class ProviderNetworkFailure extends AppFailure { const ProviderNetworkFailure(super.message); }
final class PersistenceFailure extends AppFailure { const PersistenceFailure(super.message); }
```

Every async flow has loading, success, empty (where meaningful), failure, and retry/cancel states. Never fake a successful AI response or hide a real error to make the UI look successful.

## Cross-cutting flows

### A. Import → open → read

1. `file_picker` returns a file (on mobile this is typically a **temporary cache copy**; on Web there is no path, only bytes).
2. Stream the bytes into the managed directory (e.g. `getApplicationSupportDirectory()/books/<uuid>.pdf`) while computing a SHA-256. Do not load a large PDF fully into memory.
3. Validate by opening it with pdfrx (`PdfDocument.openFile`, then dispose). An extension is not proof of a valid PDF. Handle password-protected files explicitly (ask for the password or mark as locked).
4. Check for an existing book with the same hash; ask the user instead of silently duplicating or overwriting.
5. Insert the `Books` row (id, title, **relative** path, hash, pageCount, size, importedAt) in a transaction. If the insert fails, delete the copied file.
6. Reader loads by `bookId` (route parameter), resolves the relative path at runtime, verifies the file exists, then shows `PdfViewer` (stable instance; see the pdfrx guide).

### B. Selection → context → (OCR fallback) → AI

1. Capture `bookId`, 1-based `pageNumber`, selected text, and bounded nearby context.
2. Native text first (`pdfrx` text APIs). OCR only on fallback conditions (see the OCR guide).
3. Show the passage to the user if confidence is uncertain; allow editing.
4. Build a bounded prompt (see the AI guide), call the orchestrator with a request ID/`CancelToken`.
5. Ignore any response whose request ID is no longer current. Save conversation + the actual provider/model used.

## Lifecycle and concurrency

- Cancel Dio requests when cancelled or superseded (`CancelToken`).
- Use operation/request IDs so stale responses cannot replace a newer selection.
- `if (isClosed) return;` before emitting after any `await` in a Cubit.
- Dispose ML Kit recognizers and delete temp images.
- Dispose manually opened `PdfDocument` and `PdfTextSearcher`.
- Debounce reading-progress DB writes (e.g. 500 ms) and flush on screen exit.
- Keep `PdfViewer` and `PdfViewerParams` stable across unrelated BLoC rebuilds.
- Do not repeatedly open the same PDF or recreate OCR recognizers needlessly.

## Privacy and security

- API keys: `flutter_secure_storage` only. Never in source, committed `.env`, SQLite, SharedPreferences, logs, analytics, crash reports, or URLs.
- Logging: use one redacting logger. Never log request bodies containing book text in release builds. Never log `Authorization` or custom secret headers.
- Disclose to users that the selected passage and prompt are sent to **their configured provider**. Send only the selection plus bounded context by default, never the whole PDF.
- Client-side keys can be extracted from a compromised device. For shared production credentials use a trusted backend proxy.
- Treat model output, PDF text, and PDF links as untrusted. No auto-opened links; no network images in rendered Markdown.
- Backups: decide deliberately whether managed PDFs and the DB are included in OS backups; exclude secure-storage data from Android Auto Backup unless migration is handled.

## Testing and verification

For every phase add deterministic tests and run:

```bash
flutter pub get
dart run build_runner build --delete-conflicting-outputs   # only if generated code exists
dart format .
flutter analyze
flutter test
```

Minimum test coverage by area:

| Area | Tests |
|---|---|
| Cubits | `bloc_test`: success, empty, failure, stale response ignored, closed-while-awaiting |
| Repositories | In-memory Drift DB: CRUD, migrations, foreign-key cascade, transaction rollback |
| Provider adapters | Fake Dio `HttpClientAdapter`/mocked `Dio`: every case in the AI guide's test matrix |
| Key store | Mock secure storage: write/read/rotate/delete; key never appears in logs |
| Import | Valid PDF, non-PDF with `.pdf` name, duplicate hash, locked PDF, copy failure cleanup |

Record actual results in `docs/IMPLEMENTATION_PROGRESS.md`. Do not claim a command passed if it was not run (`NOT RUN: <reason>`).
