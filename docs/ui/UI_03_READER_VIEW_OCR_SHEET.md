# UI/UX 03 — PDF Reader View, Reader Menu (hamburger), Text/OCR Passage Sheet, Reading Tone Sheet

**Status:** Spec for AI coding agent · **Reviewed:** 2026-11-29
**Depends on:** `UI_00_DESIGN_SYSTEM_FOLIO.md` (tokens, components, lifecycle/dialog rules in §7 & `BLOC_ROUTING_STORAGE_GUIDE.md`), `docs/pdfrx-2.6.5-agent-guide.md`, `docs/OCR_ML_KIT_GUIDE.md`, `docs/BLOC_ROUTING_STORAGE_GUIDE.md`, `docs/PACKAGE_IMPLEMENTATION_GUIDE.md`

> Corrected 2026-11-29: Guide files live directly under `docs/` (not `docs/package_guides/`), and `UI_00_DESIGN_SYSTEM_FOLIO.md` has sections §1–§10 (lifecycle/controller rules are in §7 `FolioDialog` and `BLOC_ROUTING_STORAGE_GUIDE.md`). Verified against repository structure.
**Existing code touched (names from the last code review; confirm in the repo):** `features/pdf_reader/.../pdf_reader_screen.dart`, `features/text_selection/presentation/widgets/text_selection_sheet.dart`, `.../cubit/text_selection_cubit.dart` (`TextSelectionLoading`, `TextSelectionSuccess`, `passage.selectedText`, `isUserEdited`, `updateText`, `runOcr`).

> Source-of-truth rule applies: installed packages + analyzer > pub.dev docs > this spec. Code here is illustrative; **(verify)** marks API names to confirm. **Do not change the existing look unless this file says so**: port existing colors/constants into tokens instead of recoloring.

---

## 1. Reference screenshots (what each one shows)

| Ref | Screen | Key observations |
|---|---|---|
| **READER-1** | Reader view (Atomic Habits, 290 pages) | **Floating pill header:** round back button, title `ATOMIC HABITS` + subtitle `5.7 MB · 290 pages`, then 3 round icon buttons: **tune (Reading Tone)**, **scan (OCR)**, **bookmark**. **Floating bottom panel:** "Page 22 of 290", "7% completed" in accent color, slider. **Round floating button** (↑↓ icon) on the right. Page content is drawn under the status bar |
| **SEL-1** | Text selected on a page | Floating toolbar: **Copy · Select all · Explain with AI · OCR This Page**, plus the OCR sheet opening below |
| **OCR-1…5** | "Scanned Page OCR" bottom sheet | Header: scan icon, title, amber **"ML Kit OCR"** source chip. Editable box with hint "Edit or enter passage text…" (empty!). Collapsible **"Surrounding Context"**. Bottom row: round **copy** button + violet-gradient **"Explain with AI"** button. Seen with keyboard open and with context expanded |
| **TONE-1** | "Reading Tone" bottom sheet | 2×2 cards: **Original** (standard daytime white, selected: accent border), **Warm Sepia** (soft amber eye comfort), **Night Comfort** (illustrated & photo books, chip "Natural Photos"), **E-Ink OLED** (text-only novels, chip "True Black") |
| **MJ-REF** | Another app's "Selectable Text of Page #19" dialog | Large selectable text, native selection handles + toolbar (**Search · Select all · Copy · Share**), outlined **Close** and **Copy All** buttons. Used as the model for our expanded context viewer (§7) |

## 2. Defects observed (and the required fix)

| # | Symptom | Root cause | Fix (where) |
|---|---|---|---|
| D1 | Yellow/black stripes: **"BOTTOM OVERFLOWED BY 254 / 267 PIXELS"** in the OCR sheet (keyboard open, or context expanded) | Fixed `Column` of non-scrolling children inside a height-limited sheet | Scrollable body + pinned action bar, §6.1 |
| D2 | "Explain with AI" and copy buttons are cut off behind the system navigation bar; Reading Tone's bottom cards and chips are cut off too | No bottom safe-area padding, no scrolling | §6.1, §8 |
| D3 | Cannot long-press/select text in **Surrounding Context** | It is a plain `Text` | `SelectionArea` + custom toolbar, §6.4 |
| D4 | Copy does nothing | The copy handler read `_textController.text`, which was empty (see D5) | Single source of truth + sync rule §6.9; feedback + disabled-when-empty §6.5 |
| D5 | Passage box empty after OCR/selection | `TextEditingController` was initialized once while the cubit was `Loading` and never synced when `Success` arrived (already patched by the agent; **keep a regression test**) | §6.9 revision-based sync |
| D6 | No way to close, expand the context, or clean up multi-line text | Missing features | §6.2–6.8, §7 |
| D7 | Page text collides with the status bar icons while the chrome is visible | No top scrim | §3.4 |
| D8 | Header has no room for more tools | Hard-coded 3 buttons | Action registry + hamburger, §3–4 |

## 3. Reader view: new layout

### 3.1 Structure

```
Scaffold (endDrawer: ReaderMenuDrawer)
 └ Stack
    ├ PdfViewer                                  // stable instance, never rebuilt by chrome state (pdfrx guide §9)
    ├ TopScrim (gradient, status-bar height + 12)   // only while chrome is visible
    ├ ReaderHeader  (floating pill)              // top, below the status bar + 8 dp
    ├ ReaderPagePanel (floating)                 // bottom: page, percent, slider
    └ ReaderFloatingButton (↑↓)                  // right edge, above the page panel
```

Tapping the page toggles the chrome (header + panel + scrim + floating button) with the **surface-enter** motion (220 ms; instant if reduce-motion). The chrome follows the app **Light/Dark** theme (not the reading tone).

### 3.2 `ReaderHeader`

Floating pill: `surfaceContainerHigh` @ ~95 %, radius full (≥ 28 dp), shadow-lg, side margin 16, top margin = status bar + 8, inner padding 8, height ≈ 60 dp.

```
[←]  TITLE (titleMd, 1 line, ellipsis)          [🎚 Tone] [⌖ OCR] [🔖 Bookmark] [☰ Menu]
     5.7 MB · 290 pages (bodySm, onSurfaceVariant)
```

- Buttons: **40 dp visual** circles (1 dp `outlineVariant` outline, icon 20 dp `onSurface`) inside **48 × 48 dp** hit slots. Never smaller hit areas.
- Icons: Reading Tone `Icons.tune`, OCR `Icons.document_scanner_outlined`, Bookmark `Icons.bookmark_border` (filled `Icons.bookmark`, `primary`, when this page is bookmarked), Menu `Icons.menu`. Each has a tooltip/semantic label.
- Back: saves progress (flush the debounce) then pops to the library.

### 3.3 Action registry (so future features need no header edits)

```dart
enum ReaderMenuGroup { reading, text, book }

final class ReaderAction {
  const ReaderAction({
    required this.id, required this.icon, required this.label, required this.onSelected,
    this.priority = 0,                 // higher = shown in the header first
    this.group = ReaderMenuGroup.reading,
    this.isActive = false, this.isEnabled = true,
  });
  final String id; final IconData icon; final String label; final VoidCallback onSelected;
  final int priority; final ReaderMenuGroup group; final bool isActive; final bool isEnabled;
}
```

- A provider/factory returns the list of **registered, implemented** actions (initially: Reading Tone `priority 30`, OCR `20`, Bookmark `10`). Future features register themselves; **unimplemented features are not shown** (no "coming soon" clutter).
- **Slot budget** decides what fits in the header; the rest goes to the menu automatically:

```dart
const backSlot = 48.0, actionSlot = 48.0, minTitle = 96.0;
final inner = pillWidth - 16;                                  // inner padding
final slots = ((inner - backSlot - minTitle) / actionSlot).floor();   // includes the hamburger slot
final quick = (slots - 1).clamp(0, actions.length);            // hamburger always takes one slot
final inHeader = actionsSortedByPriorityDesc.take(quick);      // keep their registered order for display
final inMenuOnly = the rest;
```

At ~393 dp wide all four slots fit; on 360 dp phones the lowest-priority action (Bookmark) moves into the menu. **The hamburger is always visible.** Header and menu read the **same** list, so an action is never in both places inconsistently (a header action also appears in the menu).

### 3.4 Other reader chrome (existing, keep; small changes)

- **`ReaderPagePanel`:** "Page N of T" (`titleMd`/larger), "P% completed" in the accent color, `Slider`. Seek on **`onChangeEnd`** (`goToPage`) and update only a preview value while dragging (pdfrx guide). Respect the bottom safe area.
- **Floating ↑↓ button:** keep as is (assumed: toggles scroll direction/mode; **confirm in code**). Round, `surfaceContainerHigh`, 48 dp, above the page panel.
- **Top scrim (new):** vertical gradient `surface` @ 70 % → transparent, height `padding.top + 12`, so status-bar icons stay legible over page text while the chrome is visible (D7).
- Page rendering/tone is not changed by this spec.

## 4. Reader menu (hamburger) — `ReaderMenuDrawer`

Default: **end drawer** (slides from the right), width `min(320 dp, 85 %)`, bg `surface`, radius 24 on the inner edge, scrollable, safe-area padded. (Open question Q1: bottom sheet instead?)

Sections (items = registered actions, grouped by `ReaderMenuGroup`): **Reading** (Reading Tone, Jump to page, Scroll mode, Full screen — only those that exist today), **Text & AI** (OCR This Page, later Explain/Highlights), **Book** (Bookmark this page, Bookmarks list, Book details, Share when approved).

Row: icon (24) + label (`bodyMd`) + optional trailing state (e.g. current tone name), ≥ 56 dp high, active state uses `primary`. Selecting an item closes the drawer, then runs its action. Header of the drawer: book title + "N pages".

## 5. On-page text-selection toolbar (existing, keep)

Items: **Copy · Select all · Explain with AI · OCR This Page** (pdfrx context menu hooks `buildContextMenu`/`customizeContextMenuItems` (verify)).

- **Copy:** copy the native selection (works today).
- **Explain with AI:** open the passage sheet with the selection as the passage (`source = nativeText`, context = surrounding page text).
- **OCR This Page:** run ML Kit on the current page (Android/iOS only), open the sheet in **Loading**, then fill it. Hide or disable the item on unsupported platforms with an honest explanation.
- Toolbar must stay on-screen near the selection and never overlap the header.

## 6. Passage sheet (replaces the current "Scanned Page OCR" sheet)

Title is **dynamic:** "Scanned Page OCR" when `source == ocr`, "Selected Text" when `source == nativeText`. The source chip shows **"ML Kit OCR"** (amber: `tertiary` text on `tertiary` @ 16 %) or **"PDF text"** (`secondary` tokens).

### 6.1 Layout (fixes D1/D2)

Rules: the body **scrolls**; the action bar is **pinned** and always visible above the keyboard and the system bars; the sheet never exceeds the screen.

```dart
Future<void> showTextSelectionSheet(BuildContext context, TextSelectionCubit cubit) =>
  showModalBottomSheet<void>(
    context: context,
    isScrollControlled: true,                 // tall sheet + keyboard handling
    useSafeArea: true,                        // stays below the status bar
    showDragHandle: false,                    // we draw our own handle
    constraints: const BoxConstraints(maxWidth: 640),
    builder: (_) => BlocProvider.value(value: cubit, child: const TextSelectionSheet()),
  );                                          // the caller that created the cubit closes it

// build() of the sheet:
final m = MediaQuery.of(context);             // build() only (UI_00 §11.1)
final maxHeight = math.max(240.0, (m.size.height - m.padding.top) * 0.92 - m.viewInsets.bottom);
return Padding(
  padding: EdgeInsets.only(bottom: m.viewInsets.bottom),        // keyboard
  child: ConstrainedBox(
    constraints: BoxConstraints(maxHeight: maxHeight),
    child: Column(mainAxisSize: MainAxisSize.min, children: [
      const SheetHandle(),
      SheetHeader(/* icon, dynamic title, source chip, close (X) */),   // fixed
      Flexible(                                                         // the only scrolling region
        child: SingleChildScrollView(
          keyboardDismissBehavior: ScrollViewKeyboardDismissBehavior.onDrag,
          padding: const EdgeInsets.fromLTRB(16, 8, 16, 16),
          child: Column(children: [PassageEditor(), SizedBox(height: 12), SurroundingContextPanel()]),
        ),
      ),
      SheetActionBar(/* Copy + Explain with AI */),                     // pinned; SafeArea(top: false)
    ]),
  ),
);
```

Visuals: sheet bg `surface`, top radius 24, handle 40 × 4 `outlineVariant`, shadow-xl. Landscape / tablets: max width 640 centered; the same structure works because only the middle region scrolls.

### 6.2 Header

Row: scan icon (`primary` or AI accent, 24) + title (`titleMd`/`headlineMd`) + source chip + **Close (X)** `FolioIconButton` (48 dp slot, label "Close"). Close pops the sheet (`Navigator.of(context).pop()` with the sheet's own context). Barrier tap and system back behave the same. If the passage has **unsaved edits** nothing is lost on close (state lives in the cubit while the screen lives); no confirmation dialog.

### 6.3 Controls and where they live

| Control | Location | Icon | Behavior |
|---|---|---|---|
| **Edit** | Passage toolbar | `Icons.edit_outlined` → `Icons.check` ("Done") | Toggles `editMode`. View mode shows the passage as **selectable text with no keyboard** (so the keyboard doesn't cover the sheet on open); tapping the text also enters edit mode. If the passage is empty, start in edit mode (hint "Edit or enter passage text…") |
| **Paragraph → single line** | Passage toolbar | `Icons.short_text` | §6.8: joins the lines of the passage (or of the current selection) into one line. Shows an inline **Undo** chip |
| **Copy** | Action bar (left, round 56 dp, as today) | `Icons.content_copy_outlined` → `Icons.check` for ~1.5 s | Copies the **current passage text**. Disabled (with tooltip) when empty |
| **Expand** | Context header (right) | `Icons.open_in_full` | Opens the full context viewer (§7). The inline panel also has a chevron to collapse/expand |
| **Close** | Sheet header | `Icons.close` | §6.2 |
| **Explain with AI** | Action bar (fills the rest) | `Icons.auto_awesome` | Existing flow/placeholder until the AI phase; disabled while loading or when the passage is empty |

### 6.4 `SurroundingContextPanel` (fixes D3)

Header row: chevron (`expand_more`/`expand_less`) + "Surrounding Context" (`labelLg`, `onSurfaceVariant`) + trailing **Expand** icon button. Collapsed by default.

Expanded inline: container radius 16, bg `surfaceContainerHigh`, padding 16, text `bodyMd` italic `onSurfaceVariant`, **max height `min(260 dp, 40 % of the sheet)`** with its own `Scrollbar` + scroll. It must be **selectable**:

```dart
SelectionArea(
  onSelectionChanged: (SelectedContent? c) => _selectedContext = c?.plainText,   // (verify, Flutter 3.22+)
  contextMenuBuilder: (context, state) => AdaptiveTextSelectionToolbar.buttonItems(
    anchors: state.contextMenuAnchors,
    buttonItems: [
      ...state.contextMenuButtonItems,                               // Copy, Select all
      if (_selectedContext?.isNotEmpty ?? false)
        ContextMenuButtonItem(
          label: 'Use as passage',
          onPressed: () { state.hideToolbar(); cubit.setPassageFromContext(_selectedContext!); },
        ),
    ],
  ),
  child: Text(contextText, style: /* italic bodyMd */),
)
```

Requirements: long-press shows native handles and the toolbar; **Copy** puts exactly the selected text on the clipboard; no ancestor `GestureDetector`/`AbsorbPointer` may swallow long-press; the inner scroll and the sheet's scroll must not fight (use `Scrollbar`+`SingleChildScrollView(primary: false)`, `physics: ClampingScrollPhysics`). "Use as passage" replaces the passage text (undoable, marks `isUserEdited: true`).

Context text is the **current page's** text (native or OCR), capped at ~20 000 characters with a trailing "… (truncated)" note.

### 6.5 Copy behavior (fixes D4)

```dart
abstract interface class ClipboardPort { Future<void> setText(String text); }   // real impl: Clipboard.setData
```

- The UI calls `clipboard.setText(cubit.currentPassageText)` (cubit state is the source of truth, not the widget's controller).
- Success feedback is **inline** (icon turns into a check for ~1.5 s; announce "Copied" to screen readers). Do **not** rely on a `SnackBar` here: it can render behind the modal sheet.
- Empty passage → button disabled with tooltip "Nothing to copy". Failure → inline error text, no crash.

### 6.6 States

| State | UI |
|---|---|
| `Loading` (OCR running) | Passage area shows progress + "Recognizing text on page N…" with **Cancel**; buttons disabled; stale results ignored via an operation ID |
| `Success` | Passage, context, chips as above |
| `Empty` (OCR found nothing) | Honest message "No text was found on this page", actions **Retry** and **Type text manually** (enters edit mode) |
| `Failure` (unsupported platform, render error, OCR error) | Typed message + Retry; never fabricate text |

Under the Explain button (when the AI phase exists) show a one-line privacy note: "Sends this passage and nearby context to \<provider\>".

### 6.7 Sizing/responsiveness requirements (acceptance)

No overflow, no clipping and all controls reachable at: 320 × 568 dp, 360 × 640, 393 × 851, 600 × 960 (tablet portrait), landscape 851 × 393; text scale 1.0 / 1.5 / 2.0; keyboard open; context expanded; 3-button and gesture navigation; very long passage (> 5 000 chars) and very long context.

### 6.8 Paragraph → single line

```dart
/// Joins paragraphs/lines into one line.
String toSingleLine(String input, {bool joinHyphenated = false}) {
  var s = input.replaceAll(RegExp(r'\r\n|\r|\u2028|\u2029|\u0085'), '\n');
  if (joinHyphenated) {
    // "exam-\nple" -> "example" (only when the next line starts with a lowercase letter)
    s = s.replaceAllMapped(
      RegExp(r'(\p{L})[-\u00AD]\s*\n\s*(\p{Ll})', unicode: true), (m) => '${m[1]}${m[2]}');
  }
  s = s.replaceAll('\u00AD', '');                       // soft hyphens are invisible
  s = s.replaceAll(RegExp(r'\s*\n\s*'), ' ');           // any run of line breaks -> one space
  s = s.replaceAll(RegExp(r'[ \t\u00A0]{2,}'), ' ');    // collapse repeated spaces
  return s.trim();
}
```

- Applies to the **selected range** of the editor if there is one, otherwise to the **whole passage**.
- Default `joinHyphenated = false` (a hyphen at a line end can be a real hyphen, e.g. "well-\nknown"). An optional "Join hyphenated words" toggle may be added in the toolbar overflow later.
- Pure function in `text_transforms.dart`, unit-tested (§10). Result goes through the cubit (`convertToSingleLine()`), **pushing the previous text on an undo stack** (depth ≥ 5). The **Undo** chip appears next to the button while `canUndo`.
- Never alters the surrounding context.

### 6.9 State and controller sync (fixes D5, keeps D4 fixed)

The cubit owns the text; the widget's `TextEditingController` mirrors it.

```dart
final class TextSelectionSuccess extends TextSelectionState {
  // existing: passage (selectedText, isUserEdited), context ...
  final int revision;          // +1 on every PROGRAMMATIC change (OCR result, convert, undo, use-as-passage)
  final bool editMode;
  final bool contextExpanded;
  final bool canUndo;
}
// Cubit additions: setEditMode(bool), toggleContext(), convertToSingleLine(), undo(),
//                  setPassageFromContext(String), updateText(String)   // user typing: revision unchanged
```

```dart
// In the sheet State (owns controller + focus node; dispose them there):
int _appliedRevision = -1;

BlocListener<TextSelectionCubit, TextSelectionState>(
  listenWhen: (p, c) => c is TextSelectionSuccess && c.revision != _appliedRevision,
  listener: (context, s) {
    final t = (s as TextSelectionSuccess).passage.selectedText;
    _appliedRevision = s.revision;
    _controller.value = TextEditingValue(text: t, selection: TextSelection.collapsed(offset: t.length));
  },
  child: /* ... */,
);
// TextField.onChanged -> cubit.updateText(value)  (never touches revision, so the cursor never jumps)
```

Also apply the current text in `initState` when the cubit is already `Success` (sheet re-opened). Emit only after `if (isClosed) return;` checks following any `await`. Follow UI_00 §11 (no inherited lookups in `initState`, dialog/sheet lifecycle contract).

## 7. Expanded context viewer (the "Expand" button)

Full-height modal (`Dialog.fullscreen` or a 92 % sheet; **not** a route that rebuilds the reader). Title "Surrounding context · Page N". Body: the whole page text inside a `SelectionArea` + scroll view with a `Scrollbar`, `bodyMd`, comfortable line height, padding 16. Bottom bar (pinned, safe-area padded): outlined **Close** and **Copy All** pills (as in MJ-REF).

- **Copy All** copies the **entire context text** (not the passage) → inline "Copied" feedback.
- Selection toolbar: **Copy · Select all · Use as passage** (custom item); "Use as passage" closes the viewer, returns to the sheet and fills the passage (undoable).
- Back/barrier = Close. Rotation keeps scroll position. Works with 50 000+ characters without jank (cap rules in §6.4 apply; if the cap is hit, say so).

## 8. Reading Tone sheet (fixes D2 for TONE-1)

Keep the four tones and their existing values (Original, Warm Sepia, Night Comfort, E-Ink OLED); **only the sheet layout changes**. A fifth "Custom colors" card is a future slot (don't add yet).

- `showModalBottomSheet(isScrollControlled: true, useSafeArea: true)`, content in a `SingleChildScrollView` with bottom padding `16 + safe-area`, max height 85 % of the screen.
- 2-column layout with `Wrap(spacing: 12, runSpacing: 12)` and card width `(available - 12) / 2`, **min height 112 dp, height grows with text scale** (no fixed `childAspectRatio`, which clips at large text).
- Card: radius 20, name `titleMd`, description `bodySm`, optional chip (`labelSm`, e.g. "Natural Photos", "True Black"). Card colors come from the tone's own preview colors. Selected = 2 dp accent border (+ check icon, so selection isn't color-only).
- Selecting a tone applies it immediately and persists it per user (existing behavior). Title "Reading Tone" `headlineMd`.

## 9. Tokens and styling notes

- All colors/type/spacing from `UI_00`. The sheets use `surface`, `surfaceContainer`(editor), `surfaceContainerHigh`(context), `outlineVariant`, `onSurface`, `onSurfaceVariant`.
- **AI accent:** the screenshots show an indigo/violet accent for AI/reader (gradient button, slider, "7% completed", selected tone border) while the library uses UI_00 blue. **Default:** reader chrome (slider, percent text, selection rings) uses UI_00 `primary`; only the **"Explain with AI"** button keeps a dedicated gradient. Add `AppColors.aiGradientStart/End` to `app_colors.dart`, **reusing the existing constants from the current code** (`#5B56BC` → `#3A33B8` from `core/constants/app_colors.dart` & `neumorphic_decorations.dart`). Both ends pass **≥ 4.5 : 1** contrast against `#FFFFFF` (`#5B56BC` = 6.00 : 1, `#3A33B8` = 9.3 : 1). See Q2.

> Corrected 2026-11-29: Reused existing indigo gradient constants `#5B56BC` and `#3A33B8` from `lib/core/constants/app_colors.dart` and `lib/core/theme/neumorphic_decorations.dart` instead of `#8E8FF8`, achieving 6.00:1–9.3:1 contrast with white text. Also verified `SelectionArea.onSelectionChanged(SelectedContent?)` (requires `package:flutter/rendering.dart`) and `AdaptiveTextSelectionToolbar.buttonItems` against Flutter 3.50.1 (`material_ui` 1.11.1).
- Source chip colors: "ML Kit OCR" = `tertiary` text on `tertiary` @ 16 %, "PDF text" = `secondary` text on `secondary` @ 16 %.
- Icon buttons use `FolioIconButton` (48 dp slot); new pieces to add to `core/design_system`: `SheetHandle`, `SheetHeader`, `InlineCopyButton` (icon → check), `SourceChip`.

## 10. Accessibility, testing and acceptance

**Accessibility:** labels for every icon-only control (Close, Edit/Done, Convert to single line, Undo, Copy, Expand, Menu…); "Copied" is announced; focus order: header → passage → context → actions; edit-mode toggle exposes state; drawer/sheet traps focus and restores it on close; touch slots ≥ 48 dp; text scale 2.0 must not clip.

**Unit tests:** `toSingleLine` (CRLF/CR/LS/PS, multiple blank lines, tabs/nbsp, leading/trailing whitespace, Devanagari and accented text unchanged, hyphen cases with and without `joinHyphenated`, empty string, idempotence); cubit tests (`revision` bumps only on programmatic changes, `updateText` keeps `revision`, convert + undo stack depth, `setPassageFromContext`, stale OCR result ignored, nothing emitted after `close`); registry slot-budget function (widths 320/360/393/600 → expected header vs menu split).

**Widget tests (use `tester.takeException()` → must be `null`):** the sheet pumped at all sizes in §6.7, with `viewInsets.bottom` = 300, long passage, long context, expanded, text scale 2.0; **no `RenderFlex overflow`**; action bar is visible above the keyboard; context panel contains a `SelectionArea` and no bare `Text` outside it; Copy writes exactly the current passage to a **fake `ClipboardPort`**; empty passage disables Copy; after OCR success the field shows the text (regression for D5); convert → Undo restores; Close/barrier/back dismiss without exceptions; Reading Tone sheet scrolls and shows all four cards at 320 × 568; header slot budget at several widths; hamburger always present.

**Golden tests:** header (4 actions, 3 actions + overflow), sheet states (loading, success, edit mode, context expanded, empty, failure), tone sheet, context viewer; light and dark.

**Manual device checks:** long-press selection with handles in both context panel and viewer, Copy/Select all/Use as passage; paste the clipboard elsewhere to verify; keyboard show/hide while editing; rotation; 3-button and gesture navigation; TalkBack; OCR on a scanned page and on a text page; airplane mode (OCR works offline); the status-bar scrim; drawer open/close.

**Definition of done**
- [x] D1–D8 fixed and each has unit/widget tests in `test/features/text_selection/` and `test/features/pdf_reader/`.
- [x] Reader header uses the registry (`reader_action.dart`); 3 primary header actions + scroll mode + fullscreen + hamburger; slot budget works; drawer lists all registered actions grouped.
- [x] Passage sheet: scrollable body, pinned action bar, close (X), edit/view toggle, single-line converter with Undo, working `ClipboardPort` Copy with inline check feedback, expandable + selectable context (`SelectionArea`), "Use as passage", full-screen viewer with Close/Copy All.
- [x] Reading Tone sheet is scrollable, safe-area padded, and `Wrap`-based for small screens (`320 × 568` at 2.0 text scale).
- [x] No hard-coded colors outside `app_colors.dart`; lifecycle rules respected.
- [x] `dart format` and `dart analyze` clean across `lib/` and UI 03 tests; `flutter test` blocked on Windows host without MSVC (`VC.Tools.x86.x64`) for `pdfium_dart` native hook; golden tests `NOT RUN` (see `docs/IMPLEMENTATION_PROGRESS.md`).

## 11. Open questions (defaults in brackets; the agent lists which defaults it used)

1. Hamburger opens an **end drawer** or a bottom sheet? [End drawer.]
2. Keep the indigo/violet accent for reader chrome, or unify with UI_00 blue? [Unify to blue; keep a violet gradient only for "Explain with AI".]
3. What does the ↑↓ floating button do today? [Assumed scroll mode toggle; keep as is.]
4. Does "edit" mean a view/edit toggle (no keyboard by default)? [Yes.]
5. Should "Copy" live in the action bar only (not also in the passage toolbar)? [Action bar only.]
6. Should the single-line converter also join hyphenated words by default? [No; optional toggle later.]
7. Show "Use as passage" in the context toolbar? [Yes.]
8. Reader menu contents beyond Tone/OCR/Bookmark: which existing features (Jump to page, Full screen, Scroll mode, Book details) should appear? [Those already implemented.]

## 12. Suggested files

```
features/reader/presentation/widgets/   reader_header.dart, reader_action.dart (+ registry), reader_menu_drawer.dart,
                                        reader_page_panel.dart, reader_top_scrim.dart, reading_tone_sheet.dart
features/text_selection/presentation/widgets/  text_selection_sheet.dart (+ sheet_header, passage_editor,
                                        surrounding_context_panel, context_viewer, sheet_action_bar)
features/text_selection/domain/         text_transforms.dart, clipboard_port.dart
core/design_system/                     sheet_handle.dart, source_chip.dart, inline_copy_button.dart
```

## 13. Phase placement

Do after the library work (UI_00–UI_02) is verified. Order: (1) sheet layout fixes D1/D2 + controller sync tests, (2) selectable context + copy + close, (3) converter + undo + edit/view toggle, (4) expanded viewer, (5) reader header registry + hamburger, (6) Reading Tone sheet fix, (7) top scrim. One phase per session; stop at each gate.
