import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:pdf_reader/features/pdf_reader/presentation/cubit/pdf_reader_state.dart';
import 'package:pdf_reader/features/pdf_reader/presentation/widgets/reader_action.dart';

void main() {
  List<ReaderAction> sampleActions() => buildReaderActions(
    readingMode: PdfReadingMode.standard,
    scrollDirection: Axis.vertical,
    isBookmarked: false,
    isOcrSupported: true,
    isOcrAreaSelection: false,
    onOpenTone: () {},
    onRunOcr: () {},
    onSelectOcrArea: () {},
    onToggleBookmark: () {},
    onToggleScrollDirection: () {},
    onToggleFullScreen: () {},
  );

  group('computeReaderHeaderLayout', () {
    test('fits 3 actions at 393 dp screen width (pill 361)', () {
      final actions = sampleActions().take(3).toList();
      final layout = computeReaderHeaderLayout(
        actions: actions,
        pillWidth: 393 - 32,
      );
      expect(layout.headerActions.map((a) => a.id), [
        'tone',
        'ocr',
        'bookmark',
      ]);
      expect(layout.overflowActions, isEmpty);
    });

    test('moves bookmark to overflow at 360 dp screen width (pill 328)', () {
      final actions = sampleActions().take(3).toList();
      final layout = computeReaderHeaderLayout(
        actions: actions,
        pillWidth: 360 - 32,
      );
      expect(layout.headerActions.map((a) => a.id), ['tone', 'ocr']);
      expect(layout.overflowActions.map((a) => a.id), ['bookmark']);
    });

    test(
      'fits only highest-priority action at 320 dp screen width (pill 288)',
      () {
        final actions = sampleActions().take(3).toList();
        final layout = computeReaderHeaderLayout(
          actions: actions,
          pillWidth: 320 - 32,
        );
        expect(layout.headerActions.map((a) => a.id), ['tone']);
        expect(layout.overflowActions.map((a) => a.id), ['ocr', 'bookmark']);
      },
    );

    test('fits all registered actions at 600 dp tablet width (pill 568)', () {
      final actions = sampleActions();
      final layout = computeReaderHeaderLayout(
        actions: actions,
        pillWidth: 600 - 32,
      );
      expect(layout.headerActions.length, actions.length);
      expect(layout.overflowActions, isEmpty);
    });
  });
}
