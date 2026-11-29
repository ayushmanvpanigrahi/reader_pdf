import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:pdf_reader/core/design_system/design_system.dart';
import 'package:pdf_reader/features/pdf_reader/presentation/cubit/pdf_reader_state.dart';
import 'package:pdf_reader/features/pdf_reader/presentation/widgets/reader_action.dart';
import 'package:pdf_reader/features/pdf_reader/presentation/widgets/reader_header.dart';
import 'package:pdf_reader/features/pdf_reader/presentation/widgets/reader_menu_drawer.dart';
import 'package:pdf_reader/features/pdf_reader/presentation/widgets/reading_tone_sheet.dart';

void main() {
  testWidgets(
    'ReadingToneSheet displays all 4 tone cards without overflow at 320x568 and text scale 2.0',
    (tester) async {
      await tester.binding.setSurfaceSize(const Size(320, 568));
      PdfReadingMode? picked;

      await tester.pumpWidget(
        MaterialApp(
          theme: buildFolioTheme(darkColorScheme),
          home: MediaQuery(
            data: const MediaQueryData(
              size: Size(320, 568),
              textScaler: TextScaler.linear(2.0),
            ),
            child: Scaffold(
              body: ReadingToneSheet(
                currentMode: PdfReadingMode.standard,
                onSelectMode: (m) => picked = m,
              ),
            ),
          ),
        ),
      );
      await tester.pump();

      expect(tester.takeException(), isNull);
      expect(find.text('Original'), findsOneWidget);
      expect(find.text('Warm Sepia'), findsOneWidget);
      expect(find.text('Night Comfort'), findsOneWidget);
      expect(find.text('E-Ink OLED'), findsOneWidget);

      await tester.tap(find.text('Warm Sepia'));
      expect(picked, PdfReadingMode.sepia);
      await tester.binding.setSurfaceSize(null);
    },
  );

  testWidgets(
    'ReaderHeader keeps hamburger visible and opens ReaderMenuDrawer',
    (tester) async {
      final scaffoldKey = GlobalKey<ScaffoldState>();
      final actions = buildReaderActions(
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

      await tester.binding.setSurfaceSize(const Size(360, 640));
      await tester.pumpWidget(
        MaterialApp(
          theme: buildFolioTheme(lightColorScheme),
          home: Scaffold(
            key: scaffoldKey,
            endDrawer: ReaderMenuDrawer(
              bookTitle: 'Atomic Habits',
              totalPages: 290,
              actions: actions,
            ),
            body: ReaderHeader(
              title: 'Atomic Habits',
              subtitle: '5.7 MB · 290 pages',
              actions: actions,
              onBack: () {},
              onOpenMenu: () => scaffoldKey.currentState?.openEndDrawer(),
            ),
          ),
        ),
      );

      expect(find.byTooltip('Reader menu'), findsOneWidget);
      await tester.tap(find.byTooltip('Reader menu'));
      await tester.pumpAndSettle();

      expect(find.text('Reading'), findsOneWidget);
      expect(find.text('Text & AI'), findsOneWidget);
      expect(find.text('Book'), findsOneWidget);
      expect(tester.takeException(), isNull);
      await tester.binding.setSurfaceSize(null);
    },
  );
}
