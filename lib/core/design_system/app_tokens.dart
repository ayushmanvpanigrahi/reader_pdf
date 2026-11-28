import 'package:material_ui/material_ui.dart';

import 'app_colors.dart';

/// Spacing scale from UI_00 §4.
abstract final class Space {
  static const double xs = 4;
  static const double sm = 8;
  static const double md = 12;
  static const double lg = 16;
  static const double xl = 24;
  static const double section = 32;
  static const double pageMargin = 16;
}

/// Radius scale from UI_00 §4. Tailwind `md` is overridden to 12 here.
abstract final class Radii {
  static const double sm = 6;
  static const double base = 10;
  static const double md = 12;
  static const double lg = 16;
  static const double xl = 24;
  static const double full = 9999;
}

/// Elevation tokens from UI_00 §4.
abstract final class AppShadows {
  static const List<BoxShadow> lg = <BoxShadow>[
    BoxShadow(
      offset: Offset(0, 10),
      blurRadius: 15,
      spreadRadius: -3,
      color: AppColors.shadow,
    ),
    BoxShadow(
      offset: Offset(0, 4),
      blurRadius: 6,
      spreadRadius: -4,
      color: AppColors.shadow,
    ),
  ];

  static const List<BoxShadow> xl = <BoxShadow>[
    BoxShadow(
      offset: Offset(0, 20),
      blurRadius: 25,
      spreadRadius: -5,
      color: AppColors.shadow,
    ),
    BoxShadow(
      offset: Offset(0, 8),
      blurRadius: 10,
      spreadRadius: -6,
      color: AppColors.shadow,
    ),
  ];
}

/// Motion tokens from UI_00 §5.
abstract final class AppMotion {
  static const Duration stateChange = Duration(milliseconds: 120);
  static const Curve stateChangeCurve = Curves.easeOut;
  static const Duration surfaceEnter = Duration(milliseconds: 220);
  static const Cubic surfaceEnterCurve = Cubic(0.2, 0, 0, 1);
}

/// Common hit-target and icon sizes. The mockups use smaller visuals; the
/// accessible hit targets are never smaller than 48 dp (UI_00 §9).
abstract final class ControlSize {
  static const double minTouchTarget = 48;
  static const double iconSm = 16;
  static const double iconMd = 18;
  static const double iconLg = 22;
  static const double iconButtonVisual = 36;
  static const double fab = 56;
  static const double fabBottom = 24;
  static const double fabTrailing = 20;
}
