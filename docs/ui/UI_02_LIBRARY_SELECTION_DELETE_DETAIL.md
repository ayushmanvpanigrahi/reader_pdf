# UI/UX 02 — Library (final design), Selection Mode, Delete Confirmation, Book Detail

**Status:** Spec for AI coding agent · **Reviewed:** 2026-11-28
**Depends on:** `UI_00_DESIGN_SYSTEM_FOLIO.md` (tokens/components), `UI_01_LIBRARY_GRID_COVERS.md` (cover thumbnail pipeline), `PACKAGE_IMPLEMENTATION_GUIDE.md`, `BLOC_ROUTING_STORAGE_GUIDE.md`
**Source designs (HTML mockups, "Folio Reader"):** `pdf_library`, `selection_mode`, `delete_confirmation_dialog`, `book_detail`. They are static Tailwind mockups with sample books and Google-hosted sample covers. **Replicate layout and behavior; never ship their images.**

> Source-of-truth rule applies: installed packages + analyzer > pub.dev docs > these specs. Code is illustrative; **(verify)** marks items to confirm.

---

## 1. What this spec changes in UI_01

UI_01 was written from screenshots of another app. These final designs **supersede** it where they differ. Apply these amendments to `UI_01_LIBRARY_GRID_COVERS.md` (edit the file so there is one truth, with a `> Amended YYYY-MM-DD` note). The thumbnail **pipeline** (queue, cache, service, tests) is unchanged.

| Topic | UI_01 said | Final design |
|---|---|---|
| Cover aspect ratio | 3:4 | **2:3** (`mainAxisExtent` formulas must use 3/2) |
| Cover radius / border | 16 dp + outline | **12 dp (`Radii.md`)**, no outline, background `surfaceContainerHigh` |
| Colors | `ColorScheme.fromSeed`, approximate hex | Explicit palettes from UI_00 §2 |
| Header | Search bar collapses on scroll, tabs pinned | **Search bar + tabs both sticky** (mock header is `sticky top-0`). Default; see §11 Q3 |
| Card text | Title + optional "last opened" subtitle | **Title (2 lines) + author (1 line) + 2 dp progress bar** (bar only when progress > 0) |
| Progress indicator | Circular ring with number, bottom-right | **Percent pill chip** bottom-right of the cover + the 2 dp bar (or dark/black 30 dp circle with blue progress arc + white tabular number when using the circular badge) |
| ⋮ button | 40–48 dp translucent scrim | Compact **22 dp** circle (`coverMenuScrim` 45 % black, 15 dp white `more_vert`) at `top: 6, right: 6`, **with a 48 dp transparent hit target** (never a large 48 dp grey circle) |
| FAB | Folder icon, "Import PDF" | `folder_open`, 56 dp, radius 16, `primaryContainer`; opens the import flow |
| Typography | ~14–16 sp titles | `titleSm` 13/17 (Mulish 600), author `bodySm` |
| Tab content | Recent = sorted grid | **Recent = list rows**, Library = grid, Folders = rows (see §3.4) |
| "Last opened" text | On grid card | Only in Recent rows and Book Detail |

## 2. Screens and routes

| Screen | Route | Notes |
|---|---|---|
| Library (grid, tabs, search) | `/library` | Entry point; hosts selection mode as a **state**, not a route |
| Delete confirmation | modal dialog | Used by card menu, selection dock, and book detail |
| Book Detail | `/book/:bookId` | Stable ID only in the URL |
| Reader | `/reader/:bookId` | Existing; "Continue Reading" and card tap go here |

The mockups do not show how Book Detail is reached. **Default:** card ⋮ menu gets a first item **"Details"** (small, intentional addition to the mock). Card tap = open Reader. See §11 Q2.

## 3. Library screen (final design)

### 3.1 Layout

```
Scaffold(backgroundColor: surface)
 ├ Sticky header: FolioSearchBar  +  FolioTabBar (Recent | Library | Folders)
 ├ Body (per tab)
 │   Library: utility row ("N books" + sort pill)  →  3-col grid
 │   Recent : "Recently opened" caption → list rows
 │   Folders: caption → folder rows
 └ FolioFab (folder_open)  [hidden in selection mode]
```

Header: top padding 16, side padding 16, search bar then 8 dp gap then tabs. Body: side padding 16, top 16, bottom 96 (clear of FAB/dock).

### 3.2 Library tab

- **Utility row:** left `"9 books"` (`bodySm`, `onSurfaceVariant`, tabular; singular "1 book"); right `FolioPillButton` with `sort` icon + current sort label (default **"Recent"**). Tapping opens a menu: Recent, Title, Date added (assumption, §11 Q5). Persist the choice.
- **Grid:** 3 columns on a phone; `crossAxisSpacing` 12, `mainAxisSpacing` 16; more columns on wider screens (use the same width-derived column logic as UI_01 §7.2 with `maxCell ≈ 140`).
- **Cell height (`mainAxisExtent`)**, computed with the text scaler so large text never overflows:

```dart
final coverH = cellW * 3 / 2;                         // 2:3 portrait
final s = MediaQuery.textScalerOf(context);
final textBlock = 8                                   // gap cover -> text
    + s.scale(17) * 2                                 // title, up to 2 lines (titleSm line height)
    + 2 + s.scale(16)                                 // author line (bodySm line height)
    + 6;                                              // bar: 4 margin + 2 height (always reserved for uniform rows)
final mainAxisExtent = coverH + textBlock;
```

### 3.3 Book card anatomy (idle)

| Part | Spec |
|---|---|
| Cover | `AspectRatio(2/3)`, radius 12, clip, bg `surfaceContainerHigh`; image via `CoverImage` from UI_01 (`BoxFit.cover`, `Alignment.topCenter`) |
| ⋮ button | top 6 / right 6, 28 dp circle, bg `surfaceContainerLowest` @ 80 %, icon `Icons.more_vert` 16 dp `onSurface`; **hit target 48 dp**; label "More options for \<title\>" |
| Percent chip | bottom 6 / right 6, pill, padding 6 × 2, bg `surfaceContainerLowest` @ 90 %, text `labelSm` `primary` tabular, 1 dp border `primary` @ 40 %. **Shown only if progress > 0** (e.g. "64%") |
| Title | `titleSm`, `onSurface`, max 2 lines, ellipsis |
| Author | `bodySm`, `onSurfaceVariant`, 1 line, ellipsis. **Hide the line if author is unknown** (never invent one) |
| Progress bar | 2 dp, `FolioProgressBar`, margin-top 4. **Shown only if progress > 0.** Fraction = `lastPage / pageCount` (matches the mock: 154/240 → 64 %) |
| Tap | Opens Reader at the saved page (§8). Press feedback = ripple on the cover + 120 ms color change |
| Gaps | cover → text 8; between title/author 2 |

Placeholders (loading / locked / corrupt / missing file) come from UI_01 §8; keep the title/author visible below them.

### 3.4 Other tabs

**Recent** (opened books only, newest first): header caption "Recently opened" (`bodySm`, `onSurfaceVariant`). Rows: container radius 12, bg `surfaceContainer`, padding 8, gap 12. Left: cover thumbnail **48 dp wide, 2:3, radius 6 (`sm`)**. Middle (flex, ellipsis): title `titleMd` (1 line), subtitle `bodySm` `"Today · Page 154 of 240"` (relative day: Today / Yesterday / "N days ago" / date). Right: percent `labelSm` `primary` tabular. Row tap = open Reader. Gap between rows 12.

**Folders:** see §11 Q1. The mock shows rows with a `folder` icon (22 dp, `primary`), name `titleMd`, count `bodySm` ("9 PDFs"), trailing `chevron_right`; row bg `surfaceContainer`, radius 12, padding 12; caption above reads "Device folders".
- **Default (recommended): app-level folders (virtual collections in the database).** The Book Detail "Folder" attribute and the "Move" action only make sense for this. The caption becomes "Folders", and tapping a folder opens the library grid filtered to it (route `/library/folder/:folderId`, same grid widget, title bar with back).
- If the user wants a **device-directory browser** instead, that requires storage-access permissions and changes the import architecture (the guides copy files into app storage). **Do not build it without explicit confirmation.**
- If Folders is out of scope for this task: show the tab with a friendly "Folders are coming soon" empty state, and **hide** Move (dock, detail) and the Folder tile (detail grid becomes 3 tiles, or fill with another attribute such as "Added").

### 3.5 Search

`FolioSearchBar` filters the **current tab** locally (title + author, case-insensitive, debounce ≈ 250 ms). The count text updates ("1 book"/"N books"); zero results show an empty-search state ("No books match "…"") with a Clear button. Overflow (⋮) in the search bar: Sort, Import PDF, Select (enter selection mode), Settings (assumption).

### 3.6 FAB (import)

`FolioFab`, icon `folder_open`, accessible label "Open PDF folder" (the mock's label; "Import PDF" is the user-facing action). Opens the import flow (file picker → duplicate check → copy → validate → insert → enqueue cover; see the storage guide). Multi-select PDFs allowed. **Hidden while in selection mode.**

- **Duplicate PDF warning dialog:** Before importing, compare the normalized title (`replaceAll(RegExp(r'[\s_]+'), ' ').trim().toLowerCase()`) against existing library books. If a match exists, show a warning dialog with **Cancel**, **Rename** (opens `_RenameBookDialog` with duplicate-title validation), and **Re-import** (replaces the existing book and its cached covers).
- **Rename dialog safety:** `_RenameBookDialog` must own and dispose its `TextEditingController` inside `State.dispose()`, never after `await showDialog(...)`, so cancelling never triggers `_dependents.isEmpty`.

## 4. Card ⋮ menu (popover)

Mock: a small menu anchored inside the card, items **Select** and **Delete** (error color), hairline divider. Only one menu open at a time; tapping elsewhere closes it.

- Items: **Details** (default addition), **Select**, divider, **Delete** (`error`).
- Implementation: `MenuAnchor` or `showMenu` anchored to the ⋮ button, styled via `FolioPopupMenu` (UI_00 §7). The framework should keep it on-screen for right-column cards (the mock's inset positioning would clip).
- Row height ≥ 48 dp (mock rows are ~32 dp: too small for touch). Text `bodySm`.
- **Select** → enters selection mode with this book pre-selected. **Delete** → confirmation dialog (§6) for this single book (the mock deletes immediately; the dialog design supersedes that).
- Long-press on a card also enters selection mode (standard; assumption, §11 Q4).

## 5. Selection mode

### 5.1 Behavior

State, not a route. Enter via ⋮ → Select, long-press, or search-bar menu. In selection mode:
- Header **replaces** search + tabs with a contextual header (below). FAB is hidden; the bottom dock appears (220 ms surface-enter).
- Tap a card toggles selection (no navigation). ⋮ menu, percent chip and progress bar are **hidden** (as in the mock).
- Selecting the last remaining deselect → **exit selection mode** (default; §11 Q4). System back or the close (X) button **exits selection mode first** (`PopScope`).
- Search/tabs state is preserved on exit.
- Selection is keyed by `bookId` (a `Set<String>`), not by list index, so it survives re-sorting and DB stream updates. Items that disappear are removed from the set.

### 5.2 Contextual header

Sticky, bg `surfaceContainer`, bottom hairline `outlineVariant` @ 40 %, padding 16 × 12. Left group: `FolioIconButton` close (36 dp, label "Exit selection mode") + title `"N selected"` (`titleMd`, tabular). Right: `FolioPillButton` `select_all` + "Select all" (when everything is selected, show "Deselect all"; assumption).

### 5.3 Selected / unselected card

| State | Spec |
|---|---|
| Unselected | Normal cover; top-right a **24 dp hollow circle**: 2 dp border `onSurface` @ 70–80 %, fill `surfaceContainerLowest` @ 60 % |
| Selected | **2 dp `primary` ring outside the cover**, image at 90 % opacity, top-right **24 dp filled circle** `primary` with `Icons.check` (`onPrimary`, ≈14 dp) |
| Text | Title + author only (no chip/bar) |
| Semantics | Checkbox semantics: `checked` true/false, label = title, plus count context |

Color/ring changes use the state-change motion (120 ms).

### 5.4 Bottom action dock

Fixed to the bottom (respect the safe-area inset), bg `surfaceContainerHigh`, top hairline `outlineVariant` @ 40 %, padding 16 × 12, **3 equal buttons**, each icon (16) above `bodySm` label, radius 12, hover/press `surfaceContainerHighest`:

| Action | Behavior |
|---|---|
| **Move** | Opens a "Move to folder" bottom sheet (folders, "New folder", "No folder"). Hidden if Folders is out of scope |
| **Share** | Shares the selected PDF file(s) through the OS share sheet. Needs a share plugin **not in the current package list** (e.g. `share_plus`): verify current version/API, add it for this feature only, record it in the progress file, and run the package verification steps. Disabled/hidden if not approved |
| **Delete (N)** | `error` color; opens the confirmation dialog for N books (§6) |

Disabled when 0 selected (not reachable with the "auto-exit at 0" default, but keep the guard).

## 6. Delete confirmation dialog

Modal, centered, over a **scrim** (`surfaceContainerLowest` @ 60 % light / 75 % dark). The mock dims the library behind it; the real library is simply behind the scrim.

```
┌─────────────────────────────────────────┐   radius 24, bg surfaceContainerHigh,
│ (🗑)  Delete 2 PDFs?                     │   padding 24, border outlineVariant@40%,
│       <body text>                       │   shadow-xl, max width 384
│ ┌─────────────────────────────────────┐ │
│ │ [cover 32w] Title            4.8 MB │ │   preview list: bg surfaceContainer,
│ │ ─────────────────────────────────── │ │   radius 12, padding 12, dividers
│ │ [cover 32w] Title            6.2 MB │ │   outlineVariant@30%
│ └─────────────────────────────────────┘ │
│                        [Cancel] [Delete]│   Cancel: text button (onSurfaceVariant)
└─────────────────────────────────────────┘   Delete: filled error/onError, radius 16
```

- Icon: 40 dp circle `errorContainer` with `Icons.delete_forever` (`onErrorContainer`, 16–20 dp), top-aligned left of the title.
- Title (`titleMd`, Mulish): `"Delete 2 PDFs?"`, `"Delete 1 PDF?"`/`"Delete “<title>”?"` for a single book.
- Preview rows: cover 32 dp wide (2:3, radius 6), title `titleSm` (1 line), size `bodySm` tabular (`4.8 MB`). **Cap at ~3 visible rows, scroll inside the list, or show "+N more"** for big selections (improvement).
- Actions right-aligned, gap 8: **Cancel** (padding 16 × 8, radius 16, hover `surfaceContainerHighest`), **Delete** (filled `error`, text `onError`, `labelLg`).
- **Default focus on Cancel**, not Delete. Tap on scrim = cancel. Back = cancel.
- Accessibility: `alertdialog` semantics, label = title, description = body text.

### 6.1 Dialog copy must match real behavior (important)

The mock says *"These files will be permanently removed from your device storage."* In our architecture the app imports a **managed copy** of each PDF; deleting removes the app's copy and its data, **not the user's original file** (if the user picked it from elsewhere). Use accurate text. Proposed (confirm with the user, §11 Q6):

- Body: **"This removes the PDF from Folio Reader. Reading progress, bookmarks, highlights and AI chats for it will also be deleted. Your original file is not affected."**
- If counts are available, add one line: "Includes 12 highlights, 3 bookmarks and 4 chats." (optional improvement).
- If the app's copy is the only copy (e.g., imported from a temporary location), say so clearly instead of "original file is not affected".

### 6.2 What "delete" does (repository contract)

```dart
final class DeleteBooksResult {
  const DeleteBooksResult({required this.deleted, required this.failed});
  final List<String> deleted;                 // bookIds
  final Map<String, AppFailure> failed;       // bookId -> reason
}
Future<DeleteBooksResult> deleteBooks(Set<String> bookIds);
```

Order of operations (per book): (1) in **one DB transaction** delete the book row and dependents (progress, bookmarks, highlights, conversations/messages, memories, OCR cache; use `ON DELETE CASCADE`); (2) delete the managed PDF file; (3) delete its cover thumbnails. If step 1 fails, nothing else happens. If step 2/3 fail after step 1 succeeded, record the orphan path in a small "pending cleanup" list swept at app start (never leave a DB row pointing to a missing file, and never leave silent orphan files forever).

After deletion: show a `SnackBar` ("2 PDFs deleted"; if some failed: "1 deleted, 1 couldn't be deleted" with a **Retry** action). There is **no undo** (the dialog already warns). Clear selection and exit selection mode on success.

## 7. Book Detail screen

### 7.1 Layout (single column, max width ≈ 448 dp, centered)

```
Header (sticky, bg surface, padding 16×12):
  [←] (40 dp icon button)      "Book Details" (titleMd, centered, ellipsis)      [🔖] (40 dp, favorite)
Content (padding 16 sides, top 8, bottom 24, section gap 24):
  Cover + title block (centered, gap 16)
  Reading progress card
  2×2 attribute grid (gap 12)
  (spacer: pushes actions to the bottom when content is short)
  Actions: primary button, then 3 secondary tiles
```

Use `CustomScrollView` with `SliverFillRemaining(hasScrollBody: false)` so the actions sit at the bottom on tall screens but scroll naturally on short ones.

| Block | Spec |
|---|---|
| Header favorite button | `Icons.bookmark` (filled, `primary`) when favorite, `bookmark_border` when not; label "Toggle favorite" (state-aware: "Remove from favorites"). Name the field `isFavorite`. (The icon resembles reader page-bookmarks; see §11 Q7) |
| Cover | width **176 dp**, 2:3, radius 12, shadow-lg, bg `surfaceContainerHigh`, `BoxFit.cover` (use the cached cover; high-res 512 bucket is fine) |
| Title | `headlineMd` (Mulish 700), centered, balanced wrap, max width 320 |
| Author | `bodyMd`, `onSurfaceVariant`, centered. Hide if unknown |
| Progress card | radius 12, bg `surfaceContainer`, padding 16, gap 8. Row: "Reading progress" (`bodySm`, `onSurfaceVariant`) left; `"Page 154 of 240 · 64%"` (`labelSm`, `primary`, tabular) right. Below: 8 dp `FolioProgressBar` |
| Attribute tiles | `FolioStatTile` ×4 in a 2-col grid: **Pages** (`240`), **File size** (`4.8 MB`), **Last opened** (`Today`/`Yesterday`/date or "Never"), **Folder** (name, ellipsis; "No folder"). Numbers tabular |
| Primary action | `FolioPrimaryButton` `menu_book` + **"Continue Reading"** → `/reader/:bookId` at the saved page. If progress is 0 use **"Start Reading"** (assumption) |
| Secondary actions | 3-column grid, gap 8: **Share**, **Move**, **Delete** (Delete in `error`). Tiles: radius 12, bg `surfaceContainerHigh`, padding 12 vertically, icon (16) above `bodySm` label |

Behaviors:
- **Delete** → same confirmation dialog (single book) → on success pop to `/library` and show the snackbar.
- **Move** → folder sheet (hidden if Folders out of scope; then the Folder tile and Move are removed).
- **Share** → OS share sheet with the PDF (see §5.4 plugin note).
- Missing/locked/corrupt file: show a warning banner (`errorContainer`) under the header, disable "Continue Reading", keep **Delete** available, and offer "Locate file / Remove" (copy to be defined).
- Loading shows skeleton blocks (flat `surfaceContainerHigh`); error shows retry.

## 8. State, data, navigation

### 8.1 Cubits

```dart
// Library (extends the cubit from UI_01)
final class LibraryState {
  const LibraryState({ /* status, items, query, tab, sort, failure from UI_01 */
    this.selectionMode = false,
    this.selectedIds = const {},
  });
  final bool selectionMode;
  final Set<String> selectedIds;
}
// Cubit methods: enterSelection(id), toggleSelection(id), selectAll(), clearSelection(),
//                deleteSelected() -> DeleteBooksResult, moveSelected(folderId)
```

```dart
// BookDetailCubit(bookId)  (factory in get_it, BlocProvider(create:))
// state: loading | loaded(BookDetail) | notFound | failure
// actions: toggleFavorite(), delete(), move(folderId?), continueReading()
```

Rules from the guides apply: factory registration, `isClosed` checks after `await`, stream subscriptions closed, stale-result guards, one-time effects (snackbar/navigation) through `BlocListener`, never emit success after a failed repository call.

### 8.2 Data fields required (add if missing)

`Books`: `id`, `title`, `author?`, `relativePath`, `contentHash`, `pageCount`, `sizeBytes`, `addedAt`, `lastOpenedAt?`, `lastPage`, `isFavorite`, `folderId?`. Derived: `progress = lastPage / pageCount` (clamped 0–1; 0 when `pageCount` is 0).
`Folders` (only if in scope): `id`, `name`, `createdAt`; unique name per user; deleting a folder moves its books to "No folder" (never deletes books).

**Author/title metadata:** PDFs rarely carry reliable metadata. Title = PDF metadata title if available (verify whether the installed pdfrx exposes document metadata; if not, derive from the file name), otherwise file name without extension. Author is **optional and user-editable**; never fabricate one.

### 8.3 Navigation

`/library` → card tap `context.push('/reader/$id')`; menu "Details" / (any future entry) `context.push('/book/$id')`; detail → "Continue Reading" `context.push('/reader/$id')`. Pass IDs only. Handle a missing/deleted `bookId` with a not-found state or redirect to `/library`.

## 9. Accessibility (screen-specific, on top of UI_00 §9)

- ⋮ (28 dp visual) and header icon buttons have 48 dp hit targets and labels.
- Selection mode: each card exposes checkbox semantics; announce "N selected" changes (live region) and "Selection mode, back to exit".
- Dialog: default focus on Cancel; destructive action is not the keyboard default; screen readers read title then body.
- Percent chip and progress bar are decorative duplicates: expose a single semantic "64 percent read".
- Text scale 200 %: card text block, tabs, header, dock labels, dialog buttons must not clip (use computed `mainAxisExtent`; allow dock/tile labels to wrap to two lines).
- Haptics: light impact on entering selection mode (optional).

## 10. Testing and acceptance

**Widget/golden tests (light + dark, text scale 1.0 and 2.0):** library header (search + tabs), idle card (with/without progress, no author, long title), selected/unselected card, Recent row, Folder row, selection header, bottom dock, ⋮ menu, delete dialog (1 item, 2 items, many items), book detail (normal, no author, no progress, missing file).

**Cubit tests (`bloc_test`):** enter/toggle/select-all/clear selection; auto-exit at 0; selection survives re-sort; selection pruned when items vanish; `deleteSelected` success, partial failure, total failure; closed-while-awaiting; detail load/notFound/favorite toggle/delete.

**Repository tests (in-memory Drift):** cascade delete removes progress/bookmarks/highlights/chats; file + cover cleanup called; pending-cleanup record created when file deletion fails; progress = lastPage/pageCount edge cases (0 pages, last page > pageCount).

**Manual checks:** back button exits selection first; long-press enters selection; menu stays on screen for right-column cards; keyboard/TalkBack operation of selection and dialog; delete of 1 and N books; delete while thumbnails are generating; rotate/resize; very long titles; RTL.

**Definition of done**
- [x] UI_01 amendments and Library bug fixes (compact 22 dp ⋮ scrim, black+blue circular badge option, Duplicate PDF Warning Dialog, safe `_RenameBookDialog` disposal) documented and implemented.
- [ ] Selection mode, contextual header, bottom action dock, multi-book delete confirmation dialog (`deleteBooks`), and Book Detail screen (`/book/:bookId`) implemented in `LibraryScreen` / `AppRouter` (still pending; `FolioSelectionRing`, `FolioStatTile`, `FolioDialog` are ready in `lib/core/design_system/`).
- [x] Existing library components use `core/design_system` tokens (`dart analyze lib` clean).
- [ ] Single-book delete uses a confirmation dialog in `LibraryScreen`; batch delete dialog and accurate copy (§6.1) still pending with selection mode.
- [ ] No `share_plus` added yet; Move/Folders gated behind user confirmation (`FoldersComingSoon` placeholder active).
- [ ] UI_02 widget/cubit/repository tests written and executed (note: host `flutter test` currently blocked on Windows by `pdfium_dart` missing MSVC `VC.Tools.x86.x64`; see `docs/IMPLEMENTATION_PROGRESS.md`).

## 11. Open questions (defaults in brackets; the agent must list which defaults it used)

1. **Folders:** app-level folders (virtual collections) or device-directory browser? [App-level folders, with the filtered-grid screen.] Is Folders in scope for this task? [Yes if the user confirms; otherwise "coming soon" and hide Move/Folder tile.]
2. **How do users reach Book Detail?** [Add "Details" to the card ⋮ menu.]
3. **Header:** sticky search + tabs (mock) or collapsing search (UI_01)? [Sticky, per the mock.]
4. **Selection:** long-press enters selection; auto-exit when the last item is deselected? [Yes / Yes.]
5. **Sort options** behind the pill? [Recent, Title, Date added.]
6. **Delete copy** and whether to show impact counts. [Text in §6.1; counts optional.]
7. **Favorite icon:** keep the bookmark icon from the mock, or use a star to avoid confusion with in-reader page bookmarks? [Keep the mock's icon; field named `isFavorite`.]
8. **Share:** approve adding a share plugin for this feature? [Ask before adding; hide Share until approved.]
9. **Author:** show only when known and allow editing? [Yes.]

## 12. Inconsistencies found in the mockups (resolved above)

| Where | Issue | Resolution |
|---|---|---|
| Library mock vs selection mock | Library mock's JS uses a **floating bar** (Cancel/Delete) for selection; the dedicated selection design uses a **contextual header + bottom dock** | Use the dedicated design (§5) |
| Library mock | ⋮ "Delete" removes instantly, but a delete confirmation design exists | Always confirm (§6) |
| Delete dialog | Copy says files are "permanently removed from your device storage", which is inaccurate for managed copies | Corrected copy, §6.1 |
| Folders tab | Caption "Device folders" (Downloads, 14 PDFs) conflicts with the app-managed-storage architecture and with the Move action | App-level folders by default (§3.4) |
| Entry to Detail | Not shown in any mock | "Details" menu item (§2, §4) |
| Menu geometry | Popover is inset inside the cover (tight, ~32 dp rows) | Anchored menu, 48 dp rows (§4) |
| Touch targets | ⋮ 28 dp, header icons 36–40 dp | Visual size kept, hit targets 48 dp |
| Progress bars | Tailwind fractions (`w-2/3`, `w-2/5`, `w-1/12`) are approximations | Use the real fraction |
| Hover scale 1.02 | Web-only effect | Not implemented |
| Unused font link | Spline Sans Mono is loaded but no token uses it | Not bundled |

## 13. Phase placement

Order: (1) UI_00 design system (theme, tokens, components) → (2) amend UI_01 and finish the Library + covers → (3) selection mode + delete flow (needs `deleteBooks` repository method) → (4) Book Detail (needs reader route + progress data) → (5) Folders/Move/Share only after the user answers §11 Q1/Q8. Build against fake repositories if the real ones aren't ready (same interface), and say so in the progress file.
