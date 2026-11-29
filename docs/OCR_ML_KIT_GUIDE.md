# Google ML Kit Text Recognition — OCR Implementation Guide

**Reviewed:** 2026-10-17
**Package:** `google_mlkit_text_recognition` (**verified latest 1.0.3** on 2026-11-29; earlier snapshots said `^0.17.1`; see `PACKAGE_VERSIONS.md`)
**Docs:** https://pub.dev/packages/google_mlkit_text_recognition · https://pub.dev/documentation/google_mlkit_text_recognition/latest/
Code below is illustrative. Verify every symbol against the installed version.
**For Hindi / Marathi / Sanskrit (Devanagari) and mixed-script pages, read `OCR_DEVANAGARI_MULTISCRIPT_GUIDE.md`** (Latin-only OCR cannot read Devanagari).

## 1. Purpose and platform boundary

ML Kit OCR is a **fallback or user-invoked recovery path** when a PDF page has no usable native text layer. `pdfrx` stays the primary source for native text and selection (`PdfPage.loadText()`, `loadStructuredText()`, `PdfPageText.fullText`, and the viewer's text selection).

- ML Kit recognizes text in an **image**. It does **not** read PDFs. Render the page/region to an image first, using a **verified** pdfrx API (inspect the installed pdfrx source for the render method and its image type; do not guess).
- The Flutter plugin supports **Android and iOS**, but **script support differs by platform (plugin 1.0.3):** on **Android** all five scripts are available (Latin bundled; Chinese/Devanagari/Japanese/Korean need an extra Gradle dependency); on **iOS only Latin is supported**: requesting another script silently falls back to the Latin recognizer (no crash, no non-Latin text). Do not assume Web, Windows, Linux, or macOS. On unsupported targets use native extraction only (or a separate OCR adapter) and show a clear limitation message.
- Read the plugin README for platform setup before coding: Android `minSdk 21` / `compile+targetSdk 36`; iOS 15.0+, Xcode 15.3+, Swift Package Manager setup with linker flags and `LatinOCRResources.bundle` in Copy Bundle Resources; no 32-bit architectures. **Non-Latin scripts on Android require adding the matching `com.google.mlkit:text-recognition-<script>:16.0.1` dependency to `android/app/build.gradle`.** Enum values are `latin, chinese, devanagiri, japanese, korean` (sic). `line.confidence` and `line.angle` are Android-only (null on iOS).

## 2. Pipeline

1. Trigger: user taps OCR, or native extraction is empty/suspicious (§4).
2. Capture stable `bookId`, **1-based** `pageNumber`, selection text/geometry if available, and nearby context.
3. Try native extraction first (pdfrx text APIs; load the page with `ensureLoaded()` and use the returned instance).
4. If native extraction fails or is unusable, render **only** the needed page/region at a tested scale (cap pixel dimensions, e.g. longest side ≈ 2000–3000 px; tune on real scans).
5. Convert to the ML Kit input.
   - **Recommended:** encode the rendered image to **PNG in a temp file** and use `InputImage.fromFilePath(path)`. Raw-bytes inputs (`InputImage.fromBytes`) require platform-specific pixel formats and metadata (e.g. NV21 on Android) and are easy to get wrong.
   - Check `google_mlkit_commons` docs for the current `InputImage` constructors.
6. Use a `TextRecognizer` for the right script (`TextRecognizer(script: TextRecognitionScript.latin)`). Verify enum names in the installed version (the Devanagari value is spelled `devanagiri` in the package).
7. `processImage(inputImage)` → `RecognizedText` (`.text`, `.blocks` → `.lines` → `.elements`, each with `.text` and `.boundingBox`). Map to app-owned types.
8. Match to the selection. If ambiguous, show an **editable preview**.
9. Cache by `(bookHash, pageNumber, scriptConfig, ocrVersion)` when useful.
10. Delete the temp image. Keep recognizers alive deliberately and `close()` them on service disposal.

## 3. App-owned interface

```dart
abstract interface class PdfOcrService {
  Future<OcrPageResult> recognizePage({
    required String bookId,
    required int pageNumber, // app convention: 1-based
    required OcrScript script,
    CancelSignal? cancel,
  });
  Future<void> dispose();
}

enum OcrSource { nativeText, ocr }
enum OcrStatus { success, empty, uncertain, unsupported, failed, cancelled }
```

`OcrPageResult` records: book ID, page number, text, optional blocks/lines with bounding boxes **and the coordinate space they are in**, source, status, and safe diagnostics (never full page text or secrets).

Convert 1-based page numbers to a 0-based index only at the repository boundary: `document.pages[pageNumber - 1]`.

```dart
final class MlKitOcrService implements PdfOcrService {
  final _recognizers = <OcrScript, TextRecognizer>{};

  TextRecognizer _recognizerFor(OcrScript s) =>
      _recognizers.putIfAbsent(s, () => TextRecognizer(script: _toPackageScript(s)));

  @override
  Future<void> dispose() async {
    for (final r in _recognizers.values) { await r.close(); }
    _recognizers.clear();
  }
  // recognizePage: render -> temp PNG -> InputImage.fromFilePath -> processImage -> map -> delete temp file (finally)
}
```

Register the service as a long-lived singleton so recognizers aren't recreated per tap, and dispose it on app shutdown/teardown.

## 3b. Coordinates

ML Kit bounding boxes are in **image pixels**. To highlight or match against selection geometry, convert image pixels → page points using the render scale (`pixelsPerPoint`) and the page rotation. Verify rotation handling on rotated pages. If viewport-to-page conversion isn't reliable, start with page-level OCR and skip geometry.

## 4. Deciding when OCR is needed

Don't rely on a single rule like "fewer than 100 characters". Use multiple signals:
- native text is null/empty after the page is loaded;
- extraction throws or the page isn't loadable;
- the user explicitly requests OCR;
- selected words can't be matched to extracted text;
- text has suspicious glyphs (many U+FFFD replacement characters, private-use-area code points, or long runs of repeated/garbled characters);
- the page is image-dominated but no text layer exists.

## 5. Matching OCR output to the selection

- Normalize whitespace for matching but keep original text for display.
- Treat line-break hyphenation as a matching normalization, not a destructive edit.
- Never silently substitute a different passage.
- Don't fabricate confidence or geometry the API doesn't expose.
- Several candidates → let the user choose or edit.
- Preserve reading order where possible; multi-column layouts need special handling.

## 6. Accuracy and performance

- Never OCR a whole large book. OCR the needed page/region on demand.
- Cap image dimensions; check memory on low-end devices.
- Cache by document identity + page + settings/version; invalidate if the file hash changes.
- Keep OCR out of `build` methods; expose loading, cancellation, empty, and failure states.
- Test: rotated pages, low-resolution scans, skew, multi-column, tables, mixed text/image pages, supported non-Latin scripts.

## 7. Errors and disposal

Handle: unsupported platform/script, page render failure, invalid/oversized image, empty result, file access failure, cancellation, stale result, native runtime errors. Close recognizers with the documented method (commonly `close()`; verify). Always delete temp images in `finally`.

Never tell the user OCR succeeded if no text came back. Offer retry, native extraction, or manual text entry.

## 8. Privacy

OCR runs on-device on supported platforms, but the passage may later be sent to the user's AI provider. Show the text before sending when matching is uncertain. Don't log whole pages or selections in release builds.

## 9. Tests

- [ ] Text PDFs use native extraction and never call OCR.
- [ ] Scanned PDFs invoke OCR when appropriate.
- [ ] Empty OCR output doesn't crash the reader.
- [ ] User can edit uncertain text.
- [ ] 1-based page mapping is correct.
- [ ] Rotated and multi-column pages covered.
- [ ] Unsupported platforms show a safe state.
- [ ] Recognizer closed; temp files deleted.
- [ ] Service is testable via a fake `PdfOcrService` (ML Kit itself needs a device/emulator; keep those tests as integration/manual).
- [ ] Sample PDFs/images give deterministic expected text.

## References

- https://pub.dev/packages/google_mlkit_text_recognition
- https://pub.dev/documentation/google_mlkit_text_recognition/latest/
- https://pub.dev/packages/google_mlkit_commons
- https://pub.dev/packages/pdfrx
