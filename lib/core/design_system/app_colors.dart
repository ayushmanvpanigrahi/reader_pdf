import 'package:material_ui/material_ui.dart';

/// Exact Folio palettes extracted from the HTML mockups (UI_00 §2).
///
/// These are the ONLY `Color(0x...)` literals in the application. Screens must
/// read colors from [Theme.of(context).colorScheme] or from the extension
/// helpers below, never from ad-hoc literals.
abstract final class AppColors {
  static const Color transparent = Color(0x00000000);

  // Light tokens ---------------------------------------------------------
  static const Color lightPrimary = Color(0xFF0059BA);
  static const Color lightOnPrimary = Color(0xFFFFFFFF);
  static const Color lightPrimaryContainer = Color(0xFF2C72D9);
  static const Color lightOnPrimaryContainer = Color(0xFFFEFCFF);
  static const Color lightSecondary = Color(0xFF4A5E87);
  static const Color lightOnSecondary = Color(0xFFFFFFFF);
  static const Color lightSecondaryContainer = Color(0xFFBACFFD);
  static const Color lightOnSecondaryContainer = Color(0xFF435880);
  static const Color lightTertiary = Color(0xFF894E00);
  static const Color lightOnTertiary = Color(0xFFFFFFFF);
  static const Color lightTertiaryContainer = Color(0xFFAC6300);
  static const Color lightOnTertiaryContainer = Color(0xFFFFFBFF);
  static const Color lightError = Color(0xFFBA1A1A);
  static const Color lightOnError = Color(0xFFFFFFFF);
  static const Color lightErrorContainer = Color(0xFFFFDAD6);
  static const Color lightOnErrorContainer = Color(0xFF93000A);
  static const Color lightSurface = Color(0xFFF9F9FF);
  static const Color lightOnSurface = Color(0xFF191C22);
  static const Color lightSurfaceDim = Color(0xFFD8D9E2);
  static const Color lightSurfaceBright = Color(0xFFF9F9FF);
  static const Color lightSurfaceContainerLowest = Color(0xFFFFFFFF);
  static const Color lightSurfaceContainerLow = Color(0xFFF2F3FC);
  static const Color lightSurfaceContainer = Color(0xFFECEDF6);
  static const Color lightSurfaceContainerHigh = Color(0xFFE7E8F1);
  static const Color lightSurfaceContainerHighest = Color(0xFFE1E2EB);
  static const Color lightSurfaceVariant = Color(0xFFDEE2F1);
  static const Color lightOnSurfaceVariant = Color(0xFF424753);
  static const Color lightOutline = Color(0xFF727784);
  static const Color lightOutlineVariant = Color(0xFFC2C6D5);
  static const Color lightInverseSurface = Color(0xFF2E3037);
  static const Color lightOnInverseSurface = Color(0xFFEFF0F9);
  static const Color lightInversePrimary = Color(0xFFACC7FF);

  // Dark tokens ----------------------------------------------------------
  static const Color darkPrimary = Color(0xFFACC7FF);
  static const Color darkOnPrimary = Color(0xFF002F68);
  static const Color darkPrimaryContainer = Color(0xFF508FF8);
  static const Color darkOnPrimaryContainer = Color(0xFF002759);
  static const Color darkSecondary = Color(0xFFB2C7F5);
  static const Color darkOnSecondary = Color(0xFF1A3055);
  static const Color darkSecondaryContainer = Color(0xFF344970);
  static const Color darkOnSecondaryContainer = Color(0xFFA4B8E6);
  static const Color darkTertiary = Color(0xFFFFB873);
  static const Color darkOnTertiary = Color(0xFF4B2800);
  static const Color darkTertiaryContainer = Color(0xFFD37B02);
  static const Color darkOnTertiaryContainer = Color(0xFF3F2100);
  static const Color darkError = Color(0xFFFFB4AB);
  static const Color darkOnError = Color(0xFF690005);
  static const Color darkErrorContainer = Color(0xFF93000A);
  static const Color darkOnErrorContainer = Color(0xFFFFDAD6);
  static const Color darkSurface = Color(0xFF11131A);
  static const Color darkOnSurface = Color(0xFFE1E2EB);
  static const Color darkSurfaceDim = Color(0xFF11131A);
  static const Color darkSurfaceBright = Color(0xFF373940);
  static const Color darkSurfaceContainerLowest = Color(0xFF0B0E14);
  static const Color darkSurfaceContainerLow = Color(0xFF191C22);
  static const Color darkSurfaceContainer = Color(0xFF1D2026);
  static const Color darkSurfaceContainerHigh = Color(0xFF272A31);
  static const Color darkSurfaceContainerHighest = Color(0xFF32353C);
  static const Color darkSurfaceVariant = Color(0xFF424753);
  static const Color darkOnSurfaceVariant = Color(0xFFC2C6D5);
  static const Color darkOutline = Color(0xFF8C909E);
  static const Color darkOutlineVariant = Color(0xFF424753);
  static const Color darkInverseSurface = Color(0xFFE1E2EB);
  static const Color darkOnInverseSurface = Color(0xFF2E3037);
  static const Color darkInversePrimary = Color(0xFF005BBF);

  // Alpha utilities and scrims -------------------------------------------
  static const Color shadow = Color(0x1A000000);
  static const Color scrimLight = Color(0x99FFFFFF);
  static const Color scrimDark = Color(0xBFFFFFFF);
  static const Color hairlineAlpha40 = Color(0x66FFFFFF);
  static const Color hairlineAlpha30 = Color(0x4DFFFFFF);
  static const Color disabledContentAlpha = Color(0x9EFFFFFF);
  static const Color disabledContainerAlpha = Color(0x1FFFFFFF);
  static const Color pressedOverlayAlpha = Color(0xE6FFFFFF);

  // Cover overlay & progress badge tokens --------------------------------
  static const Color coverMenuScrim = Color(0x73000000);
  static const Color coverBadgeBackground = Color(0xEB11131A);
  static const Color coverBadgeForeground = Color(0xFFFFFFFF);
  static const Color coverProgressTrack = Color(0x38FFFFFF);
  static const Color coverProgressFill = Color(0xFF60A5FA);

  // Reader AI & Tone preview tokens (UI_03 §8–9) -------------------------
  // Reused from the existing indigo/violet palette; both ends pass >= 4.5:1
  // WCAG contrast against white (#5B56BC = 6.00:1, #3A33B8 = 9.3:1).
  static const Color aiGradientStart = Color(0xFF5B56BC);
  static const Color aiGradientEnd = Color(0xFF3A33B8);
  static const Color aiGradientForeground = Color(0xFFFFFFFF);

  static const Color toneOriginalBg = Color(0xFFFFFFFF);
  static const Color toneOriginalFg = Color(0xFF14161A);
  static const Color toneSepiaBg = Color(0xFFF4ECD8);
  static const Color toneSepiaFg = Color(0xFF5B4636);
  static const Color toneNightBg = Color(0xFF282420);
  static const Color toneNightFg = Color(0xFFE2E2E2);
  static const Color toneOledBg = Color(0xFF000000);
  static const Color toneOledFg = Color(0xFFFFFFFF);
}

/// Explicit light scheme. No `ColorScheme.fromSeed`.
const ColorScheme lightColorScheme = ColorScheme(
  brightness: Brightness.light,
  primary: AppColors.lightPrimary,
  onPrimary: AppColors.lightOnPrimary,
  primaryContainer: AppColors.lightPrimaryContainer,
  onPrimaryContainer: AppColors.lightOnPrimaryContainer,
  secondary: AppColors.lightSecondary,
  onSecondary: AppColors.lightOnSecondary,
  secondaryContainer: AppColors.lightSecondaryContainer,
  onSecondaryContainer: AppColors.lightOnSecondaryContainer,
  tertiary: AppColors.lightTertiary,
  onTertiary: AppColors.lightOnTertiary,
  tertiaryContainer: AppColors.lightTertiaryContainer,
  onTertiaryContainer: AppColors.lightOnTertiaryContainer,
  error: AppColors.lightError,
  onError: AppColors.lightOnError,
  errorContainer: AppColors.lightErrorContainer,
  onErrorContainer: AppColors.lightOnErrorContainer,
  surface: AppColors.lightSurface,
  onSurface: AppColors.lightOnSurface,
  surfaceDim: AppColors.lightSurfaceDim,
  surfaceBright: AppColors.lightSurfaceBright,
  surfaceContainerLowest: AppColors.lightSurfaceContainerLowest,
  surfaceContainerLow: AppColors.lightSurfaceContainerLow,
  surfaceContainer: AppColors.lightSurfaceContainer,
  surfaceContainerHigh: AppColors.lightSurfaceContainerHigh,
  surfaceContainerHighest: AppColors.lightSurfaceContainerHighest,
  onSurfaceVariant: AppColors.lightOnSurfaceVariant,
  outline: AppColors.lightOutline,
  outlineVariant: AppColors.lightOutlineVariant,
  inverseSurface: AppColors.lightInverseSurface,
  onInverseSurface: AppColors.lightOnInverseSurface,
  inversePrimary: AppColors.lightInversePrimary,
  surfaceTint: AppColors.lightPrimary,
  shadow: AppColors.shadow,
  scrim: AppColors.scrimLight,
);

/// Explicit dark scheme. No `ColorScheme.fromSeed`.
const ColorScheme darkColorScheme = ColorScheme(
  brightness: Brightness.dark,
  primary: AppColors.darkPrimary,
  onPrimary: AppColors.darkOnPrimary,
  primaryContainer: AppColors.darkPrimaryContainer,
  onPrimaryContainer: AppColors.darkOnPrimaryContainer,
  secondary: AppColors.darkSecondary,
  onSecondary: AppColors.darkOnSecondary,
  secondaryContainer: AppColors.darkSecondaryContainer,
  onSecondaryContainer: AppColors.darkOnSecondaryContainer,
  tertiary: AppColors.darkTertiary,
  onTertiary: AppColors.darkOnTertiary,
  tertiaryContainer: AppColors.darkTertiaryContainer,
  onTertiaryContainer: AppColors.darkOnTertiaryContainer,
  error: AppColors.darkError,
  onError: AppColors.darkOnError,
  errorContainer: AppColors.darkErrorContainer,
  onErrorContainer: AppColors.darkOnErrorContainer,
  surface: AppColors.darkSurface,
  onSurface: AppColors.darkOnSurface,
  surfaceDim: AppColors.darkSurfaceDim,
  surfaceBright: AppColors.darkSurfaceBright,
  surfaceContainerLowest: AppColors.darkSurfaceContainerLowest,
  surfaceContainerLow: AppColors.darkSurfaceContainerLow,
  surfaceContainer: AppColors.darkSurfaceContainer,
  surfaceContainerHigh: AppColors.darkSurfaceContainerHigh,
  surfaceContainerHighest: AppColors.darkSurfaceContainerHighest,
  onSurfaceVariant: AppColors.darkOnSurfaceVariant,
  outline: AppColors.darkOutline,
  outlineVariant: AppColors.darkOutlineVariant,
  inverseSurface: AppColors.darkInverseSurface,
  onInverseSurface: AppColors.darkOnInverseSurface,
  inversePrimary: AppColors.darkInversePrimary,
  surfaceTint: AppColors.darkPrimary,
  shadow: AppColors.shadow,
  scrim: AppColors.scrimDark,
);

/// Deprecated `surfaceVariant` tokens kept only for widgets that truly need
/// them; screens should prefer the container roles above.
abstract final class LegacySurfaceColors {
  static const Color lightSurfaceVariant = AppColors.lightSurfaceVariant;
  static const Color darkSurfaceVariant = AppColors.darkSurfaceVariant;
}
