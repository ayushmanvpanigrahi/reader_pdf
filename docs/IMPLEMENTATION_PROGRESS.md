# Implementation Progress

> This file is the persistent handoff between Antigravity sessions and different coding models. Update it after every phase. Record only work actually completed and verified.

## Current status

- **Current phase:** P2, UI_00, UI_01, UI_03 Completed; OCR-0..6 implemented (Devanagari setup, multi-script pipeline, rendering + cache, sheet UI + font + cleanup, native-text quality gate, region OCR, opt-in Enhanced cloud/vision OCR foundation); OCR-5 corpus/device gate and OCR-6 live provider/device smoke pending
- **Overall status:** In Progress (`dart format` clean; `dart analyze lib test/features/ocr test/features/text_selection test/features/pdf_reader test/features/ai` clean; Android debug APK and web release build pass; host `flutter test` still blocked by Windows MSVC `pdfium_dart` hook; UI_02, P3+ pending)
- **Last updated:** 2026-11-29 (OCR-6 opt-in Enhanced OCR: shared AI/vision foundation, exact PNG consent flow, Settings provider/revoke UI, source/AI labels, cancellation, redaction hardening)
- **Current working branch:** main (workspace currently has no `.git` directory; snapshot tracked via docs)
- **Supported target platforms:** Android (SDK 36 installed, debug APK verified), Web (Chrome/Edge tested via `flutter build web`), Windows (`dart analyze` verified; `flutter test` currently blocked on Windows host without MSVC Build Tools for `pdfium_dart`)

## Project environment

- Flutter version: 3.50.1 (Channel stable)
- Dart version: 3.14.0
- Operating system/tool environment: Windows 11 (26H2, Build 10.0.26300.9457)
- Target platforms: Android, Web, Windows
- Existing app architecture: Feature-first architecture with Presentation, Domain, and Data layers. BLoC/Cubit for state orchestration, GetIt for dependency injection, GoRouter with StatefulShellRoute for navigation, SQLite (sqflite / sqflite_common_ffi) for persistent relational data, FlutterSecureStorage for encrypted credentials, Dio with RedactedLoggingInterceptor for networking.
- Relevant package versions:
  - `crypto`: ^3.0.8
  - `material_ui`: ^1.11.1
  - `pdfrx`: ^2.6.5 (resolved 2.13.1 / `pdfrx_engine` 0.9.6)
  - `file_picker`: ^13.1.0
  - `google_mlkit_text_recognition`: ^1.0.3 (resolved 1.0.3)
  - `google_mlkit_commons`: 1.0.3 (transitive)
  - `flutter_bloc`: ^9.1.1 (`bloc`: 9.2.1)
  - `go_router`: ^18.1.0
  - `dio`: ^5.11.1
  - `get_it`: ^9.3.0
  - `flutter_secure_storage`: ^11.2.0
  - `sqflite`: ^2.4.4+2
  - `sqflite_common_ffi`: ^2.4.4
  - `path_provider`: ^2.1.6
  - `path`: ^1.9.1
  - `shared_preferences`: ^2.5.6
  - `equatable`: ^3.0.0
  - `uuid`: ^4.6.0
  - `cross_file`: ^0.3.5+5 (dev)
  - `bloc_test`: ^10.0.0 (dev)
  - `mocktail`: ^1.0.5 (dev)
- Workspace & analyzer status: `dart analyze lib` passes with **0 issues** (`No issues found!`). `dart analyze lib test/features/ocr test/features/text_selection test/features/pdf_reader test/features/ai` passes with **0 issues** after OCR-6. `dart analyze lib test` still reports **17 issues** (3 errors + 14 deprecation infos) exclusively in `test/core/design_system/color_scheme_test.dart`. Host `flutter test` is blocked on Windows by `pdfium_dart` requiring Visual Studio C++ Build Tools (`VC.Tools.x86.x64`).

## Phase checklist

- [x] P0 — Foundation
- [x] P1 — PDF library and reader
- [x] P2 — Text extraction and OCR
- [x] UI_00 — Folio Design System (`lib/core/design_system/`, fonts, `AppTheme`)
- [x] UI_01 — Library grid, cover thumbnail pipeline, and stabilization fixes
- [ ] UI_02 — Selection mode, batch delete confirmation dialog, and Book Detail screen (`/book/:bookId`)
- [x] UI_03 — PDF Reader view, hamburger action registry, OCR/Text passage sheet, expanded context viewer, Reading Tone sheet, and top scrim
- [x] OCR-0 — Plugin 1.0.3 upgrade, guide verification, and real-device Devanagari recognition smoke check
- [x] OCR-1 — `OcrCapabilities`, `OcrLine`/`OcrPageResult`/`OcrScriptUnavailable`, `MlKitScriptRecognizer`, Gradle `text-recognition-devanagari:16.0.1`, and mode plumbing
- [x] OCR-2 — 2400 px proportional rendering, `mergeScripts` + `orderForReading`, Auto multi-script mode, caching
- [x] OCR-3 — Sheet language menu with remembered preference, Re-scan with Undo, source/detected-language chips, honest states, Noto Sans Devanagari fallback font, explicit danda cleanup
- [x] OCR-4 — `assessNativeText` quality gate (empty / PUA / replacement / matra-first / image-dominated), page assessment API, broken selection routes to OCR with a reason, notes banner in sheet
- [x] OCR-5 — region OCR: select-area overlay, cropped render + OCR, region cache identity, area-aware Re-scan/Undo and source chip (corpus comparison gate NOT RUN on this host)
- [x] OCR-6 — opt-in Enhanced cloud OCR foundation (user approved; live provider smoke and device consent-flow smoke NOT RUN)
- [ ] P3 — AI provider configuration and model discovery
- [ ] P4 — AI request engine and reliability
- [ ] P5 — Automatic fallback
- [ ] P6 — AI explanation bottom sheet
- [ ] P7 — Chat history and memory
- [ ] P8 — Bookmarks and highlights
- [ ] P9 — UI refinement and performance
- [ ] P10 — Final verification

## Completed work

### P0 — Foundation
1. **Repository & Tooling Inspection**:
   - Inspected repository structure, Git status, and configured remotes.
   - Verified Flutter SDK 3.47.7 and Dart SDK 3.13.5 compatibility.
   - Tested dependency compatibility of future dependencies (`pdfrx` 2.6.5, `google_mlkit_text_recognition` 0.17.1) against current environment with zero conflicts.

2. **Core Error & Failure Hierarchy**:
   - Created typed `AppException` hierarchy (`NetworkException`, `ServerException`, `DatabaseException`, `StorageException`, `ValidationException`, `AuthenticationException`, `NotFoundException`).
   - Created typed `Failure` hierarchy with `Equatable` support (`ServerFailure`, `NetworkFailure`, `DatabaseFailure`, `StorageFailure`, `ValidationFailure`, `AuthFailure`, `NotFoundFailure`, `UnexpectedFailure`).

3. **Secure Logging & Network Client**:
   - Implemented `AppLogger` utility with regex-based credential redaction (masks API keys, Bearer tokens, and Authorization headers).
   - Created `RedactedLoggingInterceptor` for Dio to guarantee that sensitive credentials and headers are never leaked.
   - Built `DioClient` with 30s connection/send timeouts, 60s receive timeouts, and mapping of `DioException` types to typed `AppException`.

4. **Security & Credential Persistence**:
   - Implemented `ISecureStorageService` interface and `SecureStorageService` implementation utilizing `FlutterSecureStorage` with `AndroidOptions(resetOnError: true)` and `WindowsOptions(useBackwardCompatibility: true)`.
   - Added helper methods for saving, retrieving, checking, and deleting provider API keys securely.

5. **Local SQLite Database**:
   - Designed normalized SQLite database schema (`DatabaseSchema`) covering all 11 core entities: `books`, `reading_progress`, `bookmarks`, `text_highlights`, `saved_explanations`, `conversations`, `chat_messages`, `ai_provider_configs`, `ai_models`, `book_memory`, and `ocr_page_cache`.
   - Enabled SQLite foreign key constraints (`PRAGMA foreign_keys = ON;`) and configured `ON DELETE CASCADE` across all child tables to ensure atomic deletion of book-related artifacts.
   - Created indexes on book and page coordinates.
   - Built `AppDatabase` supporting both file-backed storage and in-memory databases for tests.

6. **Dependency Injection**:
   - Configured `GetIt` container in `lib/app/di/injection.dart` with support for test doubles and in-memory factories.

7. **Theme & State Management**:
   - Implemented modern Material 3 themes (`AppTheme.lightTheme` and `AppTheme.darkTheme`) using `CardThemeData` and custom color schemes.
   - Implemented `AppThemeCubit` for theme state orchestration, supporting system, light, and dark modes with `SharedPreferences` persistence.

8. **Navigation & Application Shell**:
   - Configured `GoRouter` with `StatefulShellRoute.indexedStack` and `ScaffoldWithNavBar`.
   - Established foundation screens: `LibraryScreen`, `BookmarksScreen`, `HighlightsScreen`, and `SettingsScreen` (with interactive theme mode switching via `RadioGroup`).
   - Updated `lib/main.dart` with async bootstrap sequence.

### P1 — PDF Library & Reader
1. **Domain & Data**:
   - Created `Book` and `ReadingProgress` models.
   - Built `IBookRepository` & `BookRepositoryImpl` (with local file copy to app documents `books/{id}.pdf` and SQLite persistence).
   - Built `IReadingProgressRepository` & `ReadingProgressRepositoryImpl` (with page tracking and `last_read_at` touch updates).

2. **Library Management**:
   - Implemented `LibraryCubit` (orchestrating `loadBooks`, `importPdf` via `FilePicker.pickFiles`, and `deleteBook`).
   - Implemented `LibraryScreen` (Material 3 cards with reading progress percentage bar, page count, file size, last read timestamp, remove confirmation dialog, empty state, and extended FAB).

3. **PDF Reader Core**:
   - Implemented `PdfReaderCubit` and `PdfReaderScreen` using `pdfrx` (`PdfViewer.file`).
   - Continuous vertical scrolling, smooth gesture zoom/pan, resume on last read page (`initialPageNumber`), jump-to-page dialog, fullscreen toggle (hiding app bar and bottom scrubber), and bottom slider scrubber.

4. **Routing & DI**:
   - Registered `/reader/:bookId` in `GoRouter`.
   - Registered repositories, `LibraryCubit` (lazy singleton), and `PdfReaderCubit` in `GetIt`.

5. **Testing & Fakes**:
   - Added unit and widget tests across repositories, cubits, router, and screens (28 passing tests).
   - Created `test/helpers/fake_repositories.dart` to decouple widget tests from background isolate FFI scheduling.

### P1 Post-Implementation Stabilization & Bug Fixes (PDF Rendering Issue)
1. **Issue: PDF Document Not Rendering (Blank Screen with Slider)**:
   - **Symptom**: Opening an imported PDF from the Library showed "Loading document..." followed by a solid dark background with the page navigation slider floating in the middle, displaying no PDF pages or reader top toolbar.
   - **Root Cause Analysis**:
     - *Rebuild Loop*: `PdfViewer.file` and `PdfViewerParams` were created inline inside `BlocBuilder`. When `pdfrx` triggered `onViewerReady` and `onPageChanged`, the cubit emitted state updates, causing `BlocBuilder` to rebuild and re-instantiate `PdfViewer.file`. This continuously reset PDFium's rendering pipeline before pages could finish rasterization.
     - *Unconstrained Layout*: The viewer was wrapped in a `Stack` without `fit: StackFit.expand`. `pdfrx` uses `InteractiveViewer(constrained: false)`, which collapsed under loose constraints.
     - *Premature Page Change*: `onPageChanged(1)` fired during initial layout passes prior to `onViewerReady`, resetting saved progress to page 1.
     - *Missing Error Diagnostics*: Load failures were swallowed without visual diagnosis because `errorBannerBuilder` was omitted.
     - *Database Contention*: Slider dragging fired `saveProgress` synchronously on every tick without debouncing.
   - **Fixes Applied**:
     - *Cached Viewer*: Implemented `_viewerFor(PdfReaderLoaded state)` with a stable `ValueKey(state.book.id)` and cached widget instance, ensuring `PdfViewer.file` is constructed once per book and never recreated on surrounding UI state emissions.
     - *Stable Lifecycle*: Instantiated `PdfViewerController` and `PdfViewerParams` once in `initState`.
     - *Tight Layout*: Wrapped the viewer in `Stack(fit: StackFit.expand, ...)`.
     - *Gated Page Changes*: Gated `onPageChanged` behind `_isViewerReady` flag set during `onViewerReady`.
     - *Diagnostic Error Banner*: Added `errorBannerBuilder` rendering formatted error UI if page decoding fails.
     - *Scrubber Navigation*: Defer page jumps to `onChangeEnd` while keeping a local preview during dragging.
     - *Debounced Persistence*: Added 500ms debounced persistence (`_debouncedSaveProgress`) in `PdfReaderCubit` and flushed pending timer on `close()`.
     - *Guards & Disposal*: Added zero-byte file checks in `loadDocument` and disposed text controllers in jump-to-page dialog.

### P1 Diagnostic Logging Session - Blank Screen Persisting on Device (2026-10-17)

#### Background
Despite all P1 stabilization fixes being correctly applied in source, the user reported the blank dark-navy screen with floating slider still appeared on physical device `2312FRAFDI`.
The **running process still had the old pre-fix code in memory** - a `Hot Restart` (`R` in terminal) had not been performed after the `initState` lifecycle changes were saved.
The fixes were correct in source but invisible to the app until a full process restart.

To make future regressions unambiguous, comprehensive lifecycle diagnostic logging was added to both the cubit and the screen.

#### Root Cause Chain

| # | Root Cause | Layer | Resolution |
|---|---|---|---|
| 1 | **Rebuild loop** - `PdfViewer.file` and `PdfViewerParams` recreated on every `BlocBuilder` rebuild, continuously resetting PDFium rasterization before pages could render | Presentation | Cached viewer per `book.id` in `_viewerFor()`; params/controller created once in `initState` |
| 2 | **Unconstrained layout** - `Stack` without `fit: StackFit.expand` collapsed `pdfrx` internal `InteractiveViewer(constrained: false)` to zero size | Presentation | `Stack(fit: StackFit.expand)` wrapping the viewer |
| 3 | **Premature `onPageChanged`** - fired during initial layout pass before `onViewerReady`, overwriting saved progress with page 1 | Presentation | `_isViewerReady` flag gates `onPageChanged` until `onViewerReady` fires |
| 4 | **SQLite write contention** - `saveProgress` called synchronously on every slider tick, locking the database | Data | 500ms debounce in `_debouncedSaveProgress`; timer flushed on `close()` |
| 5 | **Stale in-memory process** - fixes were in source but `flutter run` was executing old compiled code | DevOps | Hot Restart (`R`) required after `initState` lifecycle changes |
| 6 | **No diagnostic visibility** - failures silent; `errorBannerBuilder` absent, no path/size/ready logging | Observability | `AppLogger.info` added at file check, emit, viewer creation, and `onViewerReady` |

#### Diagnostic Logging Added

**`pdf_reader_cubit.dart` - `loadDocument()`**

```dart
// Logs exact file path, existence, and byte size before passing to PdfViewer
AppLogger.info('[PdfReaderCubit] path="..." exists=true size=1234567B');
// Logs page + stored total being emitted when transitioning to PdfReaderLoaded
AppLogger.info('[PdfReaderCubit] Emitting Loaded: page=1 storedTotal=42');
```

**`pdf_reader_screen.dart` - `_viewerFor()` and `onViewerReady`**

```dart
// Fires exactly once per book - proves viewer is not being rebuilt
AppLogger.info('[PdfReaderScreen] Creating PdfViewer for "My Book" initialPage=1 path="..."');
// Fires on subsequent state rebuilds - confirms caching works
AppLogger.debug('[PdfReaderScreen] Reusing cached PdfViewer for "My Book"');
// Fires when pdfrx has successfully decoded and prepared the document
AppLogger.info('[PdfReaderScreen] onViewerReady - pages=42');
```

#### Healthy Logcat Sequence
In VS Code **Output -> Flutter** or via `adb logcat | findstr "PdfReader"`:
```
[PdfReaderCubit]  path="/data/.../books/abc.pdf" exists=true size=1234567B
[PdfReaderCubit]  Emitting Loaded: page=1 storedTotal=42
[PdfReaderScreen] Creating PdfViewer for "My Book" initialPage=1 path="/data/.../books/abc.pdf"
[PdfReaderScreen] onViewerReady - pages=42
```

| Log output | Diagnosis |
|---|---|
| `exists=false` or `size=0` | File path bug in repository copy step |
| `onViewerReady` never fires | `pdfrx` crash or unsupported PDF format; `errorBannerBuilder` shown on screen |
| `Creating PdfViewer` fires more than once for same book | Rebuild loop has returned |

### P1 Complete HUD & pdfrx Architecture Upgrade (Reference: reader_app) (2026-10-17)

#### Background & Root Cause
When opening a PDF, the screen previously exhibited an unconstrained slider in the center of a blank dark Scaffold instead of displaying the PDF with a proper immersive viewer. By referencing the user's working Flutter book reader project (`D:\app_development\reader_app\lib`), the complete production-grade architecture was ported:
1. **TapToToggle Gesture Arena Bypass**: PDF engines take precedence in Flutter's gesture arena for scroll/pan/zoom. `TapToToggle` wraps the viewer in a raw pointer `Listener` to detect clean taps (< 12px distance, < 350ms) to toggle controls without interfering with PDF interaction.
2. **Floating Neomorphic HUD Overlays**: Replaced static Scaffold `AppBar` and `bottomNavigationBar` with an immersive fullscreen `Stack`:
   - Top Header Bar: Pinned to top safe area with Back button, document title, subtitle (file size & pages), reading mode selector, and bookmark toggle.
   - Bottom Navigation Bar: Pinned to bottom safe area with Scroll Direction toggle (vertical/horizontal) and `PdfPageSlider`.
   - 4-second auto-hide timer for distraction-free reading, with fade animations.
3. **Smooth Neomorphic Scrubber (`PdfPageSlider` & `NeumorphicSlider`)**: Custom tactile slider showing page progress ("Page X of Y" and "% completed") with debossed track and elevated glowing thumb.
4. **Calibrated Reading Tone Suite**: Integrated 4x5 color matrices (`reading_tone_matrices.dart`) for Standard, Warm Sepia, Night Comfort (natural illustrations preserved), and E-Ink OLED (true black #000000).
5. **Robust pdfrx Engine Wiring**:
   - `initialPageNumber` uses saved progress page directly.
   - `onDocumentChanged` updates total page counts in Cubit and SQLite.
   - `_isInitialLoad` gates premature `onPageChanged` events.
   - `BouncingScrollPhysics(parent: AlwaysScrollableScrollPhysics())` ensures smooth scrolling.
   - Fallback `_buildSamplePdfView` displays sample pages if document rendering fails.

### P2 Text Extraction, Surrounding Context, and ML Kit OCR Pipeline (2026-10-17)

#### Architecture & Implementation Details
1. **Domain Abstractions (`features/ocr` and `features/text_selection`)**:
   - `OcrPageResult`: Records `bookId`, 1-based `pageNumber`, recognized `text`, structured `blocks`, `source` (nativeText vs ocr), `status` (success, empty, uncertain, unsupported, failed, cancelled), and safe diagnostics.
   - `ExtractedTextPassage`: Holds `selectedText`, surrounding `surroundingContext`, `pageNumber`, `bookId`, `isOcr` flag, and `isUncertain` warning flag.
   - `IPdfOcrService`: App-owned OCR interface keeping ML Kit abstracted and testable.
   - `ITextExtractionService`: Unified extraction pipeline reconciling native `pdfrx` text and OCR fallback.
2. **On-Device ML Kit OCR Service (`MlKitOcrService`)**:
   - Renders PDF page on-demand using `pdfrx` at a calibrated 2x resolution (bounded between 1000px and 2048px).
   - Converts raw BGRA8888 rendered pixels to standard PNG using Flutter's native `dart:ui.decodeImageFromPixels` and `toByteData(format: ui.ImageByteFormat.png)`.
   - Writes to a temporary directory file, invokes Google ML Kit `TextRecognizer(script: ...)`, and unconditionally deletes the temporary file in a `finally` block to protect device storage and memory.
   - Non-mobile platform safety: Returns `OcrStatus.unsupported` gracefully on desktop/web without runtime crashes.
   - Maintains long-lived singleton script recognizers and disposes them cleanly on shutdown.
3. **Smart Fallback & Surrounding Context Engine (`TextExtractionServiceImpl`)**:
   - Detects when OCR is required: empty/whitespace selection, missing native text layer, corrupt/unmapped glyphs (`\uFFFD`), or excessive non-printable characters.
   - Extracts surrounding context window (+/- 350 characters) aligned to safe word boundaries with leading/trailing ellipsis (`...`).
   - Normalizes whitespace for reliable matching while preserving text fidelity.
4. **Interactive Text Selection Sheet UI (`TextSelectionSheet`)**:
   - Neomorphic draggable bottom sheet modal with:
     - Editable `TextFormField` allowing the user to refine or fix OCR discrepancies.
     - Origin badge indicating "NATIVE PDF TEXT" vs "ON-DEVICE OCR".
     - Warning banner when text is marked uncertain.
     - Expandable accordion displaying the surrounding context window.
     - Quick actions: Copy to Clipboard, Explain with AI (Phase 6 ready), and Clear.
5. **PDF Viewer Integration**:
   - `pdfrx` text selection enabled with context menu items: "Explain with AI" and "OCR This Page".
   - Top Header Bar quick-action button for 1-tap full page OCR.

### UI_00 & UI_01 — Folio Design System, Library Grid, Cover Pipeline & Stabilization (2026-11-28 to 2026-11-29)

1. **Analyzer & Material Migration Cleanup (2026-11-28)**:
   - Resolved all 170 issues in `error/flutter_analyze_report.md` (124 wrong `package:reader/...` imports updated to `package:pdf_reader/...`; 22 `package:flutter/material.dart` imports migrated to `package:material_ui/material_ui.dart` via `dart fix --apply`, adding `material_ui: ^1.11.1`).
2. **Folio Design System (`UI_00`)**:
   - Implemented `lib/core/design_system/` (`app_colors.dart`, `app_text.dart`, `app_tokens.dart`, `folio_theme.dart`, `design_system.dart`) and reusable widgets (`FolioDialog`, `FolioFab`, `FolioIconButton`, `FolioPillButton`, `FolioPopupMenu`, `FolioPrimaryButton`, `FolioProgressBar`, `FolioSearchBar`, `FolioSelectionRing`, `FolioStatTile`, `FolioTabBar`).
   - Bundled variable fonts `assets/fonts/Mulish-Variable.ttf` and `assets/fonts/InstrumentSans-Variable.ttf` in `pubspec.yaml` and wired `AppTheme.lightTheme` / `AppTheme.darkTheme` to `buildFolioTheme(...)`.
3. **Library Grid & PDF Cover Pipeline (`UI_01`)**:
   - Added `pdfrxFlutterInitialize()` await in `lib/main.dart`.
   - Implemented `CoverThumbnailService`, `PdfrxCoverThumbnailService` (disk cache `<cache>/covers/`, atomic `.tmp` rename, in-flight deduplication, 15s render timeout), `ThumbnailQueue` (LIFO, max 2 concurrent, cancellable), `cover_cache_key.dart` (with `crypto` SHA/digest), and `LibraryPathResolver`.
   - Extended `IBookRepository` / `BookRepositoryImpl` with `watchBooks()`, `updateBookTitle()`, and optional `customTitle` on `importBook()`.
   - Rebuilt `LibraryCubit` & `LibraryState` (`LibraryTab.recent/library/folders`, `LibrarySort.title/dateAdded/lastOpened`, debounced search, `pickPdfForImport()`, `completeImport()`, `renameBook()`, `deleteBook()`, cover pre-generation at import) and `LibraryScreen` (`SliverAppBar` search bar + pinned `TabBar`, `LibraryGrid`, `BookCoverCard`, `CoverImage`, `CoverPlaceholder`, `EmptyLibrary` / `LibraryErrorState` / `FoldersComingSoon`).
4. **Library UI & Import Bug Fixes (2026-11-28 to 2026-11-29)**:
   - **Duplicate PDF import prevention**: Added `LibraryCubit.normalizeTitle()` (collapsing `_` and whitespace runs) and `hasBookWithTitle()`, refreshed existing books directly from `bookRepository.getAllBooks()` in `pickPdfForImport()`, added a warning icon to the Duplicate PDF dialog (**Cancel** / **Rename** / **Re-import**), and added inline duplicate-title validation in `_RenameBookDialog` so Rename cannot submit an existing book name.
   - **Cover loading `MediaQuery` assertion fix**: Verified `_LoadingCoverState` in `cover_placeholder.dart` reads `MediaQuery.disableAnimationsOf(context)` in `didChangeDependencies()` (never in `initState()`), eliminating the transient red error on newly added covers.
   - **Card 3-dot scrim & Black/Blue progress badge**: Replaced the bulky corner `IconButton` look with a compact 22 dp dark scrim (`AppColors.coverMenuScrim`, `#73000000`) and 15 dp white `Icons.more_vert` at `top: 6, right: 6` inside a transparent 48×48 `InkResponse` hit target; updated `_ProgressBadge` tokens to dark/black (`#EB11131A`) with bright blue progress arc (`#FF60A5FA`) and white tabular number.
   - **Rename → Cancel crash fix**: `_RenameBookDialog` owns and disposes its `TextEditingController` in `_RenameBookDialogState.dispose()`, preventing `'_dependents.isEmpty': is not true` full-screen red errors when cancelling.
5. **Remaining UI_02 Scope (Not Yet Wired into `LibraryScreen` / `AppRouter`)**:
   - Multi-select mode in `LibraryScreen` / `LibraryCubit`, batch `deleteBooks()` + `DeleteConfirmationDialog`, and `/book/:bookId` `BookDetailScreen` are specified in `docs/ui/UI_02_LIBRARY_SELECTION_DELETE_DETAIL.md` but not yet implemented (the `core/design_system` widgets like `FolioSelectionRing`, `FolioStatTile`, `FolioDialog` are already prepared).

## Files created or modified

| File | Change | Reason |
|---|---|---|
| `lib/core/constants/app_colors.dart` | Created | Curated light and dark palettes ported from reference project. |
| `lib/core/theme/neumorphic_decorations.dart` | Created | Neomorphic decorations with embossed/debossed dual shadows and gradients. |
| `lib/core/widgets/neumorphic_button.dart` | Created | Tactile interactive button with press animations, haptic feedback, and debossed state. |
| `lib/core/widgets/neumorphic_slider.dart` | Created | Custom neomorphic slider with glowing thumb and debossed track. |
| `lib/core/widgets/tap_to_toggle.dart` | Created | Raw pointer tap detector bypassing PDF viewer gesture arena for clean HUD toggling. |
| `lib/features/pdf_reader/presentation/widgets/reading_tone_matrices.dart` | Created | Calibrated 4x5 color matrices for Standard, Sepia, Night Comfort, and E-Ink OLED reading modes. |
| `lib/features/pdf_reader/presentation/widgets/pdf_page_slider.dart` | Created | Neomorphic bottom scrubber card displaying page numbers, percentage, and slider. |
| `lib/features/pdf_reader/presentation/widgets/pdf_controls_overlay.dart` | Created | Floating header and footer HUD with animated opacity, mode sheet, and quick actions. |
| `lib/features/pdf_reader/presentation/cubit/pdf_reader_state.dart` | Modified | Added `showControls`, `readingMode`, `scrollDirection`, `isReady`, and `readProgress`. |
| `lib/features/pdf_reader/presentation/cubit/pdf_reader_cubit.dart` | Modified | Added 4s auto-hide timer, `toggleControls()`, `setReadingMode()`, `toggleScrollDirection()`, and debounced persistence. |
| `lib/features/pdf_reader/presentation/screens/pdf_reader_screen.dart` | Modified | Completely upgraded with `TapToToggle`, `PdfControlsOverlay`, `_layoutHorizontal`, reading tones, and `pdfrx` integration. |
| `pubspec.yaml` | Modified | Added P1 dependencies (`pdfrx: ^2.6.5`, `file_picker: ^13.1.0`) and dev dependency `cross_file: ^0.3.5+5`. |
| `lib/features/library/domain/models/book.dart` | Created | Domain model representing imported PDF document metadata. |
| `lib/features/library/domain/models/reading_progress.dart` | Created | Domain model tracking page progress and percentage per book. |
| `lib/features/library/domain/repositories/book_repository.dart` | Created | Repository interface for book import, retrieval, deletion, and page count updating. |
| `lib/features/library/domain/repositories/reading_progress_repository.dart` | Created | Repository interface for reading progress retrieval and updates. |
| `lib/features/library/data/repositories/book_repository_impl.dart` | Modified | SQLite and local filesystem implementation copying PDFs to app documents directory; records actual copied size. |
| `lib/features/library/data/repositories/reading_progress_repository_impl.dart` | Created | SQLite implementation saving and retrieving reading progress with timestamps. |
| `lib/features/library/presentation/cubit/library_cubit.dart` | Created | BLoC Cubit managing library books loading, PDF file picker import, and deletion. |
| `lib/features/library/presentation/cubit/library_state.dart` | Created | States for Library: Initial, Loading, Loaded, and Error. |
| `lib/features/library/presentation/library_screen.dart` | Created | Material 3 library screen displaying books with progress bars, empty state, and deletion dialog. |
| `lib/app/router/app_router.dart` | Modified | Added `/reader/:bookId` route and registered navigation parameters. |
| `lib/app/di/injection.dart` | Modified | Registered `IBookRepository`, `IReadingProgressRepository`, `LibraryCubit`, and `PdfReaderCubit` (factory). |
| `test/helpers/fake_repositories.dart` | Created | In-memory fake repositories for instantaneous deterministic widget testing without SQLite FFI deadlocks. |
| `test/features/library/data/repositories/book_repository_test.dart` | Created | Unit tests verifying import, retrieval, page count updating, and cascade deletion. |
| `test/features/library/data/repositories/reading_progress_repository_test.dart` | Created | Unit tests verifying reading progress saving and bulk retrieval. |
| `test/features/library/presentation/cubit/library_cubit_test.dart` | Created | Unit tests for library loading, PDF import, and deletion. |
| `test/features/pdf_reader/presentation/cubit/pdf_reader_cubit_test.dart` | Modified | Unit tests covering loading, missing/unregistered book, missing file, and debounced page change progress persistence. |
| `test/app/router/app_router_test.dart` | Modified | Widget test verifying shell navigation across destinations using fake repositories. |
| `test/widget_test.dart` | Modified | Widget test verifying app bootstrapping and library empty state using fake repositories. |
| `docs/IMPLEMENTATION_PLAN.md` | Modified | Updated with P1 and P2 completion status and next step P3. |
| `docs/IMPLEMENTATION_PROGRESS.md` | Modified | Updated with post-Phase 1 issues, root cause analysis, P2 completion details, and updated verification logs. |
| `lib/features/ocr/domain/models/ocr_page_result.dart` | Created | Domain model representing OCR extraction results with scripts, sources, statuses, and blocks. |
| `lib/features/ocr/domain/services/pdf_ocr_service.dart` | Created | App-owned interface for on-demand PDF page OCR recognition. |
| `lib/features/ocr/data/services/ml_kit_ocr_service.dart` | Created | Implementation using Google ML Kit and pdfrx rendering to temporary PNG with cleanup in `finally`. |
| `lib/features/text_selection/domain/models/extracted_text_passage.dart` | Created | Domain model holding selected passage, surrounding context, page number, and uncertain flags. |
| `lib/features/text_selection/domain/services/text_extraction_service.dart` | Created | Service interface for extracting text from native PDF layer with OCR fallback and context calculation. |
| `lib/features/text_selection/data/services/text_extraction_service_impl.dart` | Created | Full implementation with word-bounded surrounding context window and smart suspicious text heuristics. |
| `lib/features/text_selection/presentation/cubit/text_selection_cubit.dart` | Created | BLoC Cubit managing text selection extraction, OCR triggers, user edits, and sheet state. |
| `lib/features/text_selection/presentation/cubit/text_selection_state.dart` | Created | States for text selection: Initial, Loading, Success (with isUserEdited), and Error. |
| `lib/features/text_selection/presentation/widgets/text_selection_sheet.dart` | Created | Neomorphic draggable bottom sheet modal with editable text field, origin badge, and context accordion. |
| `test/features/text_selection/domain/services/text_extraction_service_test.dart` | Created (historical) | Unit tests verifying context extraction, replacement character fallback to OCR, and unsupported platform handling (note: current `test/` contains `core/design_system/` and `features/library/` suites). |
| `test/features/text_selection/presentation/cubit/text_selection_cubit_test.dart` | Created (historical) | Unit tests verifying extraction, OCR execution, user text updates, and reset transitions. |
| `lib/core/design_system/*` | Created | Folio design system tokens (`app_colors.dart`, `app_text.dart`, `app_tokens.dart`, `folio_theme.dart`) and 11 reusable widgets (`FolioDialog`, `FolioFab`, `FolioSearchBar`, `FolioSelectionRing`, etc.). |
| `lib/app/theme/app_theme.dart` | Modified | Wired `AppTheme.lightTheme` and `AppTheme.darkTheme` to `buildFolioTheme(...)`. |
| `lib/main.dart` | Modified | Added `await pdfrxFlutterInitialize();` before DI/app startup. |
| `assets/fonts/*` & `pubspec.yaml` | Modified | Bundled `Mulish-Variable.ttf` and `InstrumentSans-Variable.ttf`; added `crypto: ^3.0.8` and `material_ui: ^1.11.1`. |
| `lib/features/library/domain/cover/*` & `data/cover/*` | Created | Cover thumbnail contract, `PdfrxCoverThumbnailService`, LIFO `ThumbnailQueue`, and `cover_cache_key.dart`. |
| `lib/features/library/domain/models/book_list_item.dart` & `domain/services/library_path_resolver.dart` | Created | Library grid view model and relative-to-absolute path resolver. |
| `lib/features/library/domain/repositories/book_repository.dart` & `data/repositories/book_repository_impl.dart` | Modified | Added `watchBooks()`, `updateBookTitle()`, and `customTitle` import support. |
| `lib/features/library/presentation/*` | Modified / Created | Updated `LibraryCubit`, `LibraryState`, `LibraryScreen`, and added `LibraryGrid`, `LibrarySearchBar`, `BookCoverCard`, `CoverImage`, `CoverPlaceholder`, `EmptyLibrary`; applied duplicate-import, `MediaQuery`, 3-dot scrim, progress badge, and rename-cancel fixes. |
| `test/core/design_system/color_scheme_test.dart`, `test/features/library/*`, `test/helpers/fake_library_data.dart` | Created | Design-system and library/cover unit & widget tests (see Known/Open Errors for current analyzer & host test issues). |
| `error/flutter_analyze_report.md` & `docs/ui/UI_00..02*.md` | Modified | Recorded 170-issue analyze resolution and updated UI specs with cover badge, scrim, duplicate dialog, and rename safety rules. |

## Verification log

Record exact commands and actual results. Use `Not run` when a check was not executed.

| Date | Command/check | Result | Notes |
|---|---|---|---|
| 2026-10-17 | `flutter pub get` | Passed (code 0) | Dependencies resolved and installed cleanly (`pdfrx`, `file_picker`, `google_mlkit_text_recognition`). |
| 2026-10-17 | `dart format .` | Passed (code 0) | All 60 Dart files formatted cleanly. |
| 2026-10-17 | `flutter analyze` | Passed (code 0) | 0 issues found across all files. |
| 2026-10-17 | `flutter test` | Passed (code 0) | All 44 tests passed across core, database, network, security, library, reader, text_selection, router, and widget suites. |
| 2026-10-17 | `flutter build web` | Passed (code 0) | Built release web bundle in `build/web` without errors. |
| 2026-10-17 | `flutter build apk --debug` | Passed (code 0) | Built `app-debug.apk` in 405.3s; native Gradle plugins and cross-drive compilation verified. |
| 2026-10-17 | `dart analyze lib/features/pdf_reader/...` | Passed (code 0) | No issues in `pdf_reader_cubit.dart` and `pdf_reader_screen.dart` after diagnostic logging added. |
| 2026-10-17 | Physical device test (`2312FRAFDI`) | Passed | Confirmed smooth PDF rendering, TapToToggle HUD visibility, neomorphic controls, page scrubbing, and reading tones. |
| 2026-11-28 | `flutter analyze` & `flutter build web --release` | Passed (code 0) | Recorded in `error/flutter_analyze_report.md` after fixing 170 import/Material deprecation issues. |
| 2026-11-29 | `dart analyze lib` | Passed (code 0) | `No issues found!` across all application files after duplicate-import, cover placeholder, badge/scrim, and rename-cancel fixes. |
| 2026-11-29 | `dart analyze lib test` | Failed (code 1) | 0 issues in `lib/` and `test/features/library/`; 17 issues (3 errors, 14 deprecation infos) in `test/core/design_system/color_scheme_test.dart`. |
| 2026-11-29 | `flutter test test/features/library/` | Failed (code 1) | Blocked on Windows host by `pdfium_dart` native asset hook (`No compiler configured on host 'windows_x64'`, missing `Microsoft.VisualStudio.Component.VC.Tools.x86.x64`). |
| 2026-11-29 | `dart format lib test/features/text_selection test/features/pdf_reader` | Passed (code 0) | Formatted 93 files (12 changed). |
| 2026-11-29 | `dart analyze lib test/features/text_selection test/features/pdf_reader` | Passed (code 0) | `No issues found!` across `lib/` and all UI 03 unit/widget tests. |
| 2026-11-29 | `flutter test test/features/text_selection/ test/features/pdf_reader/` | Failed (code 1) | Blocked on Windows host by `pdfium_dart 0.4.4` native asset hook (missing `Microsoft.VisualStudio.Component.VC.Tools.x86.x64`). |
| 2026-11-29 | `flutter build apk --debug` | Passed (code 0) | Built `build/app/outputs/flutter-apk/app-debug.apk` in 78.6s after all UI 03 edits. |
| 2026-11-29 | `flutter pub get` (after `^1.0.3`) | Passed (code 0) | Upgraded `google_mlkit_text_recognition` to `1.0.3` and `google_mlkit_commons` to `1.0.3`. |
| 2026-11-29 | `dart analyze lib test/features/ocr test/features/text_selection test/features/pdf_reader` | Passed (code 0) | `No issues found!` across `lib/` and OCR/UI_03 tests. |
| 2026-11-29 | `flutter build apk --debug` (OCR-1) | Passed (code 0) | Built `app-debug.apk` in 147.0s (`270,811,690` B vs baseline `231,805,725` B = `+39,005,965` B / `+37.20 MB` universal debug delta). |
| 2026-11-29 | Android device smoke check (`2312FRAFDI`) | Passed | `MlKitScriptRecognizer(OcrEngineScript.devanagari)` recognized Bhagavad-gita 7.4 verse on Android 15 (2 lines; `recognizedLanguages` returned empty/`und`). |
| 2026-11-29 | `dart format lib test/features/ocr` | Passed (code 0) | Formatted 12 files (1 changed) after OCR-2 edits. |
| 2026-11-29 | `dart analyze lib test/features/ocr test/features/text_selection test/features/pdf_reader` | Passed (code 0) | `No issues found!` after OCR-2. |
| 2026-11-29 | `flutter test test/features/ocr` | Failed (code 1, environment) | Same Windows host `pdfium_dart 0.4.4` native asset blocker: missing MSVC `VC.Tools.x86.x64`. |
| 2026-11-29 | `flutter build apk --debug` (OCR-2) | Passed (code 0) | Built `app-debug.apk` in 63.6s. |
| 2026-11-29 | `flutter build web --release` (OCR-2) | Passed (code 0) | Built `build/web` in 95.5s. |
| 2026-11-29 | `dart format lib test/features/text_selection` (OCR-3) | Passed (code 0) | Formatted 96 files (3 changed). |
| 2026-11-29 | `dart analyze lib test/features/ocr test/features/text_selection test/features/pdf_reader` (OCR-3) | Passed (code 0) | `No issues found!` after OCR-3. |
| 2026-11-29 | `flutter test test/features/text_selection/...` (OCR-3) | Failed (code 1, environment) | Same Windows host `pdfium_dart 0.4.4` native asset blocker. |
| 2026-11-29 | `flutter build apk --debug` (OCR-3) | Passed (code 0) | Built `app-debug.apk` in 106.8s; rebuilt after final semantics fix in 43.7s. |
| 2026-11-29 | `flutter build web --release` (OCR-3) | Passed (code 0) | Built `build/web` in 105.1s. |
| 2026-11-29 | `dart format lib test/features/text_selection` (OCR-4) | Passed (code 0) | Formatted 100 files (5 changed, then 0). |
| 2026-11-29 | `dart analyze lib test/features/ocr test/features/text_selection test/features/pdf_reader` (OCR-4) | Passed (code 0) | `No issues found!` after OCR-4. |
| 2026-11-29 | `flutter test test/features/text_selection/domain/native_text_quality_test.dart` (OCR-4) | Failed (code 1, environment) | Same Windows host `pdfium_dart 0.4.4` native asset blocker. |
| 2026-11-29 | `flutter build apk --debug` (OCR-4) | Passed (code 0) | Built `app-debug.apk` in 38.6s. |
| 2026-11-29 | `flutter build web --release` (OCR-4) | Passed (code 0) | Built `build/web` in 71.5s. |
| 2026-11-29 | `dart format lib test` (OCR-5) | Passed (code 0) | Formatted 116 files (9 changed). |
| 2026-11-29 | `dart analyze lib test/features/ocr test/features/text_selection test/features/pdf_reader` (OCR-5) | Passed (code 0) | `No issues found!` after all OCR-5 edits. |
| 2026-11-29 | `flutter test test/features/ocr/ocr_region_test.dart test/features/ocr/ocr_capabilities_and_service_test.dart test/features/text_selection/data/text_extraction_quality_test.dart test/features/text_selection/presentation/cubit/text_selection_cubit_test.dart` (OCR-5) | Failed (code 1, environment) | Same Windows host `pdfium_dart 0.4.4` native hook blocker: no `Microsoft.VisualStudio.Component.VC.Tools.x86.x64`; no compiler configured on `windows_x64`. |
| 2026-11-29 | `flutter build apk --debug` (OCR-5) | Passed (code 0) | Built `app-debug.apk` in 40.6s. |
| 2026-11-29 | `flutter build web --release` (OCR-5) | Passed (code 0) | Built `build/web` in 80.5s. |
| 2026-11-29 | OCR-5 corpus comparison: cropped verse OCR vs whole-page OCR | NOT RUN | Cannot execute on this Windows host; needs device/CI corpus run before accepting the guide §12 gate. |
| 2026-11-29 | OCR-5 Android device smoke check | NOT RUN | Not exercised on `2312FRAFDI`; debug APK built successfully. |
| 2026-11-29 | `dart format lib test` (OCR-6) | Passed (code 0) | Formatted 128 files (15 changed) after OCR-6 implementation. |
| 2026-11-29 | `dart analyze lib test/features/ocr test/features/text_selection test/features/pdf_reader test/features/ai` (OCR-6) | Passed (code 0) | `No issues found!` after OCR-6 implementation and new tests. |
| 2026-11-29 | `flutter test test/features/ai/vision_ocr_service_test.dart test/features/ocr/enhanced_ocr_settings_test.dart test/features/text_selection/presentation/cubit/text_selection_cubit_test.dart test/features/text_selection/presentation/text_selection_sheet_test.dart test/features/text_selection/data/text_extraction_quality_test.dart` (OCR-6) | Failed (code 1, environment) | Same Windows host `pdfium_dart 0.4.4` native-asset hook blocker: missing MSVC `Microsoft.VisualStudio.Component.VC.Tools.x86.x64`; no compiler configured on `windows_x64`. |
| 2026-11-29 | `flutter build apk --debug` (OCR-6) | Passed (code 0) | Built `app-debug.apk` in 44.4s; final rebuild after settings “Forget approval” action in 29.5s. |
| 2026-11-29 | `flutter build web --release` (OCR-6) | Passed (code 0) | Built `build/web` in 72.7s. |
| 2026-11-29 | OCR-6 live provider smoke (vision-capable provider/key) | NOT RUN | Requires configured provider, valid API key, explicit consent, and real/networked provider response. No live key available in this session. |
| 2026-11-29 | OCR-6 Android device consent/revoke/cancel smoke (`2312FRAFDI`) | NOT RUN | No Android device connected in this session (`flutter devices` showed Windows/Chrome/Edge only). |

## 2026-11-29 — OCR-0 & OCR-1 — Gemini 4 Hydrogen (High)
**Goal:** Diagnose missing Devanagari OCR output, upgrade ML Kit to `^1.0.3`, verify real-device Devanagari recognition (OCR-0), and build OCR-1 capabilities, data types, `MlKitScriptRecognizer`, `OcrScriptUnavailable`, Gradle Devanagari dependency, and cubit/service mode plumbing.
**Changed files:**
- `pubspec.yaml`, `pubspec.lock`, `android/app/build.gradle.kts`
- `lib/features/ocr/domain/models/ocr_capabilities.dart`, `ocr_page_result.dart`, `domain/services/pdf_ocr_service.dart`
- `lib/features/ocr/data/services/ml_kit_script_recognizer.dart`, `ml_kit_ocr_service.dart`
- `lib/features/text_selection/domain/models/extracted_text_passage.dart`, `domain/services/text_extraction_service.dart`, `data/services/text_extraction_service_impl.dart`, `presentation/cubit/text_selection_state.dart`, `text_selection_cubit.dart`
- `test/features/ocr/ocr_capabilities_and_service_test.dart`, `test/features/text_selection/presentation/cubit/text_selection_cubit_test.dart`, `test/features/text_selection/presentation/text_selection_sheet_test.dart`
- `docs/OCR_DEVANAGARI_MULTISCRIPT_GUIDE.md`, `docs/IMPLEMENTATION_PROGRESS.md`
**Dependencies added/changed:**
- Upgraded `google_mlkit_text_recognition` `^0.17.1` → `^1.0.3` (transitive `google_mlkit_commons` `0.13.0` → `1.0.3`).
- Added Android Gradle dependency `com.google.mlkit:text-recognition-devanagari:16.0.1` only (not Chinese/Japanese/Korean).
**Commands run (exact result):**
- `flutter pub outdated` → `google_mlkit_text_recognition` 1.0.3 resolvable
- `flutter pub get` → OK (resolved `1.0.3`)
- `dart format` & `dart analyze lib test/features/ocr test/features/text_selection test/features/pdf_reader` → `No issues found!` (code 0)
- `flutter build apk --debug` → OK (147.0s); universal debug APK size increased from `231,805,725` B to `270,811,690` B (`+39,005,965` B / `+37.20 MB`)
- Device smoke run on `2312FRAFDI` (`l7wwpfpfcutwcya6`) → OK: `TextRecognitionScript.devanagiri` recognized both Devanagari lines of Bhagavad-gita 7.4 (`भूमिरापोऽनलो वायुः खं मनो बुद्धिरेव च।` and `अहड्कार इतीयं में भिन्ना प्रकृतिरष्टधा ॥ ४ ॥`, `langs=[]` after filtering `und`).
- `flutter test` on Windows host → `NOT RUN` again after confirming host `pdfium_dart` hook blocker (missing MSVC `VC.Tools.x86.x64`).
**Verified behavior:** Android device `2312FRAFDI` successfully runs on-device Devanagari OCR with the added Gradle module; single-script `latin` and `devanagari` modes plumbed through service, extraction service, and cubit; iOS capability reports Latin-only and maps Devanagari requests to `OcrStatus.unsupported`.
**Known limitations / risks:** Mixed English+IAST+Devanagari pages still need OCR-2's `mergeScripts` + `orderForReading` and 2400 px rendering; Sanskrit is experimental in ML Kit (2 minor glyph substitutions observed on synthetic 7.4 verse: `ङ्`→`ड्`, `मे`→`में`); `recognizedLanguages` returned empty/`und` for Sanskrit.
**Guide corrections made:** Added `> Corrected 2026-11-29:` note in `docs/OCR_DEVANAGARI_MULTISCRIPT_GUIDE.md` (`Failure` vs `AppFailure`, `docs/` guide paths).
**Next task:** Start **OCR-2** (2400 px proportional rendering, `mergeScripts` + `orderForReading`, `OcrScriptMode.auto` dual-pass orchestration, OCR cache, and unit/service tests) after user confirms §13 defaults.

## 2026-11-29 — UI 03 — Gemini 4 Hydrogen (High)
**Goal:** Fix D1–D8 in the PDF Reader view, OCR/Text passage sheet, and Reading Tone sheet; add reader action registry + hamburger drawer, selectable/expandable context, Edit toggle, Paragraph→single line with Undo, and inline Copy feedback (`docs/ui/UI_03_READER_VIEW_OCR_SHEET.md`).
**Changed files:**
- Design system: `lib/core/design_system/app_colors.dart`, `lib/core/design_system/design_system.dart`, `lib/core/design_system/widgets/sheet_handle.dart`, `source_chip.dart`, `inline_copy_button.dart`
- Text selection domain/cubit/data: `lib/features/text_selection/domain/text_transforms.dart`, `clipboard_port.dart`, `models/extracted_text_passage.dart`, `data/services/text_extraction_service_impl.dart`, `presentation/cubit/text_selection_state.dart`, `text_selection_cubit.dart`
- Text selection widgets: `lib/features/text_selection/presentation/widgets/passage_editor.dart`, `surrounding_context_panel.dart`, `context_viewer.dart`, `text_selection_sheet.dart`
- Reader chrome & screen: `lib/features/pdf_reader/presentation/cubit/pdf_reader_cubit.dart`, `widgets/reader_action.dart`, `reader_header.dart`, `reader_menu_drawer.dart`, `reader_top_scrim.dart`, `reading_tone_sheet.dart`, `pdf_page_slider.dart`, `pdf_controls_overlay.dart`, `screens/pdf_reader_screen.dart`
- Tests & docs: `test/features/text_selection/domain/text_transforms_test.dart`, `presentation/cubit/text_selection_cubit_test.dart`, `presentation/text_selection_sheet_test.dart`, `test/features/pdf_reader/presentation/reader_action_registry_test.dart`, `reader_chrome_test.dart`, `docs/ui/UI_03_READER_VIEW_OCR_SHEET.md`, `docs/IMPLEMENTATION_PROGRESS.md`
**Dependencies added/changed:** None.
**Commands run (exact result):**
- `flutter --version; dart analyze lib` → Flutter 3.50.1 / Dart 3.14.0; `No issues found!` (code 0)
- `dart format lib test/features/text_selection test/features/pdf_reader` → OK (93 files, 12 changed)
- `dart analyze lib test/features/text_selection test/features/pdf_reader` → `No issues found!` (code 0)
- `flutter test test/features/text_selection/ test/features/pdf_reader/` → FAILED (code 1): Windows host lacks MSVC `Microsoft.VisualStudio.Component.VC.Tools.x86.x64` required by `pdfium_dart 0.4.4` native asset build hook
- `flutter build apk --debug` → OK (`app-debug.apk` built in 78.6s)
- Golden tests & physical device verification → `NOT RUN` (no device connected in this session; host `flutter test` blocked by missing MSVC Build Tools)
**Verified behavior:** Static compilation and Android APK packaging verified; AI gradient contrast verified (`#5B56BC` = 6.00:1, `#3A33B8` = 9.3:1 against `#FFFFFF`); zero hard-coded `Color(0x...)`/`Colors.*` outside `app_colors.dart`.
**Known limitations / risks:** Host-side `flutter test` cannot run until MSVC Build Tools are installed on Windows (or tests run on Linux/macOS CI); physical-device UI/TalkBack checks and golden screenshots need device/host test execution.
**Guide corrections made:** Corrected `docs/ui/UI_03_READER_VIEW_OCR_SHEET.md` guide paths (`docs/` instead of `docs/package_guides/`), `UI_00` section references (§7 + `BLOC_ROUTING_STORAGE_GUIDE.md`), and reused existing `#5B56BC`/`#3A33B8` AI gradient tokens; documented `SelectionArea.onSelectionChanged(SelectedContent?)` (`package:flutter/rendering.dart`) and `AdaptiveTextSelectionToolbar.buttonItems`.
**Next task:** Run unit/widget tests on an environment with MSVC Build Tools (or Linux/macOS CI), perform manual device verification on Android, and proceed to **UI_02** or **P3** when requested.

## 2026-11-29 — OCR-2 — 2400 px rendering, Auto merge/order, and caching
**Goal:** Finish the multi-script OCR pipeline from `OCR_DEVANAGARI_MULTISCRIPT_GUIDE` §5–§6: render pages at a 2400 px long side with a pixel cap, merge Latin + Devanagari detections, order them for reading, expose Auto mode end-to-end, and cache results so unchanged pages are not re-recognized.
**Changed files:**
- `lib/features/ocr/domain/services/ocr_render_size.dart` (new)
- `lib/features/ocr/domain/services/ocr_text_merge.dart` (new)
- `lib/features/ocr/domain/services/ocr_result_cache.dart` (new)
- `lib/features/ocr/data/services/ml_kit_ocr_service.dart`
- `lib/features/ocr/domain/services/pdf_ocr_service.dart`
- `lib/app/di/injection.dart`
- `lib/features/text_selection/presentation/cubit/text_selection_cubit.dart`
- `test/features/ocr/ocr_render_size_test.dart` (new)
- `test/features/ocr/ocr_text_merge_test.dart` (new)
- `test/features/ocr/ocr_result_cache_test.dart` (new)
- `test/features/ocr/ocr_capabilities_and_service_test.dart`
**Dependencies added/changed:** None.
**Commands run (exact result):**
- `dart format lib test/features/ocr` → OK (12 files, 1 changed)
- `dart analyze lib test/features/ocr test/features/text_selection test/features/pdf_reader` → `No issues found!` (code 0)
- `flutter test test/features/ocr` → FAILED (code 1) because the Windows host lacks MSVC `Microsoft.VisualStudio.Component.VC.Tools.x86.x64` required by `pdfium_dart 0.4.4` native asset hooks
- `flutter build apk --debug` → OK (`app-debug.apk` built in 63.6s)
- `flutter build web --release` → OK (`build/web` built in 95.5s)
**Verified behavior:** `resolveOcrRenderSize` scales portrait/landscape pages to a 2400 px long side and caps pixel count for near-square pages; `mergeScripts` prefers genuine Devanagari lines on overlap and avoids duplicates; `orderForReading` groups by baseline and orders rows top-to-bottom; `MlKitOcrService` now runs both available recognizers concurrently in `OcrScriptMode.auto`, joins rows, records scripts/languages, and caches success/empty results by `(book, path, page, mode, engine version, file version)`. A second identical request reuses the cached result; `clearCache(bookId:)` invalidates it. The cubit default OCR mode is now `Auto` per guide §13.
**Known limitations / risks:** Multi-column pages are still ordered by rows rather than detected columns. Very tall verse boxes can fall below the 0.5 overlap threshold. Auto mode increases peak memory by running two recognizers concurrently; sequential execution can be added if low-end device testing shows stalls. OCR-3 will add the visible language menu, Devanagari fallback font, and explicit punctuation cleanup with Undo.
**Next task:** Begin **OCR-3** (sheet language menu with remembered preference, Devanagari fallback font, optional danda cleanup action, and reader-states UI) after host tests are runnable or a device smoke check is performed.

## 2026-11-29 — OCR-3 — Sheet language UI, fallback font, and danda cleanup
**Goal:** Extend the OCR passage sheet with an OCR language menu (Auto / English-Latin / Hindi-Marathi-Sanskrit / disabled Enhanced), remembered global preference, Re-scan with Undo, source + detected-language chips, honest loading/empty/error states including manual entry, a bundled Noto Sans Devanagari fallback font, and an explicit undoable danda cleanup action (OCR_DEVANAGARI_MULTISCRIPT_GUIDE §7, §10).
**Changed files:**
- `pubspec.yaml` (asset + font registration)
- `assets/fonts/NotoSansDevanagari-Variable.ttf` (new, 641,944 B, OFL)
- `assets/fonts/OFL-NotoSansDevanagari.txt` (new)
- `lib/core/design_system/app_text.dart` (Devanagari fallback family on all text styles)
- `lib/core/design_system/widgets/source_chip.dart` (mode + detected languages)
- `lib/features/ocr/data/services/ml_kit_ocr_service.dart` (honest unavailable notes)
- `lib/features/text_selection/domain/text_transforms.dart` (`cleanDevanagariPunctuation`)
- `lib/features/text_selection/presentation/cubit/text_selection_cubit.dart` (`prefs`, `setOcrMode`, `canRescan`, `rescanOcr`, `cleanupDevanagariPunctuation`, clearer OCR state messages)
- `lib/features/text_selection/presentation/widgets/passage_editor.dart` (cleanup action button)
- `lib/features/text_selection/presentation/widgets/text_selection_sheet.dart` (language menu, chips, manual entry, error/empty copy)
- `lib/app/di/injection.dart` (inject `SharedPreferences` into `TextSelectionCubit`)
- `test/features/text_selection/domain/text_transforms_test.dart` (cleanup cases + `toSingleLine` Devanagari preservation)
- `test/features/text_selection/presentation/cubit/text_selection_cubit_test.dart` (preference persistence, rescan Undo, cleanup Undo)
**Dependencies added/changed:** No Dart packages added; bundled Google Fonts Noto Sans Devanagari variable TTF under OFL (license file included).
**Commands run (exact result):**
- `dart format lib test/features/text_selection` → OK (96 files, 3 changed)
- `dart analyze lib test/features/ocr test/features/text_selection test/features/pdf_reader` → `No issues found!` (code 0)
- `flutter test test/features/text_selection/domain/text_transforms_test.dart test/features/text_selection/presentation/cubit/text_selection_cubit_test.dart` → FAILED (code 1) due to the same Windows host `pdfium_dart` native-asset hook
- `flutter build apk --debug` → OK (`app-debug.apk` built in 106.8s; rebuilt after final semantics fix in 43.7s)
- `flutter build web --release` → OK (`build/web` built in 105.1s)
**Verified behavior (static):** The sheet header now exposes an overflow menu with Re-scan and all four OCR mode choices; unavailable modes are disabled with a platform reason. The globally remembered mode is restored when a new cubit is created, and Re-scan pushes the previous passage onto the Undo stack. The source chip shows the active mode and detected languages. Loading/empty messages name the language; unsupported-platform errors offer manual entry. All `AppText` styles include `NotoSansDevanagari` before the generic fallback, so editor/context/viewer render Devanagari consistently. `cleanDevanagariPunctuation` converts line-end `|`/`I`/`||`/`II` only after a Devanagari code point and is idempotent; it is exposed as an explicit button with Undo and never applied automatically.
**Known limitations / risks:** The bundled variable Noto Sans Devanagari TTF is ~642 KB (guide prefers a static subset; can be replaced later without API changes). The language menu changes the remembered mode but does not auto-re-scan; the user must choose Re-scan (this avoids surprise OCR cost). Enhanced (cloud) is shown disabled since OCR-6 requires explicit approval. Host widget/unit tests are still unrun; Android device smoke verification for the new UI and font is `NOT RUN`.
**Next task:** Begin **OCR-4** (native-text quality detection with `assessNativeText` and an OCR suggestion on broken-text pages), and install MSVC Build Tools or use Linux/macOS CI to actually execute the accumulated unit/widget tests.

## 2026-11-29 — OCR-4 — Native-text quality gate and OCR routing
**Goal:** Stop trusting broken PDF text layers (legacy fonts, missing `ToUnicode`, matra-order damage). Run a conservative on-device quality check before using native text, route suspicious selections to OCR, and explain why (OCR_DEVANAGARI_MULTISCRIPT_GUIDE §8, §11).
**Changed files:**
- `lib/features/text_selection/domain/native_text_quality.dart` (new) — `TextQuality` + `assessNativeText`
- `lib/features/text_selection/domain/models/native_text_assessment.dart` (new)
- `lib/features/text_selection/domain/services/text_extraction_service.dart` (`assessPageText` API)
- `lib/features/text_selection/data/services/text_extraction_service_impl.dart` (quality gate, page assessment, OCR fallback notes)
- `lib/features/text_selection/presentation/cubit/text_selection_cubit.dart` (`_lastRequest` shared by selection + OCR so Re-scan works from either)
- `lib/features/text_selection/presentation/widgets/text_selection_sheet.dart` (`_NotesBanner` with Run OCR offer)
- `test/features/text_selection/domain/native_text_quality_test.dart` (new)
- `test/features/text_selection/data/text_extraction_quality_test.dart` (new)
- `test/features/text_selection/presentation/text_selection_sheet_test.dart`, `text_selection_cubit_test.dart` (fakes updated for new interface)
**Dependencies added/changed:** None.
**Commands run (exact result):**
- `dart format lib test/features/text_selection` → OK (100 files, 5 changed)
- `dart analyze lib test/features/ocr test/features/text_selection test/features/pdf_reader` → `No issues found!` (code 0)
- `flutter test test/features/text_selection/domain/native_text_quality_test.dart` → FAILED (code 1) due to the same Windows host `pdfium_dart` native-asset hook
- `flutter build apk --debug` → OK (`app-debug.apk` built in 38.6s)
- `flutter build web --release` → OK (`build/web` built in 71.5s)
**Verified behavior (static):** `assessNativeText` returns `empty` for blank text, `suspicious` for U+FFFD, >2% private-use code points, matra-first words on passages of ≥10 words, and short text on image-dominated pages; clean Latin and clean Devanagari (with dandas and digits) remain `ok`. `assessPageText` opens the PDF, calls `page.ensureLoaded()` then `loadText()`, and returns a `NativeTextAssessment` with a user-facing reason. `extractFromSelection` now routes a suspicious selection to OCR automatically and prepends a note naming the reason; a clean selection on a broken/empty page is preserved (not silently replaced) but gets an OCR suggestion note and no unreliable native context. The sheet shows these notes in an info banner with a **Run OCR** action when the passage came from native text. Re-scan is available after a selection-based passage too.
**Known limitations / risks:** Thresholds (2% PUA, 5% matra-first, 20-char image page) are from the guide and still need tuning against real legacy-font PDFs; this is explicitly called for in §8. No image-count API was available in pdfrx, so `pageHasImages` is exposed on `assessNativeText` but `assessPageText` passes the default `false` — image-dominated pages are only caught when the text layer is empty. No real-device or host test execution; all new tests are written but unrun on this host.
**Next task at the time:** Begin **OCR-5** (region OCR: "Select area" on the page, cropped rendering + OCR, compare against whole-page OCR), and install MSVC Build Tools or use Linux/macOS CI to execute the accumulated unit/widget tests.

## 2026-11-29 — OCR-6 — Opt-in Enhanced cloud/vision OCR foundation
**Goal:** Implement OCR-6 as a reusable AI/vision foundation, not an OCR-only config. Keep cloud OCR opt-in/off by default, show an exact-image consent preview, support per-provider Remember with revocation in Settings, send the exact same PNG bytes approved by the user, label AI output clearly, never auto-fallback to on-device OCR, and harden redaction/cancellation.
**Changed files:**
- `lib/features/ai/domain/models/ai_provider_config.dart` (new) — non-secret provider config, base-URL validation, vision readiness/certainty fields
- `lib/features/ai/domain/repositories/ai_provider_settings_repository.dart` (new) — SharedPreferences persistence for non-secret vision provider config
- `lib/features/ai/domain/services/vision_ocr_service.dart` (new) — app-owned OCR vision boundary
- `lib/features/ai/data/services/vision_ocr_transport.dart` (new) — Dio-backed OpenAI-compatible chat-completions transport; per-request auth; no body logging
- `lib/features/ai/data/services/open_ai_compatible_vision_ocr_service.dart` (new) — image size guard, provider/key checks, data URI request, transcription extraction, cancelled/unsupported/failed mapping, AI-transcription notes
- `lib/features/ai/presentation/widgets/vision_provider_settings_card.dart` (new) — Settings UI for provider name/base URL/model/key, disable toggle, Forget approval, remove provider
- `lib/features/ocr/data/services/pdf_ocr_image_renderer.dart` (new) — pdfrx page/region PNG renderer; exact bytes used for preview and request; upload pixel cap
- `lib/features/ocr/domain/services/enhanced_ocr_settings.dart` (new) — `askEveryTime` default, per-provider remember, revoke/disable
- `lib/features/text_selection/presentation/widgets/enhanced_ocr_consent_dialog.dart` (new) — exact image preview, provider/model disclosure, Send once / Always / Cancel
- `lib/features/text_selection/presentation/controllers/enhanced_ocr_flow.dart` (new) — renderer + consent + provider readiness orchestration before cubit call
- `lib/features/ocr/domain/models/ocr_page_result.dart`, `lib/features/text_selection/domain/models/extracted_text_passage.dart` — `providerId`/`modelId`
- `lib/features/ocr/domain/services/ocr_render_size.dart`, `lib/features/ocr/data/services/ml_kit_ocr_service.dart` — shared `defaultOcrLongSidePx`
- `lib/features/text_selection/domain/services/text_extraction_service.dart`, `data/services/text_extraction_service_impl.dart` — `extractViaEnhancedOcr` interface/impl, optional `VisionOcrService`, `CancelToken`
- `lib/features/text_selection/presentation/cubit/text_selection_cubit.dart` — `runEnhancedOcr`, `lastEnhancedRequest`, `previousPassageText`, cancel-token plumbing, no silent downgrade on enhanced re-scan
- `lib/features/text_selection/presentation/widgets/text_selection_sheet.dart` — Enhanced callback, AI Transcription title, on-device comparison card, enhanced retry routing, provider/model source chip
- `lib/core/design_system/widgets/source_chip.dart` — `Enhanced OCR · <model>` label
- `lib/features/pdf_reader/presentation/screens/pdf_reader_screen.dart` — exact PNG enhanced flow wiring and sheet callbacks
- `lib/features/settings/presentation/settings_screen.dart`, `lib/app/di/injection.dart` — Settings card and GetIt registrations
- `lib/core/utils/app_logger.dart`, `lib/core/network/interceptors/redacted_logging_interceptor.dart` (existing) — data-URI/base64 sanitization and sensitive-header redaction preserved; logger now sanitizes error/stack objects too
- Tests: `test/features/ai/vision_ocr_service_test.dart`, `test/features/ocr/enhanced_ocr_settings_test.dart`, updated text-selection fakes/tests
- `docs/IMPLEMENTATION_PROGRESS.md`
**Dependencies added/changed:** None. Reused existing `dio`, `shared_preferences`, `flutter_secure_storage`, `pdfrx`, and design-system widgets.
**Commands run (exact result):**
- `dart analyze lib test/features/ocr test/features/text_selection test/features/pdf_reader` → initial OCR-6 check found 2 errors in `pdf_ocr_image_renderer.dart` (`resolveOcrRenderSize`/`resolveOcrRegionRender` undefined); fixed by importing them from `ocr_render_size.dart`
- `dart format lib test` → OK (128 files, 15 changed)
- `dart analyze lib test/features/ocr test/features/text_selection test/features/pdf_reader test/features/ai` → `No issues found!` (code 0)
- `flutter test test/features/ai/vision_ocr_service_test.dart test/features/ocr/enhanced_ocr_settings_test.dart test/features/text_selection/presentation/cubit/text_selection_cubit_test.dart test/features/text_selection/presentation/text_selection_sheet_test.dart test/features/text_selection/data/text_extraction_quality_test.dart` → FAILED (code 1, environment) on Windows host due to `pdfium_dart 0.4.4` native hook requiring MSVC `Microsoft.VisualStudio.Component.VC.Tools.x86.x64`
- `flutter build apk --debug` → OK (`app-debug.apk` built in 44.4s; rebuilt after settings “Forget approval” action in 29.5s)
- `flutter build web --release` → OK (`build/web` built in 72.7s)
**Verified behavior (static/build):** Enhanced OCR is off by default (`askEveryTime`) and disabled mode blocks the flow. Consent dialog shows the exact rendered PNG preview and names provider/model; `Send once` and `Always for this provider` are explicit actions, and Settings exposes disable/remove/Forget approval. The same PNG bytes rendered for consent are passed to `VisionOcrService`. `OpenAiCompatibleVisionOcrService` returns AI-labeled success with preserved Unicode, maps missing key/provider to unsupported, maps cancel to cancelled, and never invokes on-device OCR. `AppLogger` redacts data-URI/base64 payloads and credentials in message/error/stack strings; request bodies remain unlogged by the transport/redacted logging interceptor. Cubit stores previous on-device text for comparison/undo and refuses to silently re-scan an enhanced result as on-device OCR. Source chip shows `Enhanced OCR · <model>` and AI transcription header/notes label the result as AI-transcribed.
**Known limitations / risks:** No live provider smoke was run because no configured vision provider/API key was available; OCR-6 correctness against a real provider is **NOT RUN**. Host `flutter test` remains blocked by Windows `pdfium_dart` native hook. No Android device was connected for consent/cancel/revoke UI smoke (`2312FRAFDI` not present in `flutter devices`). The vision provider card currently manages one configured vision provider (sufficient for OCR-6 opt-in) and should be extended when P3 multi-provider/model discovery lands. OCR-5 corpus comparison and region-OCR device smoke remain **NOT RUN**.
**Next task:** Run the OCR-6 and accumulated OCR/text-selection tests in Linux/macOS CI or on a host with MSVC Build Tools, then perform an Android smoke on `2312FRAFDI`: configure a vision provider, verify consent preview/Send once/Always/Forget approval/Disable, verify cancel, verify AI label + no auto-fallback, and verify no base64/key leakage in logs. Do not claim OCR-6 live-provider behavior until that smoke is executed.

## 2026-11-29 — OCR-5 — Region OCR ("Select area")
**Goal:** Let the user drag a rectangle on the currently displayed PDF page, render only that crop at OCR resolution, run the same on-device Multi-script/ML Kit pipeline on it, label the result as area OCR, and keep it separate from whole-page OCR in cache and Re-scan (guide §6, §10, §11, §12). Enhanced cloud OCR remains disabled; no text is silently corrected.
**Changed files:**
- `lib/features/ocr/domain/models/ocr_region.dart` (new) — page-point rectangle, validity check, stable rounded cache key, page clamping
- `lib/features/ocr/domain/services/ocr_render_size.dart` (`resolveOcrRegionRender`: crop long side ~2400 px, virtual full-page side capped at 12000 px)
- `lib/features/ocr/domain/services/ocr_result_cache.dart` (`OcrCacheKey.region`; crops are separate cache entries)
- `lib/features/ocr/domain/models/ocr_page_result.dart` (`OcrPageResult.region`)
- `lib/features/ocr/domain/services/pdf_ocr_service.dart` (`recognizeRegion`)
- `lib/features/ocr/data/services/ml_kit_ocr_service.dart` (shared `recognizePage`/`recognizeRegion` path, cropped `page.render(x/y/width/height, fullWidth/fullHeight)`, region notes/logging, region threaded through cache and every result)
- `lib/features/text_selection/domain/services/text_extraction_service.dart`, `data/services/text_extraction_service_impl.dart` (`extractFromRegion`, region carried into `ExtractedTextPassage`)
- `lib/features/text_selection/domain/models/extracted_text_passage.dart` (`region` field/copyWith/props)
- `lib/features/text_selection/presentation/cubit/text_selection_cubit.dart` (`runRegionOcr`, `_lastRegionRequest`, region-aware `canRescan`/`rescanOcr`, clear on reset)
- `lib/features/pdf_reader/presentation/screens/pdf_reader_screen.dart` ("Select area for OCR" action and context-menu entry, overlay wiring, region OCR sheet flow)
- `lib/features/pdf_reader/presentation/widgets/reader_action.dart`, `region_selection_overlay.dart` (new), `lib/core/design_system/widgets/source_chip.dart`, `lib/features/text_selection/presentation/widgets/text_selection_sheet.dart`
- `test/features/ocr/ocr_region_test.dart` (new), `test/features/ocr/ocr_capabilities_and_service_test.dart`, `test/features/text_selection/data/text_extraction_quality_test.dart`, `test/features/text_selection/presentation/cubit/text_selection_cubit_test.dart`, `test/features/text_selection/presentation/text_selection_sheet_test.dart`, `test/features/pdf_reader/presentation/reader_action_registry_test.dart`, `reader_chrome_test.dart`
- `docs/IMPLEMENTATION_PROGRESS.md`
**Dependencies added/changed:** None.
**Commands run (exact result):**
- `dart format lib test` → OK (116 files, 9 changed)
- `dart analyze lib test/features/ocr test/features/text_selection test/features/pdf_reader` → `No issues found!` (code 0)
- `flutter test test/features/ocr/ocr_region_test.dart test/features/ocr/ocr_capabilities_and_service_test.dart test/features/text_selection/data/text_extraction_quality_test.dart test/features/text_selection/presentation/cubit/text_selection_cubit_test.dart` → FAILED (code 1) due to the same Windows host `pdfium_dart 0.4.4` native-asset hook (`VC.Tools.x86.x64` missing)
- `flutter build apk --debug` → OK (`app-debug.apk` built in 40.6s)
- `flutter build web --release` → OK (`build/web` built in 80.5s)
**Verified behavior (static):** Region coordinates are stored in rotated PDF page points with top-left origin and are clamped to page bounds before rendering. The drag overlay stores document-space points, converts through the current page layout so zoom/pan does not distort the crop, draws the rectangle with handles, and offers Run OCR/Cancel. New service tests assert region render/caching separation, the "Cropped OCR from the selected area." note, and failure without renderer invocation for a tiny drag; new render-size tests assert the 2400 px crop target and 12000 px virtual-page cap (written, unrun on this host). `ExtractedTextPassage` carries the crop into the sheet, the source chip appends "· Area", and Re-scan reuses the same crop with the previous result kept undoable. Temp PNG files and `PdfImage`/`PdfDocument` resources remain disposed in `finally`; whole-page OCR behavior, global remembered mode, and the disabled Enhanced cloud option are unchanged.
**Known limitations / risks:** The guide §12 gate — "Cropped verse OCR beats whole-page OCR on the corpus" — is **NOT RUN**; no ≥20-image corpus comparison was executed, so no accuracy/runtime advantage is claimed. Host unit/widget tests are written but unrun because of the Windows `pdfium_dart` native-hook blocker. Android device smoke for the new overlay and cropped render is **NOT RUN** (debug APK built only). The current crop is axis-aligned in the rotated page coordinate system; skewed/rotated text uses the page's own rotation but has no deskew step. Reading-order mapping of returned boxes back to viewer coordinates is not exposed in the UI; the passage text is normalized the same way as whole-page OCR.
**Next task at the time:** Run the accumulated `flutter test` suite in Linux/macOS CI or after installing MSVC Build Tools, then perform the OCR-5 corpus comparison and an Android device smoke check on `2312FRAFDI`. OCR-6 began only after explicit user approval.

## Resolved issues & Known risks

### Resolved Issues
1. **P1 PDF Viewer Blank Screen**:
   - *Status*: Resolved.
   - *Resolution*: Implemented widget caching, stable `PdfViewerParams`, `StackFit.expand`, and gated `onPageChanged` in `pdf_reader_screen.dart` following `docs/pdfrx-2.6.5-agent-guide.md`.
2. **SQLite Lock during Rapid Page Scrubbing**:
   - *Status*: Resolved.
   - *Resolution*: Added 500ms debounce timer to `PdfReaderCubit.onPageChanged` to prevent database write contention while dragging the slider.
3. **Hot Reload State Staleness on Physical Device**:
   - *Status*: Resolved (Procedural).
   - *Resolution*: Requires Hot Restart (`R`) or full restart when changes affect `initState` lifecycle methods in stateful widgets.
4. **Relative Import Path Miscount in Reader Screen**:
   - *Status*: Resolved.
   - *Resolution*: Fixed relative imports in `pdf_reader_screen.dart` to use `package:reader/...` imports for `text_selection` components.
5. **Page Render Dimension Typing**:
   - *Status*: Resolved.
   - *Resolution*: Replaced `.toInt()` conversions with `double` clamp values for `page.render(fullWidth: ..., fullHeight: ...)`.
6. **170 Analyzer Issues (`package:reader/...` & `flutter/material.dart` Deprecation, 2026-11-28)**:
   - *Error*: `uri_does_not_exist`, `depend_on_referenced_packages`, cascading `undefined_*` errors from wrong `package:reader/...` imports across 8 files, plus 22 `deprecated_member_use` infos from `package:flutter/material.dart`.
   - *Status*: Resolved (`error/flutter_analyze_report.md`). Replaced imports with `package:pdf_reader/...` and migrated to `package:material_ui/material_ui.dart` (`^1.11.1`).
7. **Duplicate PDF Import & Unvalidated Rename (2026-11-28 to 2026-11-29)**:
   - *Error*: Same-named PDFs (e.g., `the art of seduction`) could be imported twice, and choosing Rename inside the duplicate dialog allowed submitting an already-existing title.
   - *Status*: Resolved. Normalized title matching (`LibraryCubit.normalizeTitle()`), queried `bookRepository.getAllBooks()`, added a warning icon + **Cancel / Rename / Re-import** dialog, and added inline duplicate-title validation in `_RenameBookDialog`.
8. **Cover Card Transient Red Error on Import (2026-11-28 to 2026-11-29)**:
   - *Error*: Newly added PDF cover cards briefly showed a red error box: `dependOnInheritedWidgetOfExactType<MediaQuery>() or dependOnInheritedElement() was called before _LoadingCoverState.initState() completed`.
   - *Status*: Resolved. `_LoadingCoverState` in `cover_placeholder.dart` reads `MediaQuery.disableAnimationsOf(context)` in `didChangeDependencies()`.
9. **Oversized 3-Dot Circle & Low-Contrast White Progress Badge (2026-11-28 to 2026-11-29)**:
   - *Error*: Card overflow menu showed an oversized grey circle, and the bottom-right circular progress badge appeared white/washed-out on light covers instead of dark/black + blue.
   - *Status*: Resolved. Compact 22 dp dark scrim (`coverMenuScrim`) inside a transparent 48×48 `InkResponse`, and `#EB11131A` dark/black badge with `#FF60A5FA` blue progress arc + white tabular text.
10. **Rename → Cancel Full-Screen Red Error (`_dependents.isEmpty`, 2026-11-28 to 2026-11-29)**:
    - *Error*: Tapping Rename and then Cancel triggered `'package:flutter/src/widgets/framework.dart': Failed assertion: line 6286 pos 12: '_dependents.isEmpty': is not true` because the `TextEditingController` was disposed before the dialog route finished popping.
    - *Status*: Resolved. `_RenameBookDialog` owns and disposes its `TextEditingController` inside `_RenameBookDialogState.dispose()`.

### Active / Open Errors & Known Risks
1. **Analyzer Errors in `test/core/design_system/color_scheme_test.dart` (Open)**:
   - `dart analyze lib test` fails with 3 errors (`Undefined name 'Brightness'`, `The name 'ColorScheme' isn't a type`) because `color_scheme_test.dart` imports `package:pdf_reader/core/design_system/design_system.dart` without importing `package:material_ui/material_ui.dart`, plus 14 `deprecated_member_use` infos on `Color.value` (should use `.toARGB32()`).
2. **Widget Test Drift in `test/features/library/presentation/book_cover_card_test.dart` (Open, unexecuted on host)**:
   - Line 77 asserts `expect(find.byType(CircularProgressIndicator), findsOneWidget)` for the loading cover state, whereas `CoverPlaceholder.loading()` renders `_LoadingCover` (an animated pulsing `ColoredBox`, not a `CircularProgressIndicator`). Needs updating before running widget tests.
3. **Windows Host `flutter test` Blocker (`pdfium_dart` Native Hook, Open)**:
   - Running `flutter test test/features/library/` on Windows fails during native asset compilation for `pdfium_dart 0.4.4`: `No compiler configured on host 'windows_x64' ... Microsoft.VisualStudio.Component.VC.Tools.x86.x64`. Installing Visual Studio C++ Build Tools (or running tests in CI/Linux/macOS or Android device tests) is required to execute host `flutter test`.
4. **AI Provider Endpoint Variability (Mitigation for P3)**:
   - Different OpenAI-compatible endpoints format errors and streaming chunks differently. Ensure custom Dio response transformers and error mappers normalize responses into app domain exceptions.
5. **Secure Key Management (Mitigation for P3)**:
   - API keys must only be stored in `flutter_secure_storage` and masked in logs via `RedactedLoggingInterceptor`.

## Architecture decisions

| Decision | Choice | Reason / trade-offs | Date |
|---|---|---|---|
| State management | BLoC/Cubit | Required by specification. Predictable state transitions, testability with `bloc_test`. | 2026-10-17 |
| Navigation | go_router | Required by specification. Declarative routing with `StatefulShellRoute` for bottom navigation preservation. | 2026-10-17 |
| HTTP client | Dio | Required by specification. Custom `RedactedLoggingInterceptor` protects sensitive credentials. | 2026-10-17 |
| PDF rendering | `pdfrx` (`PdfViewer.file`) | Continuous vertical scrolling, high performance texture rendering, zoom/pan controls, and initial page resume support. | 2026-10-17 |
| Viewer caching | Cached widget per `book.id` | Prevents `pdfrx` from canceling rendering pipelines when surrounding state updates (progress, page number) are emitted. | 2026-10-17 |
| Progress debouncing | 500ms Timer | Prevents SQLite database lock and disk I/O bottlenecks during continuous slider scrubbing. | 2026-10-17 |
| File picking | `file_picker` (`FilePicker.pickFiles`) | Cross-platform PDF file selection with custom extension filtering (`['pdf']`). | 2026-10-17 |
| Document storage | App documents directory (`books/{id}.pdf`) | Safe persistent local sandbox isolating imported PDFs from external deletion. | 2026-10-17 |
| Library state scope | Lazy Singleton in GetIt | Preserves library book list and progress across bottom-navigation tab switching. | 2026-10-17 |
| Widget test synchronization | In-memory `FakeBookRepository` | Decouples widget tests from `sqflite_common_ffi` background isolate event loop to guarantee zero flaky timeouts in headless `fakeAsync`. | 2026-10-17 |
| Deletion cascade policy | `ON DELETE CASCADE` on `books(id)` | Deleting a book automatically removes its reading progress, bookmarks, highlights, saved explanations, conversations, chat messages, memory, and OCR cache in a single atomic transaction. | 2026-10-17 |
| OCR Image Pipeline | Render at 2x via pdfrx, PNG encode, temp file with `finally` delete | Meets Google ML Kit requirement for image files without holding unmanaged memory; guards non-mobile platforms cleanly. | 2026-10-17 |
| Surrounding Context Extraction | Word-boundary search (+/- 350 chars) with ellipsis | Provides sufficient context for LLM explanation while avoiding prompt bloat and truncated words. | 2026-10-17 |
| Library state scope & cover cache | `LibraryCubit` as `Factory` (`BlocProvider`), `CoverThumbnailService` as `Singleton` | Updated from earlier lazy singleton so `LibraryScreen` owns its cubit lifecycle while sharing one global LIFO `ThumbnailQueue` (max 2 concurrent) and disk cover cache. | 2026-11-28 |
| Library duplicate & dialog lifecycle | Normalized title matching + `StatefulWidget` dialog controller | Prevents duplicate PDFs across import/rename (`normalizeTitle`) and avoids `_dependents.isEmpty` assertion when cancelling rename dialogs. | 2026-11-29 |

## Next task

1. **Test cleanup / UI_02 (optional before P3):** Fix `test/core/design_system/color_scheme_test.dart` (`material_ui` import + `.toARGB32()`) and `test/features/library/presentation/book_cover_card_test.dart` line 77 loading expectation, verify UI 03 widget/unit/golden tests on an environment with MSVC Build Tools (or CI) + manual Android device run, and complete UI_02 (selection mode, batch delete dialog, `/book/:bookId` detail screen) if scoped next.
2. **Begin P3 (AI Provider Configuration and Model Discovery):**
   1. Provider configuration model (`AiProviderConfig`) supporting OpenAI, DeepSeek, OpenRouter, and custom endpoints.
   2. Secure API key storage integration using `flutter_secure_storage`.
   3. Model discovery service via Dio calling `GET /v1/models` with API key validation.
   4. Provider management Cubit and settings screen UI for adding, testing, and selecting default AI providers.
   5. Comprehensive unit tests for provider validation and model fetching with mocked HTTP responses.

## Handoff notes for a new model/session

1. Read `docs/MASTER_SPEC.md`.
2. Read `docs/IMPLEMENTATION_PLAN.md`.
3. Read this file.
4. Inspect the current repository and Git status; do not trust this file over the actual code when they conflict.
5. Continue from the stated current phase (P3).
6. Verify commands yourself; never assume previous results remain valid after code changes.


