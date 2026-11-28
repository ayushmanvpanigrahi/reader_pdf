import 'package:flutter_test/flutter_test.dart';
import 'package:pdf_reader/features/text_selection/domain/text_transforms.dart';

void main() {
  group('toSingleLine', () {
    test('normalizes CRLF, CR, LS, PS, and NEL line breaks', () {
      const input = 'a\r\nb\rc\u2028d\u2029e\u0085f';
      expect(toSingleLine(input), 'a b c d e f');
    });

    test('collapses multiple blank lines, tabs, and non-breaking spaces', () {
      const input = '  First\t\tline\n\n\nSecond\u00A0\u00A0line  ';
      expect(toSingleLine(input), 'First line Second line');
    });

    test('preserves Devanagari and accented characters unchanged', () {
      const input = 'भगवद्गीता\nयथारूप\nnaïve résumé';
      expect(toSingleLine(input), 'भगवद्गीता यथारूप naïve résumé');
    });

    test('handles line-end hyphens according to joinHyphenated flag', () {
      const input = 'exam-\nple and well-\nknown and Test-\nCase';
      expect(
        toSingleLine(input, joinHyphenated: false),
        'exam- ple and well- known and Test- Case',
      );
      expect(
        toSingleLine(input, joinHyphenated: true),
        'example and wellknown and Test- Case',
      );
    });

    test('strips soft hyphens', () {
      const input = 'hy\u00ADphen-\nated';
      expect(toSingleLine(input, joinHyphenated: true), 'hyphenated');
      expect(toSingleLine('soft\u00ADword'), 'softword');
    });

    test('handles empty string and is idempotent', () {
      expect(toSingleLine(''), '');
      expect(toSingleLine('   \n\t  '), '');
      const sample = 'Line one\n\nLine two\tthree';
      final once = toSingleLine(sample);
      expect(toSingleLine(once), once);
    });
  });
}
