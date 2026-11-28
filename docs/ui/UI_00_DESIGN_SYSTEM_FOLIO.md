# UI 00 — Design System ("Folio Reader")

**Status:** Source of truth for colors, type, spacing, radii, motion, icons and base components.
**Extracted from:** the Tailwind config and markup of 4 HTML mockups (`pdf_library`, `selection_mode`, `delete_confirmation_dialog`, `book_detail`). Values below are copied from those files, not estimated.
**Reviewed:** 2026-11-28
**Rule:** Screens (UI_01, UI_02, …) must use these tokens. **No hard-coded colors, sizes or font names in widgets.** If a screen spec conflicts with this file, this file wins unless the user says otherwise.

> Code is illustrative. The analyzer and the installed Flutter SDK decide exact API names (e.g. `ColorScheme` parameter names, `Color.withValues`). Items marked **(verify)** must be checked against the installed SDK/package.

---

## 1. Platform mapping (HTML → Flutter)

| Mockup (Tailwind) | Flutter |
|---|---|
| `class="dark"` + `dark:` variants | `ThemeMode` (`light` / `dark` / `system`) with two `ColorScheme`s |
| `bg-light-surface`, `text-dark-on-surface`, … | `Theme.of(context).colorScheme.surface`, `.onSurface`, … |
| `rounded-md` etc. | **Custom radii** (§4). Tailwind's defaults are overridden: `md` = 12, not 6 |
| `gap-gutter-md`, `px-page-margin` | `Space.md`, `Space.pageMargin` (§4) |
| `text-title-sm` … | `AppText.titleSm` … (§3) |
| `…/40`, `…/80`, `…/90` color suffixes | Alpha 0.4 / 0.8 / 0.9 (`color.withValues(alpha: 0.4)`) |
| `ring-2 ring-primary` | A **2 dp outside stroke** (see §7.3). Not a `Border` inside the box |
| `aspect-[2/3]` | `AspectRatio(aspectRatio: 2 / 3)` |
| `tabular-nums` | `FontFeature.tabularFigures()` |
| Material Symbols Outlined | Flutter `Icons.*` (mapping in §6); no extra icon package needed |
| `max-w-md mx-auto` (page container) | Mock is phone-sized; on wider screens keep content centered, max ~448 dp for single-column screens (detail, dialogs). Grid screens may widen with more columns |

## 2. Color tokens

Two complete palettes. Build **explicit `ColorScheme`s** from these values. **Do not** use `ColorScheme.fromSeed`.

| Role | Light | Dark |
|---|---|---|
| primary | `#0059BA` | `#ACC7FF` |
| onPrimary | `#FFFFFF` | `#002F68` |
| primaryContainer | `#2C72D9` | `#508FF8` |
| onPrimaryContainer | `#FEFCFF` | `#002759` |
| secondary | `#4A5E87` | `#B2C7F5` |
| onSecondary | `#FFFFFF` | `#1A3055` |
| secondaryContainer | `#BACFFD` | `#344970` |
| onSecondaryContainer | `#435880` | `#A4B8E6` |
| tertiary | `#894E00` | `#FFB873` |
| onTertiary | `#FFFFFF` | `#4B2800` |
| tertiaryContainer | `#AC6300` | `#D37B02` |
| onTertiaryContainer | `#FFFBFF` | `#3F2100` |
| error | `#BA1A1A` | `#FFB4AB` |
| onError | `#FFFFFF` | `#690005` |
| errorContainer | `#FFDAD6` | `#93000A` |
| onErrorContainer | `#93000A` | `#FFDAD6` |
| background / surface | `#F9F9FF` | `#11131A` |
| onBackground / onSurface | `#191C22` | `#E1E2EB` |
| surfaceDim | `#D8D9E2` | `#11131A` |
| surfaceBright | `#F9F9FF` | `#373940` |
| surfaceContainerLowest | `#FFFFFF` | `#0B0E14` |
| surfaceContainerLow | `#F2F3FC` | `#191C22` |
| surfaceContainer | `#ECEDF6` | `#1D2026` |
| surfaceContainerHigh | `#E7E8F1` | `#272A31` |
| surfaceContainerHighest | `#E1E2EB` | `#32353C` |
| surfaceVariant | `#DEE2F1` | `#424753` |
| onSurfaceVariant | `#424753` | `#C2C6D5` |
| outline | `#727784` | `#8C909E` |
| outlineVariant | `#C2C6D5` | `#424753` |
| inverseSurface | `#2E3037` | `#E1E2EB` |
| onInverseSurface | `#EFF0F9` | `#2E3037` |
| inversePrimary | `#ACC7FF` | `#005BBF` |

Usage conventions seen in the mockups:
- **Page background:** `surface`. **Cards/tiles:** `surfaceContainer`. **Controls (search bar, icon buttons, pills):** `surfaceContainerHigh`. **Menus/popovers/dock bars:** `surfaceContainerHighest` or `surfaceContainerHigh`. **Progress tracks:** `surfaceContainerHighest`.
- **Primary action button / FAB:** background `primaryContainer`, content `onPrimaryContainer`.
- **Accent text/icons/progress fill/selection ring:** `primary`.
- **Destructive:** text/icons `error`; filled destructive button `error` + `onError`; soft destructive chip/icon-circle `errorContainer` + `onErrorContainer`.
- **Hairlines:** `outlineVariant` at 40 % alpha (30 % inside dialog lists).
- **Overlay scrims on covers** (⋮ button, percent chip): `surfaceContainerLowest` at 80 % / 90 % alpha for light/dark theme chips; for the compact 22 dp ⋮ circular scrim on arbitrary PDF covers use `coverMenuScrim` (`#73000000`, 45 % black) with white icon (`coverBadgeForeground`, `#FFFFFFFF`), and for the circular reading-progress badge use `coverBadgeBackground` (`#EB11131A`, 92 % dark/black), `coverProgressFill` (`#FF60A5FA`, blue), `coverProgressTrack` (`#38FFFFFF`), and `coverBadgeForeground` (`#FFFFFFFF`).

```dart
// core/design_system/app_colors.dart (illustrative)
const lightColorScheme = ColorScheme(
  brightness: Brightness.light,
  primary: Color(0xFF0059BA), onPrimary: Color(0xFFFFFFFF),
  primaryContainer: Color(0xFF2C72D9), onPrimaryContainer: Color(0xFFFEFCFF),
  secondary: Color(0xFF4A5E87), onSecondary: Color(0xFFFFFFFF),
  secondaryContainer: Color(0xFFBACFFD), onSecondaryContainer: Color(0xFF435880),
  tertiary: Color(0xFF894E00), onTertiary: Color(0xFFFFFFFF),
  tertiaryContainer: Color(0xFFAC6300), onTertiaryContainer: Color(0xFFFFFBFF),
  error: Color(0xFFBA1A1A), onError: Color(0xFFFFFFFF),
  errorContainer: Color(0xFFFFDAD6), onErrorContainer: Color(0xFF93000A),
  surface: Color(0xFFF9F9FF), onSurface: Color(0xFF191C22),
  surfaceDim: Color(0xFFD8D9E2), surfaceBright: Color(0xFFF9F9FF),
  surfaceContainerLowest: Color(0xFFFFFFFF), surfaceContainerLow: Color(0xFFF2F3FC),
  surfaceContainer: Color(0xFFECEDF6), surfaceContainerHigh: Color(0xFFE7E8F1),
  surfaceContainerHighest: Color(0xFFE1E2EB),
  onSurfaceVariant: Color(0xFF424753),
  outline: Color(0xFF727784), outlineVariant: Color(0xFFC2C6D5),
  inverseSurface: Color(0xFF2E3037), onInverseSurface: Color(0xFFEFF0F9),
  inversePrimary: Color(0xFFACC7FF),
);
// darkColorScheme: same structure with the Dark column above.
```

`surfaceVariant`, `background`, `onBackground` are deprecated in recent `ColorScheme`; use `surface`/`onSurface`, and keep `surfaceVariant` only in a `ThemeExtension` if a widget truly needs it **(verify)**.

**Sepia and Custom-color reader themes are not in these mockups.** They apply to the Reader only and get their own spec. The library, detail, dialogs and settings follow Light/Dark/System with the palettes above.

## 3. Typography

Fonts: **Mulish** (display, headline, title) and **Instrument Sans** (body, label). Bundle them as **assets** (do not rely on runtime font download; the app must work offline). Weights needed: Mulish 600, 700; Instrument Sans 400, 500, 600. Both are open-source Google Fonts; confirm the license files and ship them **(verify)**. Provide a fallback (`fontFamilyFallback`) so a missing glyph (e.g. Devanagari for Hindi titles) falls back to the system font instead of tofu boxes.

| Token | Family | Size / Line height | Weight | Letter spacing | Flutter `height` |
|---|---|---|---|---|---|
| displayLg | Mulish | 36 / 42 | 700 | -0.5 | 1.167 |
| displayLgMobile | Mulish | 28 / 34 | 700 | -0.25 | 1.214 |
| headlineMd | Mulish | 22 / 28 | 700 | -0.2 | 1.273 |
| titleMd | Mulish | 16 / 22 | 600 | 0 | 1.375 |
| titleSm | Mulish | 13 / 17 | 600 | 0 | 1.308 |
| bodyMd | Instrument Sans | 14 / 20 | 400 | 0 | 1.429 |
| bodySm | Instrument Sans | 12 / 16 | 400 | 0.1 | 1.333 |
| labelLg | Instrument Sans | 14 / 20 | 600 | 0.1 | 1.429 |
| labelSm | Instrument Sans | 11 / 14 | 500 | 0.2 | 1.273 |

Mapping into `TextTheme`: `displayLarge←displayLg`, `headlineMedium←headlineMd`, `titleMedium←titleMd`, `titleSmall←titleSm`, `bodyMedium←bodyMd`, `bodySmall←bodySm`, `labelLarge←labelLg`, `labelSmall←labelSm`. Anything the mock calls "label" text (e.g. button text, "Select all") uses an Instrument Sans label style; "Reading progress" caption uses `bodySm` with the label family.

Rules:
- Numbers that change or align (percent, page counts, sizes, selection count) use **tabular figures**.
- Everything must respect the user's text scale (`MediaQuery.textScaler`). Layouts compute heights from the scaled text (see UI_01/UI_02), never fixed pixel heights for text.
- Headings that may wrap use balanced wrapping where available; otherwise center-align short titles.
- Keep all user-visible strings in one place (e.g. `l10n`/ARB later); don't inline strings in deep widgets.

```dart
abstract final class AppText {
  static const _mulish = 'Mulish';
  static const _body = 'InstrumentSans';
  static const titleSm = TextStyle(fontFamily: _mulish, fontSize: 13, height: 17 / 13, fontWeight: FontWeight.w600);
  static const titleMd = TextStyle(fontFamily: _mulish, fontSize: 16, height: 22 / 16, fontWeight: FontWeight.w600);
  static const headlineMd = TextStyle(fontFamily: _mulish, fontSize: 22, height: 28 / 22, fontWeight: FontWeight.w700, letterSpacing: -0.2);
  static const bodyMd = TextStyle(fontFamily: _body, fontSize: 14, height: 20 / 14, fontWeight: FontWeight.w400);
  static const bodySm = TextStyle(fontFamily: _body, fontSize: 12, height: 16 / 12, fontWeight: FontWeight.w400, letterSpacing: 0.1);
  static const labelLg = TextStyle(fontFamily: _body, fontSize: 14, height: 20 / 14, fontWeight: FontWeight.w600, letterSpacing: 0.1);
  static const labelSm = TextStyle(fontFamily: _body, fontSize: 11, height: 14 / 11, fontWeight: FontWeight.w500, letterSpacing: 0.2);
  static const tabular = [FontFeature.tabularFigures()];
}
```

## 4. Spacing, radii, elevation

```dart
abstract final class Space { static const xs = 4.0, sm = 8.0, md = 12.0, lg = 16.0, xl = 24.0, section = 32.0, pageMargin = 16.0; }
abstract final class Radii { static const sm = 6.0, base = 10.0, md = 12.0, lg = 16.0, xl = 24.0; static const full = 9999.0; }
```

Typical use: page side margin 16; grid gaps 12 (x) / 16 (y); card inner gaps 8 / 2; section gap 24; control padding 16×12; pill buttons `Radii.full`.

Shadows (Tailwind equivalents; use sparingly, mostly in dark mode they are barely visible):
- **shadow-lg** (book cover on detail, FAB, menus, floating bars): `BoxShadow(offset: (0,10), blur: 15, spread: -3, color: 0x1A000000)` + `BoxShadow(offset: (0,4), blur: 6, spread: -4, color: 0x1A000000)`.
- **shadow-xl** (dialogs): `BoxShadow(offset: (0,20), blur: 25, spread: -5, color: 0x1A000000)` + `BoxShadow(offset: (0,8), blur: 10, spread: -6, color: 0x1A000000)`.

## 5. Motion

| Token | Duration | Curve | Use |
|---|---|---|---|
| state-change | 120 ms | `Curves.easeOut` | hover/press/selection color changes, tab color, chip fade |
| surface-enter | 220 ms | `Cubic(0.2, 0, 0, 1)` | dialogs, menus, bottom docks entering |

Press feedback on FAB: scale to 0.95 (active). Cover hover zoom (1.02) in the mock is a web hover effect: **do not implement on touch**. Respect "reduce motion": swap animations for instant state changes (`MediaQuery.disableAnimationsOf`).

## 6. Icons

The mockups use Material Symbols Outlined (16 px unless noted; `text-title-md`). Use Flutter `Icons` equivalents (all exist in the SDK **(verify names with the analyzer)**):

| Symbol | Flutter | Where |
|---|---|---|
| search | `Icons.search` | search bar |
| more_vert | `Icons.more_vert` | overflow (search bar, card) |
| sort | `Icons.sort` | sort pill |
| arrow_back | `Icons.arrow_back` | detail header |
| bookmark (filled) | `Icons.bookmark` (inactive: `Icons.bookmark_border`) | favorite toggle |
| menu_book | `Icons.menu_book` | Continue Reading |
| share | `Icons.share` | Share |
| drive_file_move | `Icons.drive_file_move` (or `_outlined`) | Move |
| delete | `Icons.delete_outline` | Delete |
| delete_forever | `Icons.delete_forever` | delete dialog |
| close | `Icons.close` | exit selection |
| select_all | `Icons.select_all` | select all |
| check | `Icons.check` | selected badge |
| folder / folder_open | `Icons.folder` / `Icons.folder_open` | folders / FAB |
| chevron_right | `Icons.chevron_right` | folder row |

Default icon size 16–18 dp inside controls (the mock uses 16 px). Headline-size icons (22 dp) for folder rows and the FAB.

## 7. Base components (build once in `core/design_system/`, reuse everywhere)

The mockups tag these `data-component-id`s. Implement each as a reusable widget; screens must not re-style them.

### 7.1 `searchbar-standard` → `FolioSearchBar`
Pill (`Radii.full`), background `surfaceContainerHigh`, padding 16 × 12, gap 12. Leading `search` icon (`onSurfaceVariant`, 16), text field (`bodyMd`, hint "Search your library" in `onSurfaceVariant`, no border, no fill, no underline), trailing `more_vert` (`onSurfaceVariant`, hover/press → `onSurface`). Accessible label "Search your library". Overflow button needs a **48 × 48 dp hit target** even though the icon is 16.

### 7.2 `tabs-horizontal` → `FolioTabBar`
Equal-width tabs (3 columns), height ≈ 12 + 20 + 12 padding, `labelLg`. Active: text `primary` + 2 dp bottom border `primary`. Inactive: `onSurfaceVariant`, transparent border. Container bottom hairline `outlineVariant` 40 %. Color transition = state-change. Implement with `TabBar` customised (indicator weight 2, `indicatorSize: tab`, divider color as above) or a custom widget; keyboard/semantics must expose selected tab.

### 7.3 `card-interactive` → `BookCard` (see UI_02 for anatomy)
Cover: `AspectRatio(2/3)`, radius `md` (12), clip, background `surfaceContainerHigh`. **Selection ring** (selection mode): a 2 dp stroke in `primary` drawn **outside** the 12 dp radius (e.g. wrap in a `DecoratedBox` with `position: foreground` and a border inset by -2, or an `Padding(2)` + outer `DecoratedBox`), so it doesn't shrink the image.

### 7.4 `button-primary` → `FolioPrimaryButton`
Full-width, background `primaryContainer`, content `onPrimaryContainer`, radius `lg` (16), padding 16 × 12, icon (16) + `labelLg` label, gap 8. Pressed/hover: 90 % opacity. Disabled: 38 % alpha on content, 12 % on container (Material convention).

### 7.5 `button-icon` → `FolioFab`
56 × 56, radius `lg` (16), background `primaryContainer`, icon `onPrimaryContainer` (22), shadow-lg, press scale 0.95 (state-change), bottom 24 / right 20 from safe area, focus ring `primary` 2 dp. Use a `FloatingActionButton` with custom shape/colors **or** a custom widget; keep `heroTag: null`/unique if several exist.

### 7.6 `button-icon-subtle` → `FolioIconButton`
Circle (`Radii.full`), 36–40 dp visual (`surfaceContainerHigh` background, `onSurface` icon 16). Always wrap with a ≥ 48 dp hit target. Needs a tooltip/semantic label.

### 7.7 `button-with-icon` → `FolioPillButton`
Pill, background `surfaceContainerHigh` (hover/press `surfaceContainerHighest`), padding 12 × 4, icon (16) + `bodySm` label, gap 4. Used for the sort pill and "Select all".

Also needed by the screens (no `data-component-id` in the mockups, so define them here once):
- **`FolioPopupMenu`** (card ⋮ menu): radius `md`, background `surfaceContainerHighest`, 1 px `outlineVariant` 40 % border, shadow-lg, items `bodySm`, padding 12 × 8 (increase to ≥ 48 dp row height for touch), destructive item in `error`, hairline divider between items.
- **`FolioDialog`** (alert dialog): radius `xl` (24), background `surfaceContainerHigh`, padding 24, 1 px border `outlineVariant` 40 %, shadow-xl, max width 384, scrim `surfaceContainerLowest` at 60 % (light) / 75 % (dark). Any dialog containing a `TextField` must own and dispose its `TextEditingController` inside a dedicated `StatefulWidget`'s `State.dispose()` (never dispose a controller immediately after `await showDialog(...)` while the route's pop transition is still active, which causes a `_dependents.isEmpty` assertion on Cancel).
- **`FolioStatTile`** (detail attributes): radius `md`, background `surfaceContainer`, padding 12, label `bodySm` `onSurfaceVariant`, value `titleMd` `onSurface`.
- **`FolioProgressBar`**: track `surfaceContainerHighest`, fill `primary`, fully rounded; heights: 2 dp (card), 8 dp (detail). Takes a real `0..1` fraction (the mock's `w-2/3`, `w-2/5` are rough Tailwind fractions; don't copy them).

## 8. Theme wiring

```dart
ThemeData buildTheme(ColorScheme cs) => ThemeData(
  useMaterial3: true,
  colorScheme: cs,
  scaffoldBackgroundColor: cs.surface,
  textTheme: appTextTheme(cs),                   // maps AppText styles; sets colors from cs
  dividerColor: cs.outlineVariant.withValues(alpha: 0.4),
  splashFactory: InkSparkle.splashFactory,       // optional; keep ripple subtle
  // dialogTheme / popupMenuTheme / tabBarTheme / iconTheme set from the component specs above
);
```

`MaterialApp(theme: buildTheme(lightColorScheme), darkTheme: buildTheme(darkColorScheme), themeMode: <user setting, default system>)`. Persist the theme choice via the preferences layer (not secure storage).

## 9. Accessibility baseline (applies to every screen)

- Minimum 48 × 48 dp touch targets (visual size may be smaller, e.g. the 28 dp ⋮ button).
- Contrast: all token pairs above are designed for it, but verify `primary` text on `surfaceContainerLowest` chips and small 11 sp text; allow text scaling to at least 200 % without clipping.
- Never use color alone for state: selection = ring **and** check icon; progress = bar **and** number.
- Each icon-only control has a semantic label/tooltip (the mock's `aria-label`s are the labels).
- Respect reduce-motion and screen-reader order (header → content → actions).

## 10. Definition of done for the design system

- [x] Both `ColorScheme`s match §2 in `lib/core/design_system/app_colors.dart`; `test/core/design_system/color_scheme_test.dart` exists (**open error:** missing `package:material_ui/material_ui.dart` import and uses deprecated `.value`, failing `dart analyze lib test`).
- [x] `AppText` matches §3; Mulish and Instrument Sans variable fonts bundled in `assets/fonts/` and declared in `pubspec.yaml`; fallback family set.
- [x] `Space`, `Radii`, shadows, motion constants exist in `lib/core/design_system/app_tokens.dart`.
- [x] Base components §7 implemented in `lib/core/design_system/widgets/` (widget tests for all variants/text-scale 2.0 still pending).
- [ ] Golden tests for both themes of: search bar, tab bar, book card (idle/selected), primary button, FAB, popup menu, dialog.
- [ ] `flutter analyze` clean; no widget uses `Color(0x…)` literals outside `app_colors.dart`.
