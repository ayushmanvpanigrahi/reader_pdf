import 'package:flutter_test/flutter_test.dart';
import 'package:pdf_reader/core/design_system/design_system.dart';

void main() {
  group('Folio color schemes', () {
    test('light scheme matches UI_00 exactly', () {
      expect(lightColorScheme.brightness, Brightness.light);
      expect(lightColorScheme.primary, AppColors.lightPrimary);
      expect(lightColorScheme.primary.value, 0xFF0059BA);
      expect(lightColorScheme.onPrimary.value, 0xFFFFFFFF);
      expect(lightColorScheme.primaryContainer.value, 0xFF2C72D9);
      expect(lightColorScheme.surface.value, 0xFFF9F9FF);
      expect(lightColorScheme.onSurface.value, 0xFF191C22);
      expect(lightColorScheme.error.value, 0xFFBA1A1A);
      expect(lightColorScheme.outlineVariant.value, 0xFFC2C6D5);
    });

    test('dark scheme matches UI_00 exactly', () {
      expect(darkColorScheme.brightness, Brightness.dark);
      expect(darkColorScheme.primary.value, 0xFFACC7FF);
      expect(darkColorScheme.onPrimary.value, 0xFF002F68);
      expect(darkColorScheme.primaryContainer.value, 0xFF508FF8);
      expect(darkColorScheme.surface.value, 0xFF11131A);
      expect(darkColorScheme.onSurface.value, 0xFFE1E2EB);
      expect(darkColorScheme.error.value, 0xFFFFB4AB);
      expect(darkColorScheme.outlineVariant.value, 0xFF424753);
    });

    test('container roles are complete in both schemes', () {
      for (final scheme in <ColorScheme>[lightColorScheme, darkColorScheme]) {
        expect(scheme.surfaceContainerLowest, isNotNull);
        expect(scheme.surfaceContainerLow, isNotNull);
        expect(scheme.surfaceContainer, isNotNull);
        expect(scheme.surfaceContainerHigh, isNotNull);
        expect(scheme.surfaceContainerHighest, isNotNull);
        expect(scheme.inversePrimary, isNotNull);
      }
    });
  });
}
