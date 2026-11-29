import 'package:shared_preferences/shared_preferences.dart';

/// Consent policy for sending OCR images to an external provider (OCR-6).
///
/// Default is [askEveryTime]: Enhanced OCR is never used automatically. A
/// user may remember the choice for one provider; that is revocable in
/// Settings. [disabled] is an explicit global off switch.
enum EnhancedOcrConsent { askEveryTime, rememberForProvider, disabled }

class EnhancedOcrSettings {
  static const String consentKey = 'ocr_enhanced_consent_v1';
  static const String rememberedProviderKey =
      'ocr_enhanced_remembered_provider_v1';

  final SharedPreferences prefs;

  EnhancedOcrSettings({required this.prefs});

  EnhancedOcrConsent get consent {
    final stored = prefs.getString(consentKey);
    return EnhancedOcrConsent.values.firstWhere(
      (value) => value.name == stored,
      orElse: () => EnhancedOcrConsent.askEveryTime,
    );
  }

  String? get rememberedProviderId => prefs.getString(rememberedProviderKey);

  Future<bool> shouldAlwaysAllow(String providerId) async {
    return consent == EnhancedOcrConsent.rememberForProvider &&
        rememberedProviderId == providerId;
  }

  Future<void> rememberProvider(String providerId) async {
    await prefs.setString(
      consentKey,
      EnhancedOcrConsent.rememberForProvider.name,
    );
    await prefs.setString(rememberedProviderKey, providerId);
  }

  /// Revokes any remembered consent. Future use asks again.
  Future<void> revoke() async {
    await prefs.remove(rememberedProviderKey);
    await prefs.setString(consentKey, EnhancedOcrConsent.askEveryTime.name);
  }

  Future<void> disable() async {
    await prefs.remove(rememberedProviderKey);
    await prefs.setString(consentKey, EnhancedOcrConsent.disabled.name);
  }
}
