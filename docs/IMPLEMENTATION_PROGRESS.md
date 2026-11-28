# Implementation Progress

> This file is the persistent handoff between Antigravity sessions and different coding models. Update it after every phase. Record only work actually completed and verified.

## Current status

- **Current phase:** P2 Completed; UI_00, UI_01 & UI_03 (Reader View, Hamburger Menu, Text/OCR Passage Sheet, Reading Tone Sheet) Implemented; P3 & UI_02 Ready to begin
- **Overall status:** In Progress (P0, P1, P2, UI_00, UI_01, UI_03 Implemented; `dart analyze lib` clean, `app-debug.apk` built cleanly; UI_02 selection/detail & P3+ pending)
- **Last updated:** 2026-11-29 (UI 03 Reader View, hamburger action registry, OCR/Text passage sheet, expanded context viewer, Reading Tone sheet, and top scrim)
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
  - `google_mlkit_text_recognition`: ^0.17.1
  - `google_mlkit_commons`: 0.13.0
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
- Workspace & analyzer status: `dart analyze lib` passes with **0 issues** (`No issues found!`). `dart analyze lib test` reports **17 issues** (3 errors + 14 deprecation infos) exclusively in `test/core/design_system/color_scheme_test.dart`. Host `flutter test` is blocked on Windows by `pdfium_dart` requiring Visual Studio C++ Build Tools (`VC.Tools.x86.x64`).

## Phase checklist

- [x] P0 — Foundation
- [x] P1 — PDF library and reader
- [x] P2 — Text extraction and OCR
- [x] UI_00 — Folio Design System (`lib/core/design_system/`, fonts, `AppTheme`)
- [x] UI_01 — Library grid, cover thumbnail pipeline, and stabilization fixes
- [ ] UI_02 — Selection mode, batch delete confirmation dialog, and Book Detail screen (`/book/:bookId`)
- [x] UI_03 — PDF Reader view, hamburger action registry, OCR/Text passage sheet, expanded context viewer, Reading Tone sheet, and top scrim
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


