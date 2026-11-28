import 'package:material_ui/material_ui.dart';

import '../../core/design_system/app_colors.dart';
import '../../core/design_system/folio_theme.dart';

/// App theme entry points. Visual values live in the Folio design system;
/// this class only exposes them to the existing bootstrap code.
abstract final class AppTheme {
  static ThemeData get lightTheme => buildFolioTheme(lightColorScheme);

  static ThemeData get darkTheme => buildFolioTheme(darkColorScheme);
}
