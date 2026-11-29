import 'dart:ui' as ui;

import 'package:material_ui/material_ui.dart';

/// Typography tokens from UI_00 §3.
///
/// Fonts are bundled variable TTFs. The [ui.FontVariation] entries select the
/// exact weight from the variable `wght` axis; relying on [FontWeight] alone
/// would render the default 400 master for both 600 and 700 styles.
abstract final class AppText {
  static const String mulishFamily = 'Mulish';
  static const String bodyFamily = 'InstrumentSans';
  static const String devanagariFamily = 'NotoSansDevanagari';

  /// Bundled Devanagari face comes before the platform generic fallback so
  /// Sanskrit/Devanagari passages shape correctly on every device.
  static const List<String> fallbackFamilies = <String>[
    devanagariFamily,
    'sans-serif',
  ];

  static const List<ui.FontVariation> _mulish600 = <ui.FontVariation>[
    ui.FontVariation('wght', 600),
  ];
  static const List<ui.FontVariation> _mulish700 = <ui.FontVariation>[
    ui.FontVariation('wght', 700),
  ];
  static const List<ui.FontVariation> _body400 = <ui.FontVariation>[
    ui.FontVariation('wght', 400),
  ];
  static const List<ui.FontVariation> _body500 = <ui.FontVariation>[
    ui.FontVariation('wght', 500),
  ];
  static const List<ui.FontVariation> _body600 = <ui.FontVariation>[
    ui.FontVariation('wght', 600),
  ];

  static const TextStyle displayLg = TextStyle(
    fontFamily: mulishFamily,
    fontFamilyFallback: fallbackFamilies,
    fontSize: 36,
    height: 42 / 36,
    fontWeight: FontWeight.w700,
    fontVariations: _mulish700,
    letterSpacing: -0.5,
  );

  static const TextStyle displayLgMobile = TextStyle(
    fontFamily: mulishFamily,
    fontFamilyFallback: fallbackFamilies,
    fontSize: 28,
    height: 34 / 28,
    fontWeight: FontWeight.w700,
    fontVariations: _mulish700,
    letterSpacing: -0.25,
  );

  static const TextStyle headlineMd = TextStyle(
    fontFamily: mulishFamily,
    fontFamilyFallback: fallbackFamilies,
    fontSize: 22,
    height: 28 / 22,
    fontWeight: FontWeight.w700,
    fontVariations: _mulish700,
    letterSpacing: -0.2,
  );

  static const TextStyle titleMd = TextStyle(
    fontFamily: mulishFamily,
    fontFamilyFallback: fallbackFamilies,
    fontSize: 16,
    height: 22 / 16,
    fontWeight: FontWeight.w600,
    fontVariations: _mulish600,
  );

  static const TextStyle titleSm = TextStyle(
    fontFamily: mulishFamily,
    fontFamilyFallback: fallbackFamilies,
    fontSize: 13,
    height: 17 / 13,
    fontWeight: FontWeight.w600,
    fontVariations: _mulish600,
  );

  static const TextStyle bodyMd = TextStyle(
    fontFamily: bodyFamily,
    fontFamilyFallback: fallbackFamilies,
    fontSize: 14,
    height: 20 / 14,
    fontWeight: FontWeight.w400,
    fontVariations: _body400,
  );

  static const TextStyle bodySm = TextStyle(
    fontFamily: bodyFamily,
    fontFamilyFallback: fallbackFamilies,
    fontSize: 12,
    height: 16 / 12,
    fontWeight: FontWeight.w400,
    fontVariations: _body400,
    letterSpacing: 0.1,
  );

  static const TextStyle labelLg = TextStyle(
    fontFamily: bodyFamily,
    fontFamilyFallback: fallbackFamilies,
    fontSize: 14,
    height: 20 / 14,
    fontWeight: FontWeight.w600,
    fontVariations: _body600,
    letterSpacing: 0.1,
  );

  static const TextStyle labelSm = TextStyle(
    fontFamily: bodyFamily,
    fontFamilyFallback: fallbackFamilies,
    fontSize: 11,
    height: 14 / 11,
    fontWeight: FontWeight.w500,
    fontVariations: _body500,
    letterSpacing: 0.2,
  );

  /// Tabular figures for any changing/aligned number.
  static const List<ui.FontFeature> tabular = <ui.FontFeature>[
    ui.FontFeature.tabularFigures(),
  ];

  static TextStyle tabularize(TextStyle style) =>
      style.copyWith(fontFeatures: tabular);
}

/// Maps the AppText tokens into [TextTheme] with colors from [colorScheme].
TextTheme appTextTheme(ColorScheme colorScheme) => TextTheme(
  displayLarge: AppText.displayLg.copyWith(color: colorScheme.onSurface),
  displayMedium: AppText.displayLgMobile.copyWith(color: colorScheme.onSurface),
  headlineMedium: AppText.headlineMd.copyWith(color: colorScheme.onSurface),
  titleMedium: AppText.titleMd.copyWith(color: colorScheme.onSurface),
  titleSmall: AppText.titleSm.copyWith(color: colorScheme.onSurface),
  bodyMedium: AppText.bodyMd.copyWith(color: colorScheme.onSurface),
  bodySmall: AppText.bodySm.copyWith(color: colorScheme.onSurfaceVariant),
  labelLarge: AppText.labelLg.copyWith(color: colorScheme.onSurface),
  labelSmall: AppText.labelSm.copyWith(color: colorScheme.onSurfaceVariant),
);
