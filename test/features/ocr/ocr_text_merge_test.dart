import 'dart:ui';

import 'package:flutter_test/flutter_test.dart';
import 'package:pdf_reader/features/ocr/domain/models/ocr_capabilities.dart';
import 'package:pdf_reader/features/ocr/domain/models/ocr_page_result.dart';
import 'package:pdf_reader/features/ocr/domain/services/ocr_text_merge.dart';

OcrLine _line(
  String text,
  double left,
  double top, {
  OcrEngineScript script = OcrEngineScript.latin,
  double width = 200,
  double height = 30,
}) {
  return OcrLine(
    text: text,
    box: Rect.fromLTWH(left, top, width, height),
    script: script,
  );
}

void main() {
  group('script character counts', () {
    test('counts Devanagari, IAST letters, digits and danda correctly', () {
      expect(devanagariCount('भूमिरापोऽनलो'), greaterThan(5));
      expect(devanagariCount('bhūmirāpo\'nalo'), 0);
      expect(devanagariCount('४'), 1);
      expect(devanagariCount('।'), 1);

      expect(letterCount('bhūmirāpo'), greaterThan(5));
      expect(letterCount('४'), 1);
      expect(letterCount('॥'), 1);
      expect(letterCount('...'), 0);
    });
  });

  group('overlapRatio', () {
    test('returns 1, 0.5 and 0 for identical, half and disjoint boxes', () {
      final a = Rect.fromLTWH(0, 0, 200, 40);
      expect(overlapRatio(a, a), 1.0);
      expect(
        overlapRatio(a, Rect.fromLTWH(100, 0, 200, 40)),
        closeTo(0.5, 0.001),
      );
      expect(overlapRatio(a, Rect.fromLTWH(300, 0, 200, 40)), 0.0);
    });
  });

  group('mergeScripts', () {
    test('keeps Devanagari-only and Latin-only regions', () {
      final latin = <OcrLine>[_line('English context', 0, 0)];
      final deva = <OcrLine>[
        _line('भूमिरापोऽनलो वायुः', 0, 100, script: OcrEngineScript.devanagari),
      ];

      final merged = mergeScripts(latin, deva);
      expect(merged, hasLength(2));
      expect(merged.map((line) => line.text), contains('English context'));
      expect(merged.map((line) => line.text), contains('भूमिरापोऽनलो वायुः'));
    });

    test(
      'trusts Devanagari only when overlapping line really has Devanagari',
      () {
        final box = Rect.fromLTWH(0, 0, 300, 40);
        final latin = <OcrLine>[
          _line('English text', 0, 0),
          _line('IAST: bhūmi', 0, 100),
        ];
        final deva = <OcrLine>[
          OcrLine(
            text: 'भूमिरापोऽनलो',
            box: box,
            script: OcrEngineScript.devanagari,
          ),
          OcrLine(
            text: '।',
            box: Rect.fromLTWH(0, 100, 300, 40),
            script: OcrEngineScript.devanagari,
          ),
        ];

        final merged = mergeScripts(latin, deva);
        expect(merged, hasLength(2));
        expect(merged.first.text, 'भूमिरापोऽनलो');
        expect(merged.last.text, 'IAST: bhūmi');
      },
    );

    test('does not duplicate Latin lines over one Devanagari box', () {
      final latin = <OcrLine>[_line('Line A', 0, 0), _line('Line B', 0, 0)];
      final deva = <OcrLine>[
        _line('भूमिरापो', 0, 0, script: OcrEngineScript.devanagari),
      ];

      final merged = mergeScripts(latin, deva);
      expect(merged, hasLength(1));
      expect(merged.single.text, 'भूमिरापो');
    });

    test('handles empty inputs', () {
      expect(mergeScripts(const <OcrLine>[], const <OcrLine>[]), isEmpty);
      expect(
        mergeScripts(const <OcrLine>[], [
          _line('not devanagari', 0, 0, script: OcrEngineScript.devanagari),
        ]),
        isEmpty,
      );
    });
  });

  group('orderForReading', () {
    test('orders rows top-to-bottom and lines left-to-right', () {
      final lines = <OcrLine>[
        _line('right', 200, 100),
        _line('first', 0, 0),
        _line('second', 100, 0),
        _line('left', 0, 100),
      ];

      final rows = orderForReading(lines);
      expect(rows, hasLength(2));
      expect(rows.first.map((line) => line.text), ['first', 'second']);
      expect(rows.last.map((line) => line.text), ['left', 'right']);
      expect(rowsToText(rows), 'first second\nleft right');
    });

    test(
      'groups lines whose baselines differ by less than half a line height',
      () {
        final rows = orderForReading([
          _line('a', 0, 0),
          _line('b', 100, 8),
          _line('c', 0, 100),
        ]);
        expect(rows, hasLength(2));
        expect(rows.first, hasLength(2));
      },
    );

    test('handles single line and empty input', () {
      final single = _line('only', 0, 0);
      expect(orderForReading([single]), [
        [single],
      ]);
      expect(orderForReading(const <OcrLine>[]), isEmpty);
      expect(rowsToText(const <List<OcrLine>>[]), '');
    });
  });
}
