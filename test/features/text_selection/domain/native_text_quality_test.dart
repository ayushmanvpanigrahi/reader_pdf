import 'package:flutter_test/flutter_test.dart';
import 'package:pdf_reader/features/text_selection/domain/models/native_text_assessment.dart';
import 'package:pdf_reader/features/text_selection/domain/native_text_quality.dart';

void main() {
  group('assessNativeText', () {
    test('reports empty for blank or whitespace-only text', () {
      final result = assessNativeText('   \n\t  ');
      expect(result.quality, TextQuality.empty);
      expect(result.reason, 'No text layer');
    });

    test('accepts clean Latin text', () {
      const text = 'The Bhagavad Gita discusses duty, knowledge and devotion.';
      final result = assessNativeText(text);
      expect(result.quality, TextQuality.ok);
      expect(result.reason, isNull);
    });

    test('accepts clean Devanagari text with dandas and digits', () {
      const text =
          'भूमिरापोऽनलो वायुः खं मनो बुद्धिरेव च ।\n'
          'अहङ्कार इतीयं मे भिन्ना प्रकृतिरष्टधा ॥ ४ ॥';
      final result = assessNativeText(text);
      expect(result.quality, TextQuality.ok);
      expect(result.reason, isNull);
    });

    test('flags replacement characters', () {
      final result = assessNativeText('dharmakshetra \uFFFD king');
      expect(result.quality, TextQuality.suspicious);
      expect(result.reason, contains('replacement'));
    });

    test('flags private-use legacy-font garbage above 2%', () {
      const text = 'akrishna \uE001 \uE002 \uE003 \uE004 \uE005';
      final result = assessNativeText(text);
      expect(result.quality, TextQuality.suspicious);
      expect(result.reason, contains('Private-use'));
    });

    test('tolerates a single private-use glyph in a long passage', () {
      const text = 'A well formed English sentence with one \uE001 odd glyph.';
      final result = assessNativeText(text);
      expect(result.quality, TextQuality.ok);
    });

    test('flags matra-at-word-start on longer passages', () {
      const text =
          'कृष्ण अर्जुन धर्म क्षेत्र कुरुक्षेत्र समवेताः युयुत्सवः '
          'मम पाण्डवाः भीष्मः द्रोणः च पुत्राः';
      const broken =
          'ा कष्ण ॉ र्जुन ु धर्म ी क्षेत्र ो कुरुक्षेत्र ् समवेताः '
          'ै युयुत्सवः ु मम ो पाण्डवाः ी भीष्मः ् द्रोणः ु च ॉ पुत्राः';
      final result = assessNativeText(broken);
      expect(result.quality, TextQuality.suspicious);
      expect(result.reason, 'Matra at word start');
      expect(text, isNotEmpty);
    });

    test('ignores matra rule for short passages', () {
      final result = assessNativeText('ा कष्ण ॉ र्जुन');
      expect(result.quality, TextQuality.ok);
    });

    test('flags short text on image-dominated pages only', () {
      const text = 'Page 7';
      expect(assessNativeText(text).quality, TextQuality.ok);
      final withImages = assessNativeText(text, pageHasImages: true);
      expect(withImages.quality, TextQuality.suspicious);
      expect(withImages.reason, 'Image-dominated page');
    });
  });

  group('NativeTextAssessment', () {
    test('offers OCR for empty and suspicious layers, not for ok', () {
      const ok = NativeTextAssessment(
        quality: TextQuality.ok,
        reason: null,
        text: 'Clean text',
      );
      expect(ok.shouldOfferOcr, isFalse);
      expect(ok.ocrSuggestion, isNull);

      const empty = NativeTextAssessment(
        quality: TextQuality.empty,
        reason: 'No text layer',
        text: '',
      );
      expect(empty.shouldOfferOcr, isTrue);
      expect(empty.ocrSuggestion, contains('no readable text layer'));

      const suspicious = NativeTextAssessment(
        quality: TextQuality.suspicious,
        reason: 'Private-use or replacement characters',
        text: '\uE001',
      );
      expect(suspicious.shouldOfferOcr, isTrue);
      expect(suspicious.ocrSuggestion, contains('unreliable'));
      expect(suspicious.ocrSuggestion, contains('Private-use'));
    });
  });
}
