# pdfrx 2.6.5 — Implementation Guide for AI Coding Agents

> **Purpose:** Instructions for an AI agent implementing PDF viewing/manipulation in a Flutter app with `pdfrx` **2.6.5**.
> **Compiled from:** pub.dev package page (2.6.5), pub.dev API docs (`latest` = 2.6.5), and the official `doc/` folder of the pdfrx GitHub repo (master).
> **Rule of precedence:** If this guide disagrees with the Dart analyzer or the API docs at https://pub.dev/documentation/pdfrx/latest/, **the analyzer/API docs win.** Never invent API names. If unsure a symbol exists, grep the package source in `~/.pub-cache/hosted/pub.dev/pdfrx-2.6.5/` before using it.

---

## 0. Agent Rules (read first)

1. **Use only `pdfrx: ^2.6.5`.** Do not add `pdfrx_engine` separately; it is a transitive dependency.
2. **Import with** `import 'package:pdfrx/pdfrx.dart';`. This single import exposes the viewer widgets, `PdfViewerController`, `PdfViewerParams`, `PdfDocument`, `PdfPage`, etc.
3. **Do not call `pdfrxFlutterInitialize()` just to show a `PdfViewer`.** The widgets (`PdfViewer`, `PdfDocumentViewBuilder`) initialize the library implicitly. Call it (in `main()` after `WidgetsFlutterBinding.ensureInitialized()`) **only** when you use `PdfDocument` APIs directly before any pdfrx widget is built (see §2).
4. **Build `PdfViewer` once and keep it stable.** Do not recreate `PdfViewerParams` or the `PdfViewer` widget on every state emission (see §9).
5. **Never use the controller before it is ready.** Check `controller.isReady` or wait for `onViewerReady` before calling `goToPage`, `zoomUp`, etc.
6. **Page numbers are 1-based** everywhere in the viewer API (`initialPageNumber`, `goToPage(pageNumber:)`, `controller.pageNumber`, `onPageChanged`). `document.pages` is a 0-based `List`, so page N is `document.pages[N - 1]`.
7. **Do not use deprecated params** (`minScale`, `maxScale`, `useAlternativeFitScaleAsMinScale`, `onePassRenderingScaleThreshold`, `calculateInitialZoom`). Use `sizeDelegateProvider` (see §6).
8. **Text selection** is configured with `textSelectionParams: PdfTextSelectionParams(...)`. There is no `enableTextSelection` parameter in 2.6.5.
9. **Never open a PDF link URL without prompting the user** (security, see §10.5).
10. Always `dispose()` documents you open manually via `PdfDocument.open*`, and dispose `PdfTextSearcher`.

---

## 1. Installation & Requirements

```yaml
# pubspec.yaml
dependencies:
  pdfrx: ^2.6.5
```

Run `flutter pub get`.

| Item | Detail |
|---|---|
| Platforms | Android, iOS, macOS, Windows, Linux, Web (WASM) |
| SDK floor | pdfrx 2.6.0 raised the minimum to **Dart 3.13 / Flutter 3.47**. If `pub get` fails on SDK constraints, upgrade Flutter. |
| PDF engine | PDFium via `pdfium_flutter` (Android/Windows/Linux bundle it as native assets; iOS/macOS link a PDFium XCFramework via CocoaPods or Swift Package Manager; Web uses PDFium WASM) |
| **Windows** | **Developer Mode must be enabled** or the build fails (symlinks required). Enable it and restart before building. |
| Material UI | Since **2.5.0**, pdfrx's Material widgets use the `material_ui` package (a dependency of pdfrx). To get localized PDF context-menu labels and theming, provide `material_ui` localizations and a `material_ui` Theme. Without them, menu labels fall back to English. This does not affect basic viewing. |
| macOS | App Sandbox needs configuration (e.g. for file/network access). See repo doc `[macOS]-Deal-with-App-Sandbox.md`. |
| iOS/macOS (optional) | `pdfrx_coregraphics` (experimental) renders with Apple CoreGraphics instead of PDFium to shrink app size. Only use if explicitly requested. |
| Web size (optional) | `dart run pdfrx:remove_wasm_modules` (and `--revert`) can remove WASM modules for non-web builds. Only use if app size matters. |

---

## 2. Initialization

- **Using `PdfViewer` / `PdfDocumentViewBuilder` only:** nothing to do. They initialize implicitly.
- **Using `PdfDocument.openFile/openData/openAsset/openUri` directly** (e.g. a background task, thumbnail generation, page merging before any viewer exists):

```dart
import 'package:flutter/widgets.dart';
import 'package:pdfrx/pdfrx.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  pdfrxFlutterInitialize(); // only needed for direct PdfDocument use before widgets
  runApp(const MyApp());
}
```

- Pure Dart (no Flutter): use `pdfrxInitialize()` from the engine instead.
- `pdfrxFlutterInitialize` sets the cache directory via `path_provider`'s temporary directory (app-local), maps platform entry functions, sets the asset loader, and initializes PDFium.
- Linux: `libpdfium.so` is resolved from the app's shared-library dir. Env var `PDFIUM_PATH` can override the PDFium library path.

---

## 3. Core Widgets & Constructors

### 3.1 `PdfViewer` (main widget)

| Constructor | Source |
|---|---|
| `PdfViewer.asset(String assetName, {...})` | Flutter asset (declare it in `pubspec.yaml` `assets:`) |
| `PdfViewer.file(String path, {...})` | Local file system **absolute path** (not a `content://` URI) |
| `PdfViewer.data(Uint8List bytes, {sourceName, ...})` | In-memory bytes |
| `PdfViewer.uri(Uri uri, {...})` | Network URL |
| `PdfViewer(PdfDocumentRef documentRef, {...})` | Share a document ref (e.g. with thumbnails) |

Common named parameters: `controller`, `params` (default `const PdfViewerParams()`), `initialPageNumber` (default `1`), `passwordProvider`, `firstAttemptByEmptyPassword`, `useProgressiveLoading` (default `true` for the viewer).

Minimal example:

```dart
Scaffold(
  appBar: AppBar(title: const Text('PDF')),
  body: PdfViewer.file(path),
);
```

> `PdfViewer.file` on Android needs a real file path. If you only have a `content://` URI (file picker), copy the bytes into app storage first, or use `PdfViewer.data`.

### 3.2 `PdfPageView` (single page) and `PdfDocumentViewBuilder`

`PdfDocumentViewBuilder` safely manages a `PdfDocument` in the widget tree; `PdfPageView` renders one page.

```dart
PdfDocumentViewBuilder.asset(
  'assets/test.pdf',
  builder: (context, document) => ListView.builder(
    itemCount: document?.pages.length ?? 0,
    itemBuilder: (context, index) => SizedBox(
      height: 220,
      child: PdfPageView(
        document: document,
        pageNumber: index + 1,       // 1-based
        alignment: Alignment.center,
      ),
    ),
  ),
);
```

`PdfDocumentViewBuilder` can also accept a `PdfDocumentRef` taken from a `PdfViewer`, so a thumbnail list shares the same document instance (see the repo example `example/viewer/lib/thumbnails_view.dart`).

---

## 4. `PdfViewerController`

Create **one** controller per viewer and pass it to `PdfViewer(controller: ...)`. It is a `ValueListenable<Matrix4>` (the current view transform).

> Almost all members do nothing unless the controller is attached to a viewer. Check `controller.isReady`.
> The API docs list no `dispose()` for it; do not call one unless the analyzer shows it exists.

**Key properties:** `isReady`, `pageNumber` (`int?`, current page), `pageCount`, `document`, `documentRef`, `pages`, `currentZoom`, `minScale`, `maxScale`, `alternativeFitScale`, `coverScale`, `viewSize`, `visibleRect`, `documentSize`, `layout`, `params`, `textSelectionDelegate`, `focusNode`.

**Navigation (all return `Future`):**

| Method | Use |
|---|---|
| `goToPage({required int pageNumber, PdfPageAnchor? anchor, Duration duration})` | Jump to page (1-based) |
| `goToDest(PdfDest? dest)` → `Future<bool>` | Jump to a PDF destination (outline/link) |
| `goToArea({required Rect rect, ...})` / `goToRectInsidePage({pageNumber, rect, ...})` | Scroll to an area / a rect within a page |
| `goToPosition({required Offset documentOffset, double? zoom, ...})` | Document coordinate to viewport top-left |
| `goTo(Matrix4? destination, ...)` | Apply a computed matrix |
| `ensureVisible(Rect rect, ...)` | Make a rect visible |

**Zoom:** `zoomUp()`, `zoomDown()`, `setZoom(Offset position, double zoom)`, `zoomOnLocalPosition(...)`, `getNextZoom()`, `getPreviousZoom()`.

**Matrix helpers:** `calcMatrixForPage`, `calcMatrixFitWidthForPage`, `calcMatrixFitHeightForPage`, `calcMatrixForFit`, `calcMatrixForRect`, `calcMatrixForDest`, `calcFitZoomMatrices`.

**Misc:** `invalidate()` (like `setState`, use after changing layout-affecting params; replaces the older `relayout`), `forceRepaintAllPageImages()`, `setCurrentPageNumber(int)`, `useDocument<T>(task)` (run a task while the document is guaranteed alive), `requestFocus()`, coordinate converters (`documentToLocal`, `localToDocument`, `globalToDocument`, `doc2local`), `associateFontManager(...)`.

---

## 5. Lifecycle Callbacks (on `PdfViewerParams`)

| Callback | When | Notes |
|---|---|---|
| `onViewerReady(PdfDocument document, PdfViewerController controller)` | Viewer finished initial setup | Safe place to read `document.pages.length`, load outline, start using the controller |
| `onPageChanged(int? pageNumber)` | Current page changed | **`pageNumber` is nullable, always null-check.** It can fire during initial layout, so ignore it until `onViewerReady` fired if you persist reading progress |
| `onDocumentChanged(PdfDocument? document)` | Document loaded/changed/cleared | |
| `onDocumentLoadFinished` | Loading finished (success *or* failure) | Use to stop spinners |
| `onViewSizeChanged` | Viewport size changed | |
| `calculateInitialPageNumber` | Override the initial page | Alternative to `initialPageNumber` |
| `calculateCurrentPageNumber` | Override how the "current page" is guessed | |

---

## 6. `PdfViewerParams` Reference (2.6.5)

Construct **once** (e.g. in `initState` or as a `static final` / field) and reuse. Changes to some params require a reload or relayout (`PdfViewerParams.doChangesRequireReload`; call `controller.invalidate()` after changing layout functions).

### Appearance & layout
| Param | Default / note |
|---|---|
| `margin` | `8.0` |
| `backgroundColor` | `Colors.grey` |
| `pageDropShadow` | `BoxShadow(black54, blur 4, spread 2, offset (2,2))`; set `null` to remove |
| `layoutPages` | `PdfPageLayoutFunction?` custom layout (e.g. horizontal/spread). Call `controller.invalidate()` to re-layout |
| `pageAnchor` / `pageAnchorEnd` | `PdfPageAnchor.top` / `.bottom` (used when navigating) |
| `underflowAnchor` | Where the document sits when smaller than the viewport |
| `boundaryMargin` | `EdgeInsets?` (InteractiveViewer semantics) |
| `annotationRenderingMode` | `PdfAnnotationRenderingMode.annotationAndForms` |

### Zoom (use the delegate, not the deprecated params)
| Param | Note |
|---|---|
| `sizeDelegateProvider` | e.g. `PdfViewerSizeDelegateProviderLegacy(minScale: ..., maxScale: ..., useAlternativeFitScaleAsMinScale: ..., calculateInitialZoom: ...)` |
| `zoomStepsDelegateProvider` | Zoom snap points (default `PdfViewerZoomStepsDelegateProviderDefault()`) |
| ~~`minScale`, `maxScale`, `useAlternativeFitScaleAsMinScale`, `onePassRenderingScaleThreshold`, `calculateInitialZoom`~~ | **Deprecated** |

### Interaction
`panEnabled`, `scaleEnabled`, `panAxis`, `onInteractionStart/Update/End`, `interactionEndFrictionCoefficient`, `scrollPhysics`, `scrollPhysicsScale`, `interactionDelegateProvider`, `scrollByMouseWheel` (0.2), `scrollHorizontallyByMouseWheel`, `scaleByPointerScale`, `enableKeyboardNavigation` (true), `scrollByArrowKey` (25.0), `keyHandlerParams`, `onKey`, `behaviorControlParams`, `onGeneralTap`, `onLongPressStart`, `onSecondaryTapUp`.

### Rendering & memory
`limitRenderingCache` (true), `maxImageBytesCachedOnMemory` (100 MB), `horizontalCacheExtent` / `verticalCacheExtent` (1.0), `onePassRenderingSizeThreshold` (2000), `getPageRenderingScale`, `forceReload` (false).

### Text, search, links, context menu
`textSelectionParams`, `matchTextColor`, `activeMatchTextColor`, `pagePaintCallbacks` (used for search highlights), `pageBackgroundPaintCallbacks`, `linkHandlerParams`, `linkWidgetBuilder`, `buildContextMenu`, `customizeContextMenuItems`, `forceEnableTextSemantics`.

### Overlays & banners
| Param | Purpose |
|---|---|
| `viewerOverlayBuilder` | Widgets drawn over the whole viewer (scroll thumbs, floating buttons) |
| `pageOverlaysBuilder` | Widgets over each page (e.g. page number at the bottom) |
| `loadingBannerBuilder` | Custom loading UI |
| `errorBannerBuilder` | Custom error UI. **Always provide it** so load failures are visible |

> Builder signatures (e.g. `errorBannerBuilder`, `loadingBannerBuilder`) have changed across versions. Follow the analyzer's expected types.

---

## 7. Common Recipes

### 7.1 Resume at last page + track progress

```dart
final controller = PdfViewerController();

late final PdfViewerParams params = PdfViewerParams(
  onViewerReady: (document, controller) {
    // document.pages.length is the total page count
    onReady(document.pages.length);
  },
  onPageChanged: (page) {
    if (page == null) return;
    onPage(page); // save progress here (debounce disk writes)
  },
  errorBannerBuilder: (context, error, stackTrace, documentRef) =>
      Center(child: Text('Failed to open PDF: $error')),
);

PdfViewer.file(
  path,
  controller: controller,
  initialPageNumber: lastPage < 1 ? 1 : lastPage,
  params: params,
);
```

### 7.2 Jump to page / next / previous

```dart
Future<void> jumpTo(int page) async {
  if (!controller.isReady) return;
  final total = controller.pageCount;
  await controller.goToPage(pageNumber: page.clamp(1, total));
}

void next() {
  final p = controller.pageNumber;
  if (controller.isReady && p != null && p < controller.pageCount) {
    controller.goToPage(pageNumber: p + 1);
  }
}
```

For a slider, call `goToPage` in `onChangeEnd` (not on every `onChanged` tick) and only update a local "preview" value while dragging.

### 7.3 Zoom buttons

```dart
IconButton(icon: const Icon(Icons.zoom_in),  onPressed: () => controller.zoomUp());
IconButton(icon: const Icon(Icons.zoom_out), onPressed: () => controller.zoomDown());
```

### 7.4 Text search

```dart
class _State extends State<MyPage> {
  final controller = PdfViewerController();
  late final textSearcher = PdfTextSearcher(controller)..addListener(_update);

  void _update() { if (mounted) setState(() {}); }

  @override
  void dispose() {
    textSearcher.removeListener(_update);
    textSearcher.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => PdfViewer.file(
        path,
        controller: controller,
        params: PdfViewerParams(
          pagePaintCallbacks: [textSearcher.pageTextMatchPaintCallback],
        ),
      );
}

// Start (runs in the background; progress notifies the listener)
textSearcher.startTextSearch('hello', caseInsensitive: true);
textSearcher.goToNextMatch();
textSearcher.goToPrevMatch();
textSearcher.goToMatchOfIndex(0);
textSearcher.matches;            // List<PdfPageTextRange>, readable during search (match.pageNumber, ...)
textSearcher.resetTextSearch();  // cancel / clear
```

> A `setState` inside the listener rebuilds the page. To avoid recreating the viewer, keep `PdfViewer` + `params` cached (see §9) and rebuild only the search UI.

### 7.5 Document outline (bookmarks)

```dart
final outline = ValueNotifier<List<PdfOutlineNode>?>(null);

PdfViewerParams(
  onViewerReady: (document, controller) async {
    outline.value = await document.loadOutline();
  },
);

// Navigate when a node is tapped
//   controller.goToDest(node.dest);
```

`PdfOutlineNode` is tree-structured (children nested). See the repo example `example/viewer/lib/outline_view.dart`.

### 7.6 Links

```dart
PdfViewerParams(
  linkHandlerParams: PdfLinkHandlerParams(
    onLinkTap: (link) async {
      if (link.url != null) {
        if (await shouldOpenUrl(context, link.url!)) { // ALWAYS prompt/validate
          launchUrl(link.url!);                         // url_launcher
        }
      } else if (link.dest != null) {
        controller.goToDest(link.dest);
      }
    },
    // linkColor: Colors.blue.withOpacity(0.2),
    // customPainter: (canvas, pageRect, page, links) { ... },
  ),
);
```

`shouldOpenUrl` should show a confirmation dialog displaying the full URL and return a `bool`.

### 7.7 Password-protected PDFs

```dart
PdfViewer.file(
  path,
  passwordProvider: _askPassword,           // Future<String?> Function()
  // firstAttemptByEmptyPassword: false,    // default true: first try uses an empty password
);

Future<String?> _askPassword() async {
  final c = TextEditingController();
  try {
    return await showDialog<String?>(
      context: context,
      barrierDismissible: false,
      builder: (ctx) => AlertDialog(
        title: const Text('Enter password'),
        content: TextField(controller: c, autofocus: true, obscureText: true,
            onSubmitted: (v) => Navigator.of(ctx).pop(v)),
        actions: [
          TextButton(onPressed: () => Navigator.of(ctx).pop(null), child: const Text('Cancel')),
          TextButton(onPressed: () => Navigator.of(ctx).pop(c.text), child: const Text('OK')),
        ],
      ),
    );
  } finally {
    c.dispose();
  }
}
```

The viewer calls `passwordProvider` repeatedly until the document opens; returning `null` stops further attempts.

### 7.8 Text selection

```dart
PdfViewerParams(
  textSelectionParams: PdfTextSelectionParams(
    enabled: true, // default is enabled; set false to disable
    onTextSelectionChange: (selections) async {
      final String text = await selections.getSelectedText(); // verify sync/async in analyzer
    },
  ),
);
```

Programmatic selection (save/restore): read `controller.textSelection.textSelectionPointRange`, and restore with `controller.textSelection.setTextSelectionPointRange(PdfTextSelectionRange.fromPoints(start, end))`, where points are `PdfTextSelectionPoint(pageText, charIndex)` built from `await page.loadStructuredText()`. Indices are **inclusive** (end = last selected char).

### 7.9 Page number overlay

Use `pageOverlaysBuilder` to draw a number over each page; use `viewerOverlayBuilder` for floating UI. Overlay builders receive the page rect/size information and must return a list of widgets; see the repo doc `Deal-with-viewerOverlayBuilder-and-pageOverlaysBuilder.md` for the exact signature.

### 7.10 Full-screen / immersive reading

Toggle your own AppBar/bottom bar visibility around the viewer; keep the `PdfViewer` instance the same. Use `SystemChrome.setEnabledSystemUIMode` for system bars if desired.

---

## 8. Progressive Loading

- `PdfViewer` uses progressive loading **by default** (`useProgressiveLoading: true`). Pages load on demand while scrolling; `PdfViewer` calls `loadPagesProgressively` itself, prioritising pages near the initial page.
- Disable with `useProgressiveLoading: false` (loads all pages upfront; fine for small PDFs, slower for large).
- With `PdfDocument.open*` directly, it is **off by default**; enable with `useProgressiveLoading: true` and call `await document.loadPagesProgressively(onPageLoadProgress: (loaded, total, data) { return true; }, startPageNumber: n)`.
- Unloaded pages have **estimated** `width/height/rotation`; `loadText()` returns `null`, `loadLinks()` returns empty. Use `await page.ensureLoaded()` and **use the returned instance**:

```dart
final loaded = await document.pages[10].ensureLoaded(); // may be a different instance
final text = await loaded.loadText();
```

- Use `waitForLoaded(timeout: ...)` if you need a timeout (returns `null` on timeout).
- Loaded pages stay in memory until the document is disposed.
- Check `page.isLoaded` before trusting dimensions.

---

## 9. Architecture Rules for BLoC/Cubit Screens (important)

A common bug pattern: `PdfViewer` is created inside a `BlocBuilder`, and `onViewerReady` / `onPageChanged` emit new states, which rebuilds the builder, which creates a new `PdfViewer` with new `params`/`initialPageNumber`. This can cause reloads, jumps to the wrong page, flicker or a blank viewer.

**Do this instead:**

1. Create `PdfViewerController` and `PdfViewerParams` **once** (fields initialised in `initState`).
2. Cache the `PdfViewer` widget per book; only rebuild it when the **book/file** changes.
3. Put `BlocBuilder`s only around the *surrounding UI* (app bar title, progress text, slider) using `buildWhen`.
4. `initialPageNumber` only matters on first load. Do not feed live `currentPage` into it.
5. Ignore `onPageChanged` until `onViewerReady` has fired, then persist progress (debounced).
6. Provide `errorBannerBuilder` and, in the cubit, verify the file exists before emitting `Loaded`.
7. Guard cubit emits after `await` with `if (isClosed) return;`.
8. Register the cubit as a **factory** in DI if the screen calls `close()` on it.

Reference structure:

```dart
class _PdfReaderScreenState extends State<PdfReaderScreen> {
  late final PdfReaderCubit _cubit;
  final PdfViewerController _pdf = PdfViewerController();
  late final PdfViewerParams _params;

  Widget? _viewer;
  String? _viewerBookId;

  @override
  void initState() {
    super.initState();
    _cubit = getIt<PdfReaderCubit>()..loadDocument(widget.bookId);
    _params = PdfViewerParams(
      onViewerReady: (doc, c) => _cubit.onDocumentReady(doc.pages.length),
      onPageChanged: (p) { if (p != null) _cubit.onPageChanged(p); },
      errorBannerBuilder: (ctx, error, st, ref) =>
          Center(child: Text('PDF error: $error')),
    );
  }

  Widget _viewerFor(PdfReaderLoaded s) {
    if (_viewer == null || _viewerBookId != s.book.id) {
      _viewerBookId = s.book.id;
      _viewer = PdfViewer.file(
        s.book.filePath,
        key: ValueKey(s.book.id),
        controller: _pdf,
        initialPageNumber: s.progress.lastPage < 1 ? 1 : s.progress.lastPage,
        params: _params,
      );
    }
    return _viewer!;
  }

  @override
  void dispose() {
    _cubit.close();
    super.dispose();
  }
  // build(): BlocBuilder -> Scaffold(body: _viewerFor(state), ...chrome from state)
}
```

---

## 10. Advanced Topics

### 10.1 Custom page layout
`layoutPages: (pages, params) => PdfPageLayout(...)`. Layout functions are not re-run until you call `controller.invalidate()`.

### 10.2 Double-tap zoom
Use `onGeneralTap` / `controller.zoomOnLocalPosition(...)` with `getNextZoom()`. See repo doc `Double-tap-to-Zoom.md`.

### 10.3 Dark / night mode
Pages are bitmaps; dark mode is usually done by wrapping the viewer with a color filter (e.g. `ColorFiltered` with an invert matrix). See repo doc `Dark-Night-Mode-Support.md`.

### 10.4 Coordinates
Convert between viewer-local, global, and document coordinates with `controller.localToDocument`, `documentToLocal`, `globalToDocument`, and `PdfRect.toRectInPageRect(page:, pageRect:)` for page-space rectangles. See `Coordinate-Conversion.md`.

### 10.5 Security
- Never auto-open `link.url`. Prompt with the full URL, and validate scheme/host.
- Treat PDFs from untrusted sources as untrusted input; handle open failures gracefully (error banner + user message).

### 10.6 Fonts
`PdfFontManager` + `controller.associateFontManager(...)` loads fonts dynamically; cached under `${Pdfrx.cacheDirectoryPath}/pdfrx.fonts`. Initialise pdfrx (or set `Pdfrx.cacheDirectoryPath`) before preparing the font manager if you use `PdfDocument` directly.

---

## 11. Direct `PdfDocument` API & PDF Editing (no viewer needed)

```dart
final doc = await PdfDocument.openFile(path); // also openData, openAsset, openUri
try {
  final count = doc.pages.length;
  final page = doc.pages[0];                 // 0-based list
  final text = await (await page.ensureLoaded()).loadText();
  final outline = await doc.loadOutline();
} finally {
  await doc.dispose();   // always dispose
}
```

(Remember §2: call `pdfrxFlutterInitialize()` first if no pdfrx widget has been built yet.)

### Page manipulation (re-order, combine, extract, rotate)

`PdfDocument.pages` is **readable and writable**. Pages can come from other documents.

```dart
final a = await PdfDocument.openFile('a.pdf');
final b = await PdfDocument.openFile('b.pdf');

// Reorder / duplicate / extract / combine
a.pages = [a.pages[2], b.pages[0], a.pages[0], a.pages[0]];

// Rotate via PdfPageWithRotationExtension
a.pages = [a.pages[0], a.pages[1].rotatedCW90()];

// Make `a` self-contained so `b` can be disposed early (optional; encodePdf calls it)
await a.assemble();
b.dispose();

final bytes = await a.encodePdf();
await File('out.pdf').writeAsBytes(bytes);
a.dispose();
```

- `PdfDocument.createNew(sourceName: 'combined.pdf')` creates an empty PDF with no inherited metadata/security.
- Opening an existing file inherits its settings (encryption, metadata, forms, annotations).
- Image import (images to PDF / insert images) is also supported; see repo doc `Importing-Images-to-PDF.md`.

---

## 12. Troubleshooting Checklist

| Symptom | Likely cause / fix |
|---|---|
| Blank viewer, nothing shown | Viewer rebuilt on every emit (§9); wrong/missing file path; viewer has unbounded constraints (wrap in `Expanded`/`SizedBox`, or use `Stack(fit: StackFit.expand)`) |
| "Missing file" after app update (iOS) | Absolute container paths change. Store a **relative** path and resolve at runtime |
| Android `content://` fails with `.file` | Copy to app storage or use `PdfViewer.data` |
| Reopening the screen shows stale state | Cubit registered as singleton but closed in `dispose()`; use a factory |
| Saved page resets to 1 | `onPageChanged` fired before the viewer was ready; gate it |
| `goToPage` does nothing | Controller not attached/ready (`controller.isReady == false`) |
| Page count shows 0 / wrong | Read it in `onViewerReady` (`document.pages.length`) or `controller.pageCount` once ready |
| `loadText()` returns `null` | Page not loaded (progressive loading). Use `ensureLoaded()` and the returned page |
| Windows build fails on symlinks | Enable Windows Developer Mode |
| Context-menu labels in English only | Provide `material_ui` localizations (§1) |
| Compile error: unknown param | You used an old/removed param (e.g. `enableTextSelection`, `minScale`); use §6 replacements |
| Errors invisible | Add `errorBannerBuilder`; check console logs for `pdfrx`/`pdfium` messages |

---

## 13. Implementation Checklist for the Agent

- [ ] `pdfrx: ^2.6.5` in `pubspec.yaml`; `flutter pub get`
- [ ] SDK meets Dart 3.13 / Flutter 3.47 floor
- [ ] No unnecessary `pdfrxFlutterInitialize()` (only for direct `PdfDocument` use before widgets)
- [ ] One `PdfViewerController`, one `PdfViewerParams`, viewer cached per file
- [ ] 1-based page numbers; null-checks on `onPageChanged`
- [ ] `errorBannerBuilder` provided
- [ ] No deprecated params; zoom via `sizeDelegateProvider`
- [ ] Links prompt before opening URLs
- [ ] `PdfTextSearcher` and manually opened `PdfDocument`s disposed
- [ ] Windows Developer Mode / macOS sandbox noted in project docs if those targets are used
- [ ] `flutter analyze` passes; trust analyzer over this guide on any mismatch

---

## 14. Sources

- pub.dev package page: https://pub.dev/packages/pdfrx (v2.6.5)
- API reference: https://pub.dev/documentation/pdfrx/latest/
- Repo docs: https://github.com/espresso3389/pdfrx/tree/master/doc (Initialization, Progressive Loading, Text Search, Text Selection, Document Outline, Link Handling, Password Handling, Page Manipulation, Overlays, Layout, Coordinates, Fonts, macOS Sandbox)
- Changelog: https://pub.dev/packages/pdfrx/changelog

> **Verification note:** The repo `doc/` pages are read from `master`, which may be slightly ahead of 2.6.5. Parameter lists for `PdfViewerParams` and `PdfViewerController` in §4/§6 come from the 2.6.5 API docs. Snippets marked "verify in analyzer" (builder signatures, `getSelectedText` sync/async, overlay builder signatures) were not confirmed against the 2.6.5 source.
