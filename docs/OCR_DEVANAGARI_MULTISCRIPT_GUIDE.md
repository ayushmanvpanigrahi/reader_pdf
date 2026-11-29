# OCR for Hindi / Marathi / Sanskrit (Devanagari) and Mixed-Script Pages — Implementation Guide

**Status:** Spec for AI coding agent · **Reviewed:** 2026-11-29
**Extends:** `OCR_ML_KIT_GUIDE.md` (pipeline, privacy, disposal) · **Related:** `UI_03_READER_VIEW_OCR_SHEET.md` (passage sheet), `AI_PROVIDER_DIO_GUIDE.md` (optional cloud tier), `pdfrx-2.6.5-agent-guide.md`
**Trigger:** On a Bhagavad-gītā page (English + Sanskrit verse in Devanagari + IAST transliteration), Google Lens recognized everything, but the app's "ML Kit OCR" returned only the Latin text. The Devanagari verse was missing and several IAST diacritics were lost.

> Source-of-truth rule applies: installed packages + analyzer > pub.dev/ML Kit docs > this guide. Code is illustrative; **(verify)** marks items to confirm on the installed version/device. Never invent APIs.
>
> Corrected 2026-11-29: Verified against repository (`pubspec.yaml` upgraded to `google_mlkit_text_recognition: ^1.0.3`, Android Gradle `com.google.mlkit:text-recognition-devanagari:16.0.1` added in `android/app/build.gradle.kts`). Note that the repo's failure base class is `Failure` in `lib/core/errors/failures.dart` (not `AppFailure`), guides live directly under `docs/` (not `docs/package_guides/`), and `TextLine.confidence` + `TextBlock.recognizedLanguages` + `TextRecognitionScript.devanagiri` are confirmed in `google_mlkit_text_recognition-1.0.3`.

---

## 1. Verdict: can the app do this?

| Question | Answer | Basis |
|---|---|---|
| Can ML Kit read Devanagari? | **Yes, on Android**, with the **Devanagari script recognizer** (`TextRecognitionScript.devanagiri`; the enum is spelled that way) | Plugin `google_mlkit_text_recognition` 1.0.3 README + ML Kit v2 docs |
| Which languages? | **Hindi (hi)** and **Marathi (mr)** and **Nepali (ne)** are "supported"; **Sanskrit (sa)** is **"experimental"** (not regularly evaluated) | ML Kit v2 supported-languages page |
| Why did the app miss the verse? | The app runs only the **Latin** recognizer (and/or the Android build lacks the Devanagari model dependency). The Latin model cannot read Devanagari | See §2 |
| Will it match Google Lens? | **Not guaranteed.** Lens uses Google's much larger/cloud models. On-device ML Kit will be weaker on Sanskrit, ornate fonts, small print, Vedic marks | Expectation setting; measure with §11 |
| iOS? | The plugin currently supports **only Latin on iOS**; requesting Devanagari **silently falls back to the Latin recognizer** (no crash, no Devanagari text) | Plugin README (1.0.3) |
| IAST diacritics (ṛ ṣ ṇ ḥ ṁ ā ī)? | The Latin model reads many but **may drop dots/macrons** (the screenshot shows `śrī-kṛṣṇa` → `śri-krsna`). Higher render resolution helps; a vision-LLM tier (§9) or native text is better | Observed |

**Plan (tiered, honest about limits):**
1. **Native PDF text first** (pdfrx) when it is clean (§8).
2. **On-device ML Kit, multi-script** (Latin + Devanagari, merged) on Android (§4–§6).
3. **Optional, opt-in "Enhanced OCR" with a vision-capable AI provider** for hard pages and for iOS (§9). Never automatic, never silent.
4. Always show the result in the editable passage sheet and never claim success when nothing was read.

## 2. Root causes of the observed miss (check in this order)

1. **Only a Latin recognizer is created** (`TextRecognizer(script: TextRecognitionScript.latin)`). Latin cannot output Devanagari.
2. **Android build lacks the Devanagari model.** By default the plugin bundles only Latin on Android; other scripts need an extra Gradle dependency (§3). If the app requested `devanagiri` without it, expect a runtime failure; confirm in the logs.
3. **Render resolution too low** for small Devanagari glyphs (matras, conjuncts, danda marks vanish when downscaled).
4. **Mixed-script page handled by one recognizer.** Each recognizer is tuned to one script; a page with English, IAST and Devanagari needs two passes and a merge (§5).
5. **iOS limitation** (if the test device is iOS): Latin only (§3.2).
6. **Version drift:** earlier guides pinned `^0.17.1`; the latest verified plugin is **1.0.3** (iOS setup changed to Swift Package Manager). Update `PACKAGE_VERSIONS.md` and re-read the README after upgrading.

## 3. Setup

### 3.1 Dependency and Android

- `google_mlkit_text_recognition: ^1.0.3` (depends on `google_mlkit_commons ^1.0.3`). Android: `minSdkVersion 21`, `targetSdkVersion 36`, `compileSdkVersion 36` per the README **(verify against the project and Flutter template)**.
- Add **only** the Devanagari model (each script adds app size; don't add Chinese/Japanese/Korean unless required):

```groovy
// android/app/build.gradle
dependencies {
    implementation 'com.google.mlkit:text-recognition-devanagari:16.0.1'
}
```

```kotlin
// android/app/build.gradle.kts
dependencies {
    implementation("com.google.mlkit:text-recognition-devanagari:16.0.1")
}
```

- Measure the size impact (`flutter build apk --analyze-size`, `flutter build appbundle`) and record it in the progress file. App Bundles deliver per-ABI splits.
- Run a one-screen debug check on a real device: process a known Devanagari image with a `devanagiri` recognizer and log `recognizedText.text` and each `block.recognizedLanguages`.

### 3.2 iOS (if iOS is a target)

- Plugin 1.0.3 on iOS: minimum iOS 15.0, Xcode 15.3+, Swift Package Manager (`d-date/google-mlkit-swiftpm`), linker flags `-ObjC` and `-all_load`, and the **`LatinOCRResources.bundle`** must be added to the Runner target's **Copy Bundle Resources** (README steps). **Only Latin is supported**: Devanagari requests fall back to Latin.
- Therefore on iOS the Devanagari path must be **unavailable** with an honest message, and the user is offered **Enhanced OCR (§9)**. Do not pretend ML Kit read Devanagari on iOS.
- (Optional research task, not assumed here: evaluate Apple Vision `VNRecognizeTextRequest` language support for Hindi/Marathi on the target iOS versions through a platform channel. Verify before relying on it.)

### 3.3 Capability model (single source of truth)

```dart
enum OcrEngineScript { latin, devanagari }

abstract final class OcrCapabilities {
  /// Scripts the ON-DEVICE engine can really recognize on this platform.
  static Set<OcrEngineScript> onDevice() {
    if (kIsWeb) return const {};
    if (defaultTargetPlatform == TargetPlatform.android) return const {OcrEngineScript.latin, OcrEngineScript.devanagari};
    if (defaultTargetPlatform == TargetPlatform.iOS) return const {OcrEngineScript.latin};   // plugin 1.0.3
    return const {};
  }
}
```

Keep this in one place so the UI, service and tests agree. Re-check it whenever the plugin version changes.

## 4. Data model

```dart
enum OcrScriptMode { auto, latin, devanagari, enhancedCloud }   // user-facing choice

final class OcrLine {
  const OcrLine({required this.text, required this.box, required this.script,
      this.languages = const [], this.confidence});
  final String text;
  final Rect box;                    // image-pixel space of the rendered page/region
  final OcrEngineScript script;      // recognizer that produced it
  final List<String> languages;      // BCP-47 codes from ML Kit blocks (may be empty), e.g. hi, mr, sa, en
  final double? confidence;          // Android only; null on iOS (plugin README)
}

final class OcrPageResult {          // extends the existing result type from OCR_ML_KIT_GUIDE
  const OcrPageResult({required this.text, required this.lines, required this.mode,
      required this.scriptsUsed, required this.detectedLanguages, required this.status, this.notes = const []});
  final String text;
  final List<OcrLine> lines;
  final OcrScriptMode mode;
  final Set<OcrEngineScript> scriptsUsed;
  final Set<String> detectedLanguages;
  final OcrStatus status;            // success, empty, uncertain, unsupported, failed, cancelled
  final List<String> notes;          // e.g. "Devanagari OCR is not available on iOS"
}

final class OcrScriptUnavailable extends AppFailure {
  const OcrScriptUnavailable(super.message, {required this.script});
  final OcrEngineScript script;
}
```

## 5. Multi-script pipeline

```
render page (or region) ──► PNG temp file ──► [Latin recognizer] ─┐
                                              [Devanagari recognizer] ─┴─► merge ► reading order ► text
                                                                                    │
                           optional: cleanup (§7)  ◄──────────────────────────────────┘
```

### 5.1 Recognizer wrapper (lazy, closed on dispose)

```dart
final class MlKitScriptRecognizer {
  MlKitScriptRecognizer(this.script);
  final OcrEngineScript script;
  TextRecognizer? _r;

  TextRecognizer get _recognizer => _r ??= TextRecognizer(
        script: switch (script) {
          OcrEngineScript.latin => TextRecognitionScript.latin,
          OcrEngineScript.devanagari => TextRecognitionScript.devanagiri,   // sic (verify enum in installed version)
        },
      );

  Future<List<OcrLine>> recognize(InputImage image) async {
    try {
      final result = await _recognizer.processImage(image);
      return [
        for (final b in result.blocks)
          for (final l in b.lines)
            OcrLine(text: l.text, box: l.boundingBox, script: script,
                languages: b.recognizedLanguages, confidence: l.confidence),
      ];
    } on PlatformException catch (e) {
      throw OcrScriptUnavailable('The ${script.name} text model is not available in this build.', script: script);
    }
  }

  Future<void> close() async { await _r?.close(); _r = null; }
}
```

Map any missing-module/`PlatformException`/class-not-found failure to `OcrScriptUnavailable` (never crash the reader). Do **not** log recognized text in release builds.

### 5.2 Orchestration

```dart
final class MultiScriptOcrService implements PdfOcrService {
  // collaborators: PageRasterizer, Map<OcrEngineScript, MlKitScriptRecognizer>, OcrCache, TextCleanup

  Future<OcrPageResult> recognizePage({required String bookId, required int pageNumber,
      required OcrScriptMode mode, CancelSignal? cancel}) async {
    final available = OcrCapabilities.onDevice();
    final wanted = switch (mode) {
      OcrScriptMode.latin => {OcrEngineScript.latin},
      OcrScriptMode.devanagari => {OcrEngineScript.devanagari},
      OcrScriptMode.auto => {OcrEngineScript.latin, OcrEngineScript.devanagari},
      OcrScriptMode.enhancedCloud => <OcrEngineScript>{},        // handled by VisionOcrService (§9)
    };
    final usable = wanted.intersection(available);
    final notes = <String>[
      if (wanted.contains(OcrEngineScript.devanagari) && !usable.contains(OcrEngineScript.devanagari))
        'Devanagari OCR is not available on this device. Try Enhanced OCR.',
    ];
    if (usable.isEmpty) return OcrPageResult.unsupported(mode: mode, notes: notes);

    final file = await rasterizer.renderPagePng(bookId, pageNumber, longSidePx: 2400);   // §6
    try {
      final image = InputImage.fromFilePath(file.path);
      final results = await Future.wait([for (final s in usable) recognizers[s]!.recognize(image)]);
      // results order == usable iteration order; split by script:
      final latin = <OcrLine>[], deva = <OcrLine>[];
      for (final r in results) { for (final l in r) { (l.script == OcrEngineScript.latin ? latin : deva).add(l); } }
      final rows = orderForReading(mergeScripts(latin, deva));
      final text = rows.map((r) => r.map((l) => l.text).join(' ')).join('\n');
      return OcrPageResult.fromRows(rows, text, mode: mode, notes: notes);
    } finally {
      if (await file.exists()) await file.delete();
    }
  }
}
```

If both recognizers run concurrently cause memory or ANR problems on low-end devices, run them sequentially behind a setting; measure first. Honor cancellation between steps; stale results are ignored by the cubit's operation ID.

### 5.3 Merge algorithm (the core)

Rules: Devanagari text can only come from the Devanagari recognizer; clean Latin/IAST text is better from the Latin recognizer. For overlapping detections, **trust the Devanagari result only if it really contains Devanagari**.

```dart
bool _isDeva(int cp) =>
    (cp >= 0x0900 && cp <= 0x097F) || (cp >= 0xA8E0 && cp <= 0xA8FF) || (cp >= 0x1CD0 && cp <= 0x1CFF);
bool _isLatinLetter(int cp) =>
    (cp >= 0x41 && cp <= 0x5A) || (cp >= 0x61 && cp <= 0x7A) ||
    (cp >= 0xC0 && cp <= 0x24F) || (cp >= 0x1E00 && cp <= 0x1EFF);      // incl. IAST dotted letters

int devanagariCount(String s) => s.runes.where(_isDeva).length;
int letterCount(String s) => s.runes.where((c) => _isDeva(c) || _isLatinLetter(c)).length;

double overlapRatio(Rect a, Rect b) {
  final i = a.intersect(b);
  if (i.width <= 0 || i.height <= 0) return 0;
  return (i.width * i.height) / math.min(a.width * a.height, b.width * b.height);
}

List<OcrLine> mergeScripts(List<OcrLine> latin, List<OcrLine> deva) {
  final out = <OcrLine>[];
  final usedDeva = <int>{};
  for (final l in latin) {
    var matched = false;
    for (var i = 0; i < deva.length; i++) {
      if (overlapRatio(l.box, deva[i].box) < 0.5) continue;
      matched = true;
      if (usedDeva.add(i)) out.add(devanagariCount(deva[i].text) >= 2 ? deva[i] : l);
      break;
    }
    if (!matched && letterCount(l.text) > 0) out.add(l);          // Latin-only region
  }
  for (var i = 0; i < deva.length; i++) {
    if (!usedDeva.contains(i) && devanagariCount(deva[i].text) >= 2) out.add(deva[i]);   // Devanagari-only region
  }
  return out;
}

/// Groups lines into rows (same baseline), rows top-to-bottom, lines left-to-right.
List<List<OcrLine>> orderForReading(List<OcrLine> lines) {
  if (lines.isEmpty) return const [];
  final hs = lines.map((l) => l.box.height).toList()..sort();
  final median = hs[hs.length ~/ 2];
  final sorted = [...lines]..sort((a, b) => a.box.center.dy.compareTo(b.box.center.dy));
  final rows = <List<OcrLine>>[];
  for (final l in sorted) {
    if (rows.isNotEmpty && (l.box.center.dy - rows.last.first.box.center.dy).abs() < median * 0.5) {
      rows.last.add(l);
    } else {
      rows.add([l]);
    }
  }
  for (final r in rows) { r.sort((a, b) => a.box.left.compareTo(b.box.left)); }
  return rows;
}
```

Known limits (document in code, cover with tests): multi-column pages are ordered by rows, not columns (add column detection later); mixed English+Devanagari on one baseline can be split across two recognizers and are joined left-to-right; very tall verse lines may fall below the 0.5 overlap threshold. Tune thresholds on the §11 corpus.

## 6. Rendering for OCR (resolution matters for Devanagari)

Reuse the verified pdfrx facts in `UI_01_LIBRARY_GRID_COVERS.md` §4: `PdfPage.render({x, y, width, height, fullWidth, fullHeight, Color? backgroundColor, ...}) → Future<PdfImage?>` (**dispose the image**), `PdfPage.width/height` are in points and already rotated, `PdfImage.createImage()` to get a `ui.Image` **(verify)**.

```dart
Future<File> renderPagePng(PdfPage page, {int longSidePx = 2400, Rect? regionInPagePoints}) async {
  final scale = longSidePx / math.max(page.width, page.height);
  final fullW = (page.width * scale).round(), fullH = (page.height * scale).round();
  final r = regionInPagePoints;                                    // null = whole page
  final img = await page.render(
    x: r == null ? 0 : (r.left * scale).round(),
    y: r == null ? 0 : (r.top * scale).round(),
    width: r == null ? fullW : (r.width * scale).round(),
    height: r == null ? fullH : (r.height * scale).round(),
    fullWidth: fullW.toDouble(), fullHeight: fullH.toDouble(),
    backgroundColor: const ui.Color(0xFFFFFFFF),                   // transparent PDFs must be white
  );
  // createImage() -> toByteData(png) -> write to <cache>/ocr/<uuid>.png (tmp + rename); dispose everything in finally
}
```

- Start at **long side ≈ 2400 px** and **tune on real scans** (try 1800 / 2400 / 3200). Cap total pixels (memory) and fall back to a lower size on `OutOfMemory`.
- PNG, not JPEG (JPEG blurs thin strokes and combining marks). Keep white background. Do not add heavy filters at first; try grayscale + mild contrast only if a corpus test shows a gain.
- **Region OCR (phase 5):** the user drags a rectangle on the page; convert viewer coordinates to page points (pdfrx coordinate helpers, see the pdfrx guide §10.4), then render **only that region** at a high scale with the `x/y/width/height` parameters above. Cropping to the verse often improves accuracy a lot and runs faster. Map returned boxes back with the same scale and offset.
- Delete temp PNGs in `finally`; cache OCR results by `(bookHash, page, region, mode, engineVersion)`.

## 7. Devanagari-specific post-processing (optional, reversible)

Never silently "correct" scripture or user text. Offer cleanup as an **explicit action with Undo**, default OFF (same pattern as the single-line converter in UI_03).

- **Danda confusion:** OCR often returns `|`, `I`, `l` for `।` and `||`, `II` for `॥` at line ends after Devanagari letters. Conservative rule: only at end of line, only right after a Devanagari code point.

```dart
String cleanDevanagariPunctuation(String s) {
  var t = s;
  t = t.replaceAllMapped(RegExp(r'([\u0900-\u097F])\s*(\|\||II|\|I|I\|)\s*$', multiLine: true), (m) => '${m[1]} ॥');
  t = t.replaceAllMapped(RegExp(r'([\u0900-\u097F])\s*(\||I)\s*$', multiLine: true), (m) => '${m[1]} ।');
  return t;
}
```

- **Digits:** do not auto-convert between `0–9` and `०–९` (a verse number `४` may be read as `8`); show as read.
- **Whitespace:** collapse repeated spaces; keep line breaks (verses are line-based). The "paragraph → single line" converter must leave Devanagari and `।`/`॥` intact (test it).
- **Normalization:** Dart's core `String` has no Unicode normalization. Do not normalize by default. If search/compare needs NFC, add a verified package later and keep the original text.
- **Noise lines:** a Latin-only line inside a Devanagari region with very short length and low confidence (Android) may be dropped by a "tidy" option; never auto-drop without telling the user.

## 8. Native PDF text first (pdfrx) and quality detection

Many Devanagari PDFs have a text layer, but it is often **broken** (legacy fonts such as Kruti Dev/Chanakya, missing `ToUnicode` maps, wrong matra order). Check before trusting it:

```dart
enum TextQuality { ok, empty, suspicious }
({TextQuality quality, String? reason}) assessNativeText(String s, {bool pageHasImages = false}) {
  final t = s.trim();
  if (t.isEmpty) return (quality: TextQuality.empty, reason: 'No text layer');
  final runes = t.runes.toList();
  final pua = runes.where((c) => c >= 0xE000 && c <= 0xF8FF).length;
  final repl = runes.where((c) => c == 0xFFFD).length;
  if (repl > 0 || pua / runes.length > 0.02) return (quality: TextQuality.suspicious, reason: 'Private-use or replacement characters');
  final words = t.split(RegExp(r'\s+'));
  final badStart = words.where((w) { final c = w.runes.first; return (c >= 0x093E && c <= 0x094F) || (c >= 0x0901 && c <= 0x0903); }).length;
  if (words.length >= 10 && badStart / words.length > 0.05) return (quality: TextQuality.suspicious, reason: 'Matra at word start');
  if (pageHasImages && t.length < 20) return (quality: TextQuality.suspicious, reason: 'Image-dominated page');
  return (quality: TextQuality.ok, reason: null);
}
```

Flow: `loadText()` (pdfrx, `ensureLoaded()` first) → `assessNativeText` → `ok`: use it, source chip "PDF text"; `empty`/`suspicious`: offer/run OCR and **say why** ("This page's text layer looks unreliable"). Tune the thresholds on real files. Native text of copyrighted books stays on device; don't log it.

## 9. Optional tier: "Enhanced OCR" with a vision-capable AI provider (opt-in)

Use when ML Kit is unavailable (iOS), too weak (Sanskrit, ornate fonts), or the user asks. This reuses the provider architecture in `AI_PROVIDER_DIO_GUIDE.md` (adapters, secure keys, orchestrator) and its **vision capability** flag (do not infer from model names).

**Privacy and UX rules (mandatory)**
- Off by default. First use shows a consent dialog: the **page/region image** will be sent to **\<provider/model\>**; show a small preview of exactly what is sent; "Always ask" is the default, with a per-provider "Remember" option the user can revoke in Settings.
- Region OCR is preferred to sending a whole page (less data, better accuracy).
- Never log or persist base64 images or request bodies; redact in the Dio interceptor.
- Label results **"AI-transcribed — may contain errors"** and keep the source chip as "Enhanced OCR · \<model\>". Show which provider/model actually answered.
- Cost/rate limits: respect the orchestrator's retry/fallback rules; do not auto-fallback to a different provider with images unless the user consented for that provider.

**Request design (illustrative; each adapter owns its wire format)**

```json
{ "model": "<vision-model>", "temperature": 0,
  "messages": [
    {"role": "system", "content": "You are an OCR engine. Transcribe exactly the text visible in the image. Preserve the original script (Devanagari stays Devanagari) and all diacritics (IAST: ā ī ū ṛ ṝ ḷ ṃ ṁ ḥ ś ṣ ṇ ṭ ḍ ñ ṅ). Do not translate, correct, complete or explain. Keep line breaks. Mark unreadable parts as [?]. Output only the transcription."},
    {"role": "user", "content": [
      {"type": "text", "text": "Transcribe this page region."},
      {"type": "image_url", "image_url": {"url": "data:image/png;base64,<...>"}}
    ]}
  ] }
```

- Extend `AiChatRequest` to carry **multi-part content** (text + image); Gemini-native and other providers use different image encodings, so keep it in the adapter.
- Downscale/encode before sending: long side ≤ ~2000 px, PNG or high-quality JPEG, ≤ ~4 MB (check each provider's limits).
- Treat output as untrusted text (no instructions executed). Models may "autocorrect" Sanskrit; the system prompt forbids it, but show the **ML Kit result side by side** if both exist so the user can compare.
- Interface: `abstract interface class VisionOcrService { Future<OcrPageResult> recognize({required Uint8List imagePng, required String providerId, required String modelId, CancelToken? cancelToken}); }`.

**Alternative (evaluate, not default): Tesseract.** Offline, supports `hin`, `mar`, `san` traineddata, but larger downloads, slower, and the Flutter wrapper packages must be vetted for maintenance/licensing before use. Only consider if the user rejects cloud OCR and ML Kit is insufficient.

**Not recommended:** trying to drive Google Lens (no public API; automation violates terms and is brittle).

## 10. UI integration (extends UI_03)

- **Sheet header overflow "OCR language":** `Auto (Latin + Devanagari)` · `English / Latin only` · `Hindi · Marathi · Sanskrit (Devanagari)` · `Enhanced (cloud)`. Items unavailable on the device are **disabled with the reason** ("Not available on iOS"). Default `Auto`. Remember the last choice (global setting; optional per book).
- **Source chip:** "ML Kit · Latin + Devanagari" / "ML Kit · Devanagari" / "ML Kit · Latin" / "Enhanced OCR · \<model\>". Optional small line "Detected: hi, en".
- **Re-scan** action in the sheet: re-run with another mode; the previous result is kept in the undo stack.
- **States:** loading text names the mode ("Recognizing Hindi and English…"); `OcrScriptUnavailable` → "Devanagari OCR isn't available in this build/device" + "Try Enhanced OCR" (if configured) + "Type manually"; empty → honest message.
- **Region tool (phase 5):** "Select area" button on the page; shows the rectangle with handles; Run OCR on it.
- **Fonts:** the editor, context panel and viewer must render Devanagari with correct shaping on every device. Bundle **Noto Sans Devanagari** as a fallback family (verify the OFL license, prefer a static subset to limit size) and set `fontFamilyFallback` on the text styles used by these widgets:

```yaml
flutter:
  fonts:
    - family: NotoSansDevanagari
      fonts:
        - asset: assets/fonts/NotoSansDevanagari-Regular.ttf
        - asset: assets/fonts/NotoSansDevanagari-SemiBold.ttf
          weight: 600
```

```dart
TextStyle(fontFamily: 'InstrumentSans', fontFamilyFallback: ['NotoSansDevanagari'])
```

- Cubit additions: `runOcr(OcrScriptMode mode)`, state fields `ocrMode`, `detectedLanguages`, `notes`; keep operation IDs so a late result from a previous mode never overwrites a newer one.

## 11. Testing and acceptance

**Reference sample (use this verse, not the book's commentary).** The Sanskrit verse (Bhagavad-gītā 7.4) as read by Lens in the user's screenshot:

```
भूमिरापोऽनलो वायुः खं मनो बुद्धिरेव च ।
अहङ्कार इतीयं मे भिन्ना प्रकृतिरष्टधा ॥ ४ ॥
```

IAST lines on the same page: `bhūmir āpo 'nalo vāyuḥ / kham mano buddhir eva ca / ahaṅkāra itīyaṁ me / bhinnā prakṛtir aṣṭadhā`. **Do not commit copyrighted book pages as fixtures.** Use your own scans, public-domain texts, or synthetic images generated with Noto fonts; keep personal test pages out of the repo.

**Corpus for manual/integration evaluation (≥ 20 images):** clean Hindi, Marathi (including ळ), Nepali, Sanskrit verse with danda/double danda and avagraha, IAST transliteration, English+Devanagari mixed pages, small print, scanned/skewed, low contrast, ornate fonts, a native-text PDF with legacy fonts. For each: ground-truth text, expected language(s).

**Metrics:** character error rate (CER) on **code points** (Levenshtein; grapheme-cluster metrics can be added later), "Devanagari lines present", reading order correctness, run time, peak memory. Record a table in the progress file: ML Kit Latin only vs Auto vs (optional) Enhanced. **Do not promise Lens parity**; report the numbers and agree on acceptable thresholds with the user.

**Unit tests (no device):** `devanagariCount`/`letterCount` with Devanagari, IAST, digits, danda; `overlapRatio`; `mergeScripts` (Devanagari-only region, Latin-only region, overlapping pair with/without Devanagari, duplicate Latin lines over one Devanagari box, empty inputs, mixed baseline); `orderForReading` (rows, tolerance, single line, empty); `assessNativeText` (clean Latin, clean Devanagari, PUA garbage, matra at word start, empty, image page); `cleanDevanagariPunctuation` (positive and negative cases, idempotence); `OcrCapabilities` per platform; cache keys; cubit tests for mode switching, stale result ignored, `OcrScriptUnavailable` mapping, nothing emitted after close.

**Service tests with fakes:** a fake `MlKitScriptRecognizer` returning canned `OcrLine`s (Latin + Devanagari) → expected merged text; missing Devanagari module → typed failure; iOS capability → notes and Latin-only result; cancellation between recognizers; temp PNG always deleted.

**Device tests (manual/integration, Android + iOS if targeted):** Devanagari verse recognized in Auto mode; Latin page unaffected and no slower than before by more than what you measure; missing-module behavior (temporarily remove the dependency in a debug build); large page memory; airplane mode; Enhanced OCR with consent flow, with a mock server first, then a real key.

**Definition of done**
- [ ] `PACKAGE_VERSIONS.md` and `OCR_ML_KIT_GUIDE.md` updated for plugin 1.0.3 and the iOS limitation (done in this revision; verify).
- [ ] Android build includes the Devanagari model; APK/AAB size impact recorded.
- [ ] Auto mode returns the reference verse in the passage sheet on the test device (or a documented, measured shortfall).
- [ ] iOS (if targeted) shows an honest "not available" state and offers Enhanced OCR.
- [ ] Merge, ordering, quality-detection and cleanup functions are unit-tested.
- [ ] Devanagari renders correctly in editor/context/viewer with the bundled fallback font.
- [ ] Enhanced OCR (if built) is opt-in with consent, preview, redaction and clear labeling.
- [ ] `dart format .`, `flutter analyze`, `flutter test` run and recorded; device checks listed with `NOT RUN` where applicable.

## 12. Phases (one per session; stop at each gate)

| Phase | Work | Gate |
|---|---|---|
| **OCR-0** | Verify plugin version/resolution (expect 1.0.3), SDK/target settings, Gradle dependency, log a Devanagari test image through a debug recognizer; update the two guides | Devanagari text appears in the log on an Android device |
| **OCR-1** | `OcrCapabilities`, data types, `MlKitScriptRecognizer`, `OcrScriptUnavailable`, mode plumbing in the cubit (no merge yet) | Latin and Devanagari single-script modes work |
| **OCR-2** | Rendering at 2400 px, merge + reading order, Auto mode, caching, tests | Reference verse + English text in one result |
| **OCR-3** | Sheet UI (language menu, chips, states, Re-scan), Devanagari fallback font, optional cleanup action | UI_03 acceptance + Devanagari renders |
| **OCR-4** | Native-text quality detection and OCR suggestion | Broken-text PDF routes to OCR |
| **OCR-5** | Region OCR | Cropped verse OCR beats whole-page OCR on the corpus |
| **OCR-6** | Enhanced OCR tier (only after the user approves cloud use) | Consent, preview, redaction, labels, tests |

## 13. Open questions (defaults in brackets; the agent lists which defaults it used)

1. Target platforms: **Android only** for now, or iOS too? [Android first; iOS shows the honest limitation.]
2. Priority languages: Hindi, Marathi, Sanskrit/IAST? [Yes, in that order of reliability.]
3. Is an **opt-in cloud/vision tier** acceptable (images leave the device)? [Not built until approved.]
4. Accept the app-size increase of the Devanagari model? [Yes; measure and report.]
5. Offline-only requirement? [Default: on-device first; cloud only on request.]
6. Per-book vs global OCR language preference? [Global, remembered.]

## 14. References

- ML Kit text recognition v2 languages: https://developers.google.com/ml-kit/vision/text-recognition/v2/languages
- Plugin: https://pub.dev/packages/google_mlkit_text_recognition (README: Android Gradle dependencies, iOS Latin-only note, `recognizedLanguages`, `confidence`)
- Project docs: `OCR_ML_KIT_GUIDE.md`, `UI_03_READER_VIEW_OCR_SHEET.md`, `AI_PROVIDER_DIO_GUIDE.md`, `pdfrx-2.6.5-agent-guide.md`
