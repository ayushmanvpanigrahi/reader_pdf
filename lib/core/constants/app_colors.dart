import 'package:material_ui/material_ui.dart';

/// AppColors definition with strictly curated Light and Dark palettes.
abstract final class AppColors {
  // Base Palette
  static const Color primary = Color(0xFF5B56BC);
  static const Color oldPaper = Color(0xFFF3F4F6);
  static const Color paper = Color(0xFFFFFFFF);
  static const Color stage = Color(0xFFF5F5FA);
  static const Color ink = Color(0xFF14161A);
  static const Color secondary = Color(0xFFEDEFF3);
  static const Color muted = Color(0xFF626B76);
  static const Color success = Color(0xFF1E9E5A);
  static const Color warning = Color(0xFFD99E00);
  static const Color danger = Color(0xFFDC3C43);
  static const Color border = Color(0x14151B24);

  // Light Palette
  static const Color lightStage = Color(0xFFF5F5FA);
  static const Color lightPaper = Color(0xFFFFFFFF);
  static const Color lightInk = Color(0xFF14161A);
  static const Color lightPrimary = Color(0xFF5B56BC);
  static const Color lightSecondary = Color(0xFFEDEFF3);
  static const Color lightMuted = Color(0xFF626B76);
  static const Color lightSuccess = Color(0xFF1E9E5A);
  static const Color lightWarning = Color(0xFFD99E00);
  static const Color lightDanger = Color(0xFFDC3C43);

  // Dark Palette (charcoal + lavender)
  static const Color darkStage = Color(0xFF121317);
  static const Color darkPaper = Color(0xFF1E2026);
  static const Color darkCard = Color(0xFF3E4148);
  static const Color darkPopover = Color(0xFF2A2C33);
  static const Color darkInk = Color(0xFFF7F8FA);
  static const Color darkPrimary = Color(0xFF8B8DF7);
  static const Color darkPrimaryForeground = Color(0xFF12141B);
  static const Color darkPrimaryLight = Color(0xFFD0CEF7);
  static const Color darkPrimaryTint = Color(0xFF26273B);
  static const Color darkFrost = Color(0xFFE5E7EB);
  static const Color darkFrostText = Color(0xFF757B8A);
  static const Color darkSecondary = Color(0xFF26283A);
  static const Color darkMuted = Color(0xFF9296A3);
  static const Color darkSuccess = Color(0xFF45C878);
  static const Color darkWarning = Color(0xFFF2C14E);
  static const Color darkDanger = Color(0xFFF36D68);
  static const Color darkBorder = Color(0x26FFFFFF);
  static const Color darkInput = Color(0xFF1E2026);

  // Context-aware convenience getters
  static Color getStage(BuildContext context) {
    return Theme.of(context).brightness == Brightness.dark
        ? darkStage
        : lightStage;
  }

  static Color getPaper(BuildContext context) {
    return Theme.of(context).brightness == Brightness.dark
        ? darkPaper
        : lightPaper;
  }

  static Color getCard(BuildContext context) {
    return Theme.of(context).brightness == Brightness.dark
        ? darkCard
        : lightPaper;
  }

  static Color getInk(BuildContext context) {
    return Theme.of(context).brightness == Brightness.dark ? darkInk : lightInk;
  }

  static Color getPrimary(BuildContext context) {
    return Theme.of(context).brightness == Brightness.dark
        ? darkPrimary
        : lightPrimary;
  }

  static Color getMuted(BuildContext context) {
    return Theme.of(context).brightness == Brightness.dark
        ? darkMuted
        : lightMuted;
  }

  static Color getBorder(BuildContext context) {
    return Theme.of(context).brightness == Brightness.dark
        ? darkBorder
        : border;
  }
}
