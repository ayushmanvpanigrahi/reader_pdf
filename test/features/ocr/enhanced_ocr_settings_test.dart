import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:pdf_reader/features/ocr/domain/services/enhanced_ocr_settings.dart';

void main() {
  test('defaults to ask every time and sends nothing automatically', () async {
    SharedPreferences.setMockInitialValues(<String, Object>{});
    final prefs = await SharedPreferences.getInstance();
    final settings = EnhancedOcrSettings(prefs: prefs);

    expect(settings.consent, EnhancedOcrConsent.askEveryTime);
    expect(settings.rememberedProviderId, isNull);
    expect(await settings.shouldAlwaysAllow('provider-a'), isFalse);
  });

  test('remember is per provider and can be revoked', () async {
    SharedPreferences.setMockInitialValues(<String, Object>{});
    final prefs = await SharedPreferences.getInstance();
    final settings = EnhancedOcrSettings(prefs: prefs);

    await settings.rememberProvider('provider-a');
    expect(settings.consent, EnhancedOcrConsent.rememberForProvider);
    expect(await settings.shouldAlwaysAllow('provider-a'), isTrue);
    expect(await settings.shouldAlwaysAllow('provider-b'), isFalse);

    await settings.revoke();
    expect(settings.consent, EnhancedOcrConsent.askEveryTime);
    expect(settings.rememberedProviderId, isNull);
    expect(await settings.shouldAlwaysAllow('provider-a'), isFalse);
  });

  test('disabled is an explicit global off switch', () async {
    SharedPreferences.setMockInitialValues(<String, Object>{});
    final prefs = await SharedPreferences.getInstance();
    final settings = EnhancedOcrSettings(prefs: prefs);

    await settings.rememberProvider('provider-a');
    await settings.disable();

    expect(settings.consent, EnhancedOcrConsent.disabled);
    expect(settings.rememberedProviderId, isNull);
    expect(await settings.shouldAlwaysAllow('provider-a'), isFalse);
  });
}
