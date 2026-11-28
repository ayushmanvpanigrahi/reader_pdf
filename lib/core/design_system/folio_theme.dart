import 'package:material_ui/material_ui.dart';

import 'app_colors.dart';
import 'app_text.dart';
import 'app_tokens.dart';

/// Builds the single ThemeData used by light and dark modes (UI_00 §8).
ThemeData buildFolioTheme(ColorScheme colorScheme) {
  final hairline = colorScheme.outlineVariant.withValues(alpha: 0.4);
  final scrimAlpha = colorScheme.brightness == Brightness.dark ? 0.75 : 0.6;

  return ThemeData(
    useMaterial3: true,
    colorScheme: colorScheme,
    scaffoldBackgroundColor: colorScheme.surface,
    canvasColor: colorScheme.surface,
    textTheme: appTextTheme(colorScheme),
    dividerColor: hairline,
    splashFactory: InkSparkle.splashFactory,
    iconTheme: IconThemeData(
      color: colorScheme.onSurface,
      size: ControlSize.iconMd,
    ),
    appBarTheme: AppBarTheme(
      backgroundColor: colorScheme.surface,
      surfaceTintColor: AppColors.transparent,
      foregroundColor: colorScheme.onSurface,
      elevation: 0,
      centerTitle: true,
      titleTextStyle: AppText.titleMd.copyWith(color: colorScheme.onSurface),
    ),
    dialogTheme: DialogThemeData(
      backgroundColor: colorScheme.surfaceContainerHigh,
      surfaceTintColor: AppColors.transparent,
      barrierColor: colorScheme.surfaceContainerLowest.withValues(
        alpha: scrimAlpha,
      ),
      elevation: 0,
      shadowColor: AppColors.transparent,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(Radii.xl),
        side: BorderSide(color: hairline),
      ),
      titleTextStyle: AppText.titleMd.copyWith(color: colorScheme.onSurface),
      contentTextStyle: AppText.bodyMd.copyWith(color: colorScheme.onSurface),
    ),
    popupMenuTheme: PopupMenuThemeData(
      color: colorScheme.surfaceContainerHighest,
      surfaceTintColor: AppColors.transparent,
      elevation: 0,
      shadowColor: AppColors.transparent,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(Radii.md),
        side: BorderSide(color: hairline),
      ),
      textStyle: AppText.bodySm.copyWith(color: colorScheme.onSurface),
    ),
    tabBarTheme: TabBarThemeData(
      labelColor: colorScheme.primary,
      unselectedLabelColor: colorScheme.onSurfaceVariant,
      dividerColor: hairline,
      indicatorSize: TabBarIndicatorSize.tab,
      indicator: UnderlineTabIndicator(
        borderSide: BorderSide(color: colorScheme.primary, width: 2),
        insets: const EdgeInsets.symmetric(horizontal: Space.sm),
      ),
      labelStyle: AppText.labelLg.copyWith(color: colorScheme.primary),
      unselectedLabelStyle: AppText.labelLg.copyWith(
        color: colorScheme.onSurfaceVariant,
      ),
    ),
    floatingActionButtonTheme: FloatingActionButtonThemeData(
      backgroundColor: colorScheme.primaryContainer,
      foregroundColor: colorScheme.onPrimaryContainer,
      elevation: 0,
      focusElevation: 0,
      hoverElevation: 0,
      highlightElevation: 0,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(Radii.lg),
      ),
    ),
    filledButtonTheme: FilledButtonThemeData(
      style: ButtonStyle(
        backgroundColor: WidgetStateProperty.all<Color?>(
          colorScheme.primaryContainer,
        ),
        foregroundColor: WidgetStateProperty.all<Color?>(
          colorScheme.onPrimaryContainer,
        ),
        surfaceTintColor: WidgetStateProperty.all<Color?>(
          AppColors.transparent,
        ),
        shape: WidgetStateProperty.all<OutlinedBorder>(
          RoundedRectangleBorder(borderRadius: BorderRadius.circular(Radii.lg)),
        ),
        padding: WidgetStateProperty.all<EdgeInsetsGeometry>(
          const EdgeInsets.symmetric(horizontal: Space.lg, vertical: Space.md),
        ),
        textStyle: WidgetStateProperty.all<TextStyle?>(AppText.labelLg),
      ),
    ),
  );
}
