# UI/UX 01 — Library Screen: Book Grid with PDF Cover Thumbnails

**Status:** Spec for AI coding agent · **Reviewed:** 2026-11-28
**Depends on:** `PACKAGE_IMPLEMENTATION_GUIDE.md`, `BLOC_ROUTING_STORAGE_GUIDE.md`, `pdfrx-2.6.5-agent-guide.md`
**Reference:** two screenshots of "MJ PDF Reader" (Android, dark theme). They are a **layout/behavior reference only**. Do not copy its name, icons, or assets.

> Source-of-truth rule applies: installed `pdfrx` source + analyzer > pub.dev API docs > this file. Code here is illustrative. Items marked **(verify)** must be confirmed against the installed package before use.

---

## 1. Goal

A Library screen showing every imported PDF as a **book-cover card** (first page rendered as a thumbnail) in a responsive grid, with title below, quick actions, search, tabs, and an import button. Thumbnails must be fast, cached, memory-safe, and never block scrolling.

## 2. What the reference screenshots show (UI analysis)

| Element | Observed behavior | Our implementation |
|---|---|---|
| Top | Rounded **search bar** ("Search your library") with a **3-dot overflow** at its right | Material 3 `SearchBar`-style field + overflow menu (sort, view options, import) |
| Tabs | **Recent · Library · Folders**, selected tab in accent color with underline | `TabBar` (pinned). Recent = opened books by last-opened. Library = all. Folders = placeholder unless scoped in |
| Scroll behavior | Search bar disappears when scrolling down (screenshot 2 shows tabs only); tabs stay | `SliverAppBar(floating: true, snap: true)` for search + pinned tabs (see §7) |
| Grid | **3 columns** on phone, equal cards, ~12–14 dp gutters, ~16 dp side padding | `SliverGridDelegate` with columns derived from width (§7) |
| Cover | **Portrait ≈ 3:4**, rounded corners (~16 dp), thin outline, cover **cropped to fill** (e.g. a landscape/odd PDF page is cut) | `AspectRatio(3/4)`, `ClipRRect`, `BoxFit.cover`, **`alignment: Alignment.topCenter`** |
| Title | Below cover, up to **2 lines, ellipsis**, large readable size (~14–16 sp) | `maxLines: 2`, `TextOverflow.ellipsis` |
| Subtitle | Small relative time ("Today", "4 weeks ago") under some titles | Optional `lastOpenedAt` relative text (assumption, see §13) |
| Per-card menu | **3-dot vertical** icon at top-right of cover | Overflow button with its own tap target (improved: scrim for contrast, §8) |
| Progress badge | A **circular progress ring with a number** at bottom-right of some covers | Reading-progress badge (assumption: last page or percent, see §13) |
| FAB | Rounded-square **folder icon** FAB, bottom-right, dark-blue container | **Import PDF** FAB → file picker flow |
| Ignore | Left-edge gray panel handle, bottom-left black circular button, status bar | System/other-app overlays. **Do not implement.** |

Mixed content is normal: real book covers, scanned documents, bank statements, IDs. Many PDFs have no "cover design"; the first page is shown as is.

## 3. Review of the earlier "pdfrx thumbnail" answer (what to keep, what to fix)

| Claim / code in that answer | Verdict | Required fix |
|---|---|---|
| `pdfrx: ^3.1.0` "latest v3.x" | ❌ Not matching this project | Use the pinned/verified `pdfrx ^2.6.5` |
| Need `pdfrxFlutterInitialize()` for engine use | ✅ Correct *here* (we use `PdfDocument` directly, not only widgets) | Call in `main()`. Check analyzer whether it returns a `Future`; don't `await` a `void` |
| `PdfDocumentViewBuilder` + `PdfPageView` for page 1 | ✅ Valid for **few** items | Not used for the library grid (opens a document per card) |
| `page.render(fullWidth:, fullHeight:, backgroundColor: 0xFFFFFFFF)` | ✅ **Correct for the resolved version** (the earlier "compile error" claim was wrong) | `backgroundColor: 0xFFFFFFFF` (`int?`, AARRGGBB) |
| Hard-coded **BGRA** + `image` package to make JPEG | ⚠️ Manual pixel handling is still unnecessary; the resolved engine exposes BGRA8888 pixels and the `PdfImageExt.createImage()` extension converts them correctly. No `format` member exists in the resolved engine | Use `image.createImage()` → `ui.Image` → `toByteData(png)`; no `image` package |

> Corrected 2026-11-28: Verified against installed `pdfrx` 2.13.1 / `pdfrx_engine` 0.9.6 source (`pubspec.lock`: `pdfrx ^2.6.5` resolves to 2.13.1). `PdfPage.render.backgroundColor` is `int?` (AARRGGBB), not `Color?`; `0xFFFFFFFF` is valid and `const ui.Color(...)` would not compile. The `PdfImage.format` member mentioned in this section does not exist in engine 0.9.6; `pixels` is documented as BGRA8888 and `createImage()` is `PdfImageExt.createImage()` exported by `package:pdfrx/pdfrx.dart`.
| Cache key `pdfPath.hashCode` | ❌ `hashCode` is not guaranteed stable across runs; collisions; ignores file changes | Key = `bookId + contentHash + sizeBucket + version` |
| `getTemporaryDirectory()` | ⚠️ OS may purge it (fine for a regenerable cache, but must handle missing files) | Use a `covers/` subfolder in the cache dir; regenerate on miss |
| Each card opens its own PDF on build, no limit | ❌ 100 books ⇒ memory spikes, jank, battery | Global **queue with max 2 concurrent jobs**, newest-first, cancel when scrolled away |
| Fixed `targetWidth = 300` | ⚠️ Blurry on high-density phones, wasteful on low | Derive from cell width × devicePixelRatio, bucketed (256/384/512) |
| `catch → null` only | ⚠️ Password-protected, corrupt, 0-page, missing file all look the same | Typed result + distinct placeholders |
| `path.split('/')` for title, hard-coded dark colors, `childAspectRatio 0.62` | ⚠️ Breaks on Windows paths, ignores themes and text scaling | Use `book.title` from DB, theme tokens, `mainAxisExtent` computed from text scale |
| `Future` created in `initState` only | ⚠️ Stale when the widget is reused for another book | Handle `didUpdateWidget`; stable `ValueKey(book.id)` |
| Generate at grid time | ⚠️ First open of Library is slow | Generate **at import** (and lazily on miss) |

## 4. Verified pdfrx facts used here (pdfrx latest API docs)

> Corrected 2026-11-28: The resolved version is **pdfrx 2.13.1 / pdfrx_engine 0.9.6**, not 2.6.5. Signatures below are corrected against the installed pub-cache source. `pdfrxFlutterInitialize()` returns `Future<void>` (it can be `await`ed in `main()`). `getApplicationCacheDirectory()` exists in resolved `path_provider` 2.1.6.

- `PdfPage.render({int x = 0, int y = 0, int? width, int? height, double? fullWidth, double? fullHeight, int? backgroundColor, PdfAnnotationRenderingMode annotationRenderingMode = ..., PdfPageRenderCancellationToken? cancellationToken, ...}) → Future<PdfImage?>`. **The returned image must be disposed.** `backgroundColor` is an AARRGGBB `int?` (default white). `fullWidth/fullHeight` = virtual full-page size in pixels.
- `PdfPage.width` / `height` / `size` are in **points and already rotated**, so rotated first pages need no extra handling.
- `PdfPage.createCancellationToken()` exists for cancelling a render.
- `PdfImage` exposes `width`, `height`, `pixels` (BGRA8888 in engine 0.9.6), `dispose()`, and the extension `PdfImageExt.createImage()` → `Future<ui.Image>`. There is **no** `format` member in the resolved engine.
> Corrected 2026-11-28: Verified in installed `pdfrx_engine-0.9.6/lib/src/pdf_image.dart` and `pdfrx-2.13.1/lib/src/pdfrx_flutter.dart`; `createImage()` is an extension, available through `package:pdfrx/pdfrx.dart`.
- `PdfDocument.openFile(path)` without a `passwordProvider` fails for encrypted files **(verify** the exception type, commonly `PdfPasswordException`).
- `page.width/height` come from an opened document; open with default (non-progressive) loading so the first page's size is real.

## 5. Architecture

```
features/library/
  domain/
    models/book_list_item.dart        # id, title, relativePath, contentHash, pageCount, lastOpenedAt, lastPage, progress
    cover/cover_thumbnail_service.dart# interface + sealed CoverResult
  data/
    cover/pdfrx_cover_thumbnail_service.dart
    cover/thumbnail_queue.dart
  presentation/
    cubit/library_cubit.dart, library_state.dart
    screens/library_screen.dart
    widgets/book_cover_card.dart, cover_image.dart, library_grid.dart, library_search_bar.dart, empty_library.dart
```

Rules (from the project guides): widgets never call pdfrx/Drift/Dio directly; the cubit talks to repositories; screen-scoped cubit is a **factory**; use `BlocProvider(create: ...)`; paths are **relative** and resolved at runtime; never rebuild a `PdfViewer` here (the library doesn't use one).

### 5.1 Contract

```dart
abstract interface class CoverThumbnailService {
  /// Returns a handle so the UI can cancel when the card scrolls away.
  CoverHandle request(CoverRequest request);
}

final class CoverRequest {
  const CoverRequest({required this.bookId, required this.contentHash, required this.absolutePdfPath, required this.targetWidthPx});
  final String bookId, contentHash, absolutePdfPath;
  final int targetWidthPx;
}

final class CoverHandle {
  CoverHandle(this.future, this.cancel);
  final Future<CoverResult> future;
  final void Function() cancel;
}

sealed class CoverResult { const CoverResult(); }
final class CoverReady extends CoverResult { const CoverReady(this.file); final File file; }
final class CoverUnavailable extends CoverResult { const CoverUnavailable(this.reason); final CoverFailureReason reason; }
enum CoverFailureReason { missingFile, locked, corrupt, noPages, cancelled, unknown }
```

### 5.2 Cache rules

- Folder: `<cache dir>/covers/` (use `getApplicationCacheDirectory()` if available in the resolved `path_provider`, else `getTemporaryDirectory()`; **verify**).
- File name: `{bookId}_{contentHash12}_{bucket}_v{rendererVersion}.png`. `bucket` ∈ {256, 384, 512} chosen from `ceil(cellWidthDp × devicePixelRatio)`. Bump `rendererVersion` when the render logic changes.
- Write to `name.tmp`, then `rename` (no half-written files after a crash).
- Treat 0-byte or undecodable cached files as a miss and delete them.
- When a book is deleted, delete its cover files. On hash change (file replaced), old files are orphaned: sweep files whose `bookId_hash` no longer matches (on app start, low priority).
- **In-flight dedupe:** a `Map<String, Future<CoverResult>>` keyed by the cache file name so two cards (or Recent + Library tabs) never render the same cover twice.
- Optional DB column `coverStatus` (none/ready/locked/failed) so locked/corrupt files aren't retried on every scroll. Retry only on user action or file change.

### 5.3 Generation (illustrative; verify symbols)

```dart
import 'dart:io';
import 'dart:ui' as ui;
import 'package:pdfrx/pdfrx.dart';

Future<CoverResult> renderCover(CoverRequest r, File out) async {
  if (!await File(r.absolutePdfPath).exists()) {
    return const CoverUnavailable(CoverFailureReason.missingFile);
  }
  PdfDocument? doc;
  PdfImage? image;
  ui.Image? uiImage;
  try {
    doc = await PdfDocument.openFile(r.absolutePdfPath); // locked files throw: map to `locked`
    if (doc.pages.isEmpty) return const CoverUnavailable(CoverFailureReason.noPages);

    final page = doc.pages.first;                       // 0-based list, page 1
    final w = r.targetWidthPx;
    final h = (page.height * (w / page.width)).round().clamp(1, w * 3); // cap very tall pages

    image = await page.render(
      fullWidth: w.toDouble(),
      fullHeight: h.toDouble(),
      backgroundColor: 0xFFFFFFFF,      // AARRGGBB int; transparent PDFs must not render black/see-through
    );
    if (image == null) return const CoverUnavailable(CoverFailureReason.corrupt);

    uiImage = await image.createImage();                // handles rgba/bgra correctly (verify name)
    final data = await uiImage.toByteData(format: ui.ImageByteFormat.png);
    if (data == null) return const CoverUnavailable(CoverFailureReason.unknown);

    await out.parent.create(recursive: true);
    final tmp = File('${out.path}.tmp');
    await tmp.writeAsBytes(
      data.buffer.asUint8List(data.offsetInBytes, data.lengthInBytes),
      flush: true,
    );
    await tmp.rename(out.path);
    return CoverReady(out);
  } on Object catch (e, st) {
    // Log type only, never the file path/content in release. Map password errors to `locked`.
    return CoverUnavailable(_classify(e));
  } finally {
    uiImage?.dispose();
    image?.dispose();
    await doc?.dispose();
  }
}
```

Notes: render the cover with **white background**; one render per PDF page; always dispose `PdfImage`, `ui.Image`, and `PdfDocument` in `finally`.

### 5.4 Throttling queue (required)

Never render covers directly from `build`/`initState`. Use a small queue: **max 2 concurrent**, **LIFO** (the most recently requested = currently visible card runs first), cancellable before start.

```dart
typedef CoverTask = Future<CoverResult> Function();

final class _Job {
  _Job(this.run);
  final CoverTask run;
  final completer = Completer<CoverResult>();
  bool cancelled = false;
}

final class ThumbnailQueue {
  ThumbnailQueue({this.maxConcurrent = 2});
  final int maxConcurrent;
  final _stack = <_Job>[];
  int _running = 0;

  CoverHandle submit(CoverTask run) {
    final job = _Job(run);
    _stack.add(job);
    _pump();
    return CoverHandle(job.completer.future, () => job.cancelled = true);
  }

  void _pump() {
    while (_running < maxConcurrent && _stack.isNotEmpty) {
      final job = _stack.removeLast();
      if (job.cancelled) {
        job.completer.complete(const CoverUnavailable(CoverFailureReason.cancelled));
        continue;
      }
      _running++;
      job.run().then(job.completer.complete, onError: job.completer.completeError).whenComplete(() {
        _running--;
        _pump();
      });
    }
  }
}
```

Cancellation only stops **queued** jobs; a render already running is allowed to finish and its result is still cached (cheap, useful when the user scrolls back).

### 5.5 Generate at import

After the import flow copies and validates the PDF (see the storage guide), call the service once for that book (fire-and-forget through the same queue) so the first Library visit is instant. The grid still requests lazily and hits the cache.

## 6. State (Cubit)

```dart
enum LibraryTab { recent, library, folders }
enum LibrarySort { title, dateAdded, lastOpened }
enum LibraryStatus { loading, ready, empty, failure }

final class LibraryState {
  const LibraryState({required this.status, this.items = const [], this.query = '', this.tab = LibraryTab.library, this.sort = LibrarySort.title, this.failure});
  final LibraryStatus status;
  final List<BookListItem> items;   // already filtered/sorted for the current tab/query
  final String query;
  final LibraryTab tab;
  final LibrarySort sort;
  final AppFailure? failure;
  // copyWith ...
}
```

- Source of truth: a repository `Stream<List<BookListItem>>` (Drift `watch`) so import/delete updates the grid automatically. Until the DB phase exists, use an in-memory fake behind the same interface.
> Corrected 2026-11-28: The actual repository is Future-based sqflite (`IBookRepository.getAllBooks()`), not Drift/`watch`. UI 01 adds a small `watchBooks()` stream to that interface (published after repository mutations) instead of introducing Drift or changing other features. `contentHash` is a deterministic digest of book metadata + file stat because the current `books` table has no hash column; no schema migration is introduced in this UI task.
- Search is local, case-insensitive, **debounced ~250 ms**, matching title (optionally normalized diacritics).
- Recent = items with `lastOpenedAt != null`, sorted descending.
- `isClosed` check before every emit after an `await`; cancel stream subscriptions in `close()`.
- Opening a book navigates with `context.push('/reader/${book.id}')` (ID only).

## 7. Layout implementation

### 7.1 Scaffolding

```
Scaffold
 └ NestedScrollView / CustomScrollView
    ├ SliverAppBar(floating: true, snap: true)   // search bar + overflow, hides on scroll down
    ├ SliverPersistentHeader(pinned: true)       // TabBar (Recent | Library | Folders)
    └ SliverPadding → LibraryGrid                // SliverGrid
 FloatingActionButton(Import PDF)
```

If `NestedScrollView` + `TabBarView` per tab is used, each tab needs its own scroll position key (`PageStorageKey`). Simpler acceptable alternative: one grid whose content switches by tab.

### 7.2 Responsive grid (no hard-coded aspect ratio)

```dart
// Inside a SliverLayoutBuilder or LayoutBuilder:
const hPad = 16.0, gap = 12.0, maxCell = 140.0;
final usable = crossAxisExtent - hPad * 2;
final cols = (usable / (maxCell + gap)).ceil().clamp(2, 8);   // ~3 on phones, more on tablets
final cellW = (usable - gap * (cols - 1)) / cols;
final coverH = cellW * 4 / 3;                                   // 3:4 portrait
final textScale = MediaQuery.textScalerOf(context);
final titleBlock = textScale.scale(14) * 1.3 * 2 + 4;          // 2 title lines + spacing
final subtitleBlock = textScale.scale(11) * 1.3 + 2;
final mainAxisExtent = coverH + 8 + titleBlock + subtitleBlock;

SliverGridDelegateWithFixedCrossAxisCount(
  crossAxisCount: cols,
  crossAxisSpacing: gap,
  mainAxisSpacing: 16,
  mainAxisExtent: mainAxisExtent,   // handles large text scale without overflow
);
```

Thumbnail request width: `ceil(cellW * MediaQuery.devicePixelRatioOf(context))` snapped up to 256 / 384 / 512.

### 7.3 Card

```dart
class BookCoverCard extends StatelessWidget {
  const BookCoverCard({super.key, required this.item, required this.coverService, required this.requestWidthPx,
      required this.onOpen, required this.onMenu});
  final BookListItem item;
  final CoverThumbnailService coverService;
  final int requestWidthPx;
  final VoidCallback onOpen;
  final VoidCallback onMenu;

  @override
  Widget build(BuildContext context) {
    final cs = Theme.of(context).colorScheme;
    final tt = Theme.of(context).textTheme;
    return Semantics(
      button: true,
      label: '${item.title}. ${item.semanticsProgress}',
      child: InkWell(
        borderRadius: BorderRadius.circular(16),
        onTap: onOpen,
        child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
          AspectRatio(
            aspectRatio: 3 / 4,
            child: DecoratedBox(
              decoration: BoxDecoration(
                borderRadius: BorderRadius.circular(16),
                border: Border.all(color: cs.outlineVariant),
                color: cs.surfaceContainerHighest,
              ),
              child: ClipRRect(
                borderRadius: BorderRadius.circular(15),
                child: Stack(fit: StackFit.expand, children: [
                  CoverImage(key: ValueKey('${item.id}_${item.contentHash}'), item: item, service: coverService, requestWidthPx: requestWidthPx),
                  Positioned(top: 4, right: 4, child: _MenuButton(onPressed: onMenu)),
                  if (item.progressPercent != null)
                    Positioned(right: 6, bottom: 6, child: _ProgressBadge(percent: item.progressPercent!)),
                ]),
              ),
            ),
          ),
          const SizedBox(height: 8),
          Text(item.title, maxLines: 2, overflow: TextOverflow.ellipsis, style: tt.bodyMedium),
          if (item.lastOpenedLabel != null)
            Text(item.lastOpenedLabel!, maxLines: 1, style: tt.labelSmall?.copyWith(color: cs.onSurfaceVariant)),
        ]),
      ),
    );
  }
}
```

(`surfaceContainerHighest` requires a recent Flutter ColorScheme; use the analyzer-approved role if it differs.)

### 7.4 CoverImage (stateful, cancel-aware)

```dart
class _CoverImageState extends State<CoverImage> {
  CoverHandle? _handle;
  CoverResult? _result;

  @override
  void initState() { super.initState(); _load(); }

  @override
  void didUpdateWidget(CoverImage old) {
    super.didUpdateWidget(old);
    if (old.item.id != widget.item.id || old.item.contentHash != widget.item.contentHash || old.requestWidthPx != widget.requestWidthPx) {
      _handle?.cancel(); _result = null; _load();
    }
  }

  @override
  void dispose() { _handle?.cancel(); super.dispose(); }

  void _load() {
    final h = widget.service.request(CoverRequest(
      bookId: widget.item.id, contentHash: widget.item.contentHash,
      absolutePdfPath: widget.item.absolutePath, targetWidthPx: widget.requestWidthPx));
    _handle = h;
    h.future.then((r) {
      if (!mounted || !identical(_handle, h)) return;   // stale result guard
      setState(() => _result = r);
    });
  }

  @override
  Widget build(BuildContext context) => switch (_result) {
    CoverReady(:final file) => Image.file(file,
        fit: BoxFit.cover, alignment: Alignment.topCenter,
        cacheWidth: widget.requestWidthPx,           // decode at thumbnail size, not full size
        gaplessPlayback: true,
        errorBuilder: (_, __, ___) => const CoverPlaceholder.error()),
    CoverUnavailable(:final reason) => CoverPlaceholder.failure(reason, title: widget.item.title),
    null => const CoverPlaceholder.loading(),
  };
}
```

The absolute path is resolved from the **relative** DB path by a repository/path resolver, never stored absolute.

## 8. Visual design

Use theme roles; **do not hard-code** `0xFF121212`-style colors in widgets. Start from `ColorScheme.fromSeed(seedColor: ..., brightness: ...)` and tune to the reference.

| Token (dark, approximate from screenshots; confirm by sampling) | Role |
|---|---|
| Background ≈ very dark neutral (`#131314`-like) | `surface` |
| Search bar fill ≈ slightly lighter gray | `surfaceContainerHigh` |
| Selected tab / indicator ≈ light blue (`#A8C7FA`-like) | `primary` |
| FAB container ≈ deep blue (`#004A77`-like), icon light blue | `primaryContainer` / `onPrimaryContainer` |
| Title text ≈ near-white; subtitle ≈ gray | `onSurface` / `onSurfaceVariant` |
| Card outline ≈ thin light-gray stroke | `outlineVariant` |

- Corner radius cover **16 dp**, gutters **12 dp**, side padding **16 dp**, FAB 16–20 dp radius.
- Library follows the app **Light / Dark / System** theme. **Sepia and Custom colors apply to the Reader** (assumption, see §13).
- **Improvement over reference:** the card's 3-dot icon sits on arbitrary covers (white pages make it nearly invisible). Keep the visual button compact (**22 dp** circle at `top: 6, right: 6`, `coverMenuScrim` 45 % black, 15 dp white `Icons.more_vert`) inside a transparent **48 × 48 dp** `InkResponse` hit target so it never looks like a large grey circle.
- Placeholders: loading = flat `surfaceContainerHighest` with a subtle pulsing (`_LoadingCover` must read `MediaQuery.disableAnimationsOf(context)` in `didChangeDependencies()`, never in `initState()`, to avoid `dependOnInheritedWidgetOfExactType<MediaQuery>()` assertions); locked = lock icon + "Password protected"; corrupt/missing = broken-page icon + short label. Always show the book title below the card so a failed cover is still identifiable.
- Progress badge: **30 dp** circle at `right: 6, bottom: 6`, dark/black background (`coverBadgeBackground`, `#EB11131A`), **blue** circular progress arc (`coverProgressFill`, `#FF60A5FA`) over a subtle track (`coverProgressTrack`), and white tabular number (`coverBadgeForeground`).

## 9. Interactions

- **Tap card:** open reader (`/reader/:bookId`).
- **Card 3-dot menu (proposed):** Open · Details · Rename (display title; `_RenameBookDialog` owns and disposes its `TextEditingController` in `State.dispose()` so Cancel never throws `_dependents.isEmpty`, and validates against existing titles) · Add to folder (if Folders in scope) · Delete (confirm dialog; removes DB rows, managed PDF, covers). Delete shows an **undo SnackBar** only if deletion is deferred; otherwise a confirm dialog.
- **Long-press:** optional multi-select (out of scope unless requested).
- **FAB:** Import PDF → `file_picker` → duplicate check (case-insensitive normalized title match) → if duplicate, show **Duplicate PDF Warning Dialog** with **Cancel**, **Rename** (validates new name is unique), and **Re-import** (replaces existing book + cached covers) → copy → validate → insert → enqueue cover. Show progress and typed errors (not a PDF, locked, duplicate, copy failed).
- **Search overflow menu:** Sort by (Title / Date added / Last opened), Import PDF.
- **Empty library:** friendly illustration/icon, one sentence, primary button "Import PDF".
- **Errors:** inline error state with Retry; never a blank screen.
- **Pull to refresh:** not needed (DB stream).

## 10. Performance and memory rules

1. Thumbnail work only through the queue (max 2 concurrent, LIFO, cancel on scroll-away).
2. Render once per (book, size bucket); cache to disk; decode with `cacheWidth`.
3. Don't hold `PdfDocument`/`PdfImage`/`ui.Image` after use; dispose in `finally`.
4. `GridView/SliverGrid` builder only; stable keys `ValueKey(book.id)`; no `FutureBuilder` created inside `build`.
5. Wrap cards in `RepaintBoundary` if profiling shows repaint cost.
6. Don't `setState` the whole grid when one cover finishes; only the `CoverImage` state updates.
7. Profile on a mid-range Android phone with **200+ PDFs**; scrolling must stay smooth in profile mode.
8. Very large or complex first pages (huge scans, 1000-page files): rendering one page is fine, but protect with a timeout (e.g. 15 s) → `CoverUnavailable(unknown)` and retry later.

## 11. Accessibility

- Semantics per card: "`<title>`, `<last opened>`, `<progress>`".
- 48×48 dp minimum tap target for the menu and FAB.
- Honor text scaling (computed `mainAxisExtent`) up to at least 200% without overflow.
- Sufficient contrast for title/subtitle and badge over any cover (scrim).
- Respect "reduce motion" (no pulse/shimmer).
- Don't rely on color alone for progress (number + ring).

## 12. Testing and acceptance

**Unit/widget tests (no real PDFs required where possible)**
- [ ] Cache-key builder: stable, changes with `contentHash`, bucket, version.
- [ ] `ThumbnailQueue`: never exceeds 2 running, LIFO order, cancelled jobs don't run, errors don't stall the queue.
- [ ] Service with a fake renderer: cache hit skips render; 0-byte cache file is regenerated; in-flight dedupe returns one render for two requests; tmp file never left behind.
- [ ] `LibraryCubit` (`bloc_test`): load, empty, failure, search debounce, tab filter, stale emission after close.
- [ ] `BookCoverCard`/`CoverImage` golden or widget tests: loading, ready, locked, corrupt, long title (2 lines + ellipsis), text scale 2.0, RTL.
- [ ] `didUpdateWidget` swap cancels the old request and ignores its late result.

**Manual device matrix:** PDF with transparent background · rotated first page · landscape first page · password-protected · corrupt · 0 pages · missing file · 1000-page PDF · 200+ books fast-scroll · low-end device · dark/light · font scale 1.0 / 1.5 / 2.0 · tablet width.

**Definition of done**
- [x] Grid matches the reference layout (responsive ~3 cols on phone, 3:4 rounded covers, 2-line titles, tabs, search, FAB, compact 22 dp ⋮ scrim, black+blue circular progress badge).
- [x] Covers appear for ordinary PDFs, are cached on disk (`PdfrxCoverThumbnailService`), and reload from cache on subsequent visits.
- [x] Fast scrolling throttled via LIFO `ThumbnailQueue` (max 2 concurrent, cancellable on scroll-away/swap).
- [x] Locked/corrupt/missing files show distinct `CoverPlaceholder.failure` states and keep the title visible; `_LoadingCover` avoids `MediaQuery` in `initState()`.
- [x] Deleting a book removes its cover files (`deleteCoversForBook`); duplicate PDF warning dialog + rename uniqueness check + safe `_RenameBookDialog` controller disposal implemented.
- [x] `AppColors` / theme tokens used in `lib/features/library/` (`dart analyze lib` passes with 0 issues).
- [ ] Unit/widget tests updated and run: `book_cover_card_test.dart` line 77 still expects `CircularProgressIndicator` instead of `_LoadingCover`, and `flutter test` is currently blocked on Windows host by `pdfium_dart` missing MSVC `VC.Tools.x86.x64` build tools (see `docs/IMPLEMENTATION_PROGRESS.md`).

## 13. Assumptions and open questions (confirm with the user; defaults in brackets)

1. What is the circular badge with a number? [Reading progress percent.]
2. What does the small subtitle ("Today", "4 weeks ago") represent? [Last-opened time, shown only if opened.]
3. Is **Folders** in scope for this feature? [Placeholder tab "Coming soon".]
4. Do Sepia/Custom themes apply to the Library or only the Reader? [Reader only; Library = Light/Dark/System.]
5. Default sort for Library tab? [Title A→Z; Recent tab = last opened.]
6. Card actions beyond Open/Delete (Rename, Details, Add to folder)? [Open, Details, Rename, Delete.]
7. Tablet/desktop layout? [Same grid, more columns; no side panel in this feature.]

## 14. Out of scope for this feature

Reader screen, AI assistant UI, OCR, bookmarks/highlights screens, cloud sync. Those get their own UI specs. Keep this feature to Library + covers + import entry point.

## 15. Phase placement

Build after the foundation (P0), `Books` storage/repository, and PDF import flow exist. If those aren't ready, build the UI against a fake `BookRepository` interface and a fake `CoverThumbnailService`, then swap in the real implementations without changing widgets.
