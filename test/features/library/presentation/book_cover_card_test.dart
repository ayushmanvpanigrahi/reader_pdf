import 'dart:io';
import 'dart:typed_data';

import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:pdf_reader/features/library/domain/cover/cover_thumbnail_service.dart';
import 'package:pdf_reader/features/library/domain/models/book_list_item.dart';
import 'package:pdf_reader/features/library/presentation/widgets/book_cover_card.dart';
import 'package:pdf_reader/features/library/presentation/widgets/cover_image.dart';

import '../../../helpers/fake_library_data.dart';

// 1x1 opaque PNG. The widget only decodes this; no PDF engine is involved.
final Uint8List _png = Uint8List.fromList([
  0x89, 0x50, 0x4E, 0x47, 0x0D, 0x0A, 0x1A, 0x0A, //
  0x00, 0x00, 0x00, 0x0D, 0x49, 0x48, 0x44, 0x52,
  0x00, 0x00, 0x00, 0x01, 0x00, 0x00, 0x00, 0x01,
  0x08, 0x06, 0x00, 0x00, 0x00, 0x1F, 0x15, 0xC4,
  0x89, 0x00, 0x00, 0x00, 0x0D, 0x49, 0x44, 0x41,
  0x54, 0x08, 0xD7, 0x63, 0xF8, 0xCF, 0xC0, 0xF0,
  0x1F, 0x00, 0x05, 0x00, 0x01, 0xFF, 0x9C, 0xCB,
  0x2D, 0x00, 0x00, 0x00, 0x00, 0x49, 0x45, 0x4E,
  0x44, 0xAE, 0x42, 0x60, 0x82,
]);

BookListItem _item({
  String id = 'book-1',
  String title = 'A book',
  String hash = 'hash-1',
  DateTime? lastOpenedAt,
  double? progressPercent,
}) {
  return BookListItem(
    id: id,
    title: title,
    relativePath: 'books/$id.pdf',
    absolutePath: '/app/books/$id.pdf',
    contentHash: hash,
    pageCount: 10,
    fileSize: 2048,
    createdAt: DateTime(2026, 1, 1),
    lastOpenedAt: lastOpenedAt,
    progressPercent: progressPercent,
  );
}

Widget _wrap(Widget child, {TextScaler scaler = TextScaler.noScaling}) {
  return MaterialApp(
    home: Directionality(
      textDirection: TextDirection.ltr,
      child: MediaQuery(
        data: MediaQueryData(textScaler: scaler),
        child: child,
      ),
    ),
  );
}

void main() {
  late Directory temp;

  setUp(() async {
    temp = await Directory.systemTemp.createTemp('cover_card_test');
  });

  tearDown(() {
    if (temp.existsSync()) temp.deleteSync(recursive: true);
  });

  testWidgets('loading, ready, locked and corrupt have distinct visuals', (
    tester,
  ) async {
    final pending = FakeCoverService()..pending = true;
    await tester.pumpWidget(
      _wrap(CoverImage(item: _item(), service: pending, requestWidthPx: 256)),
    );
    expect(find.byType(CircularProgressIndicator), findsOneWidget);

    final readyFile = File('${temp.path}${Platform.pathSeparator}cover.png');
    await readyFile.writeAsBytes(_png);
    final ready = FakeCoverService()..resultFor = (_) => CoverReady(readyFile);
    await tester.pumpWidget(
      _wrap(CoverImage(item: _item(), service: ready, requestWidthPx: 256)),
    );
    await tester.pump();
    expect(find.byType(Image), findsOneWidget);

    final locked = FakeCoverService()
      ..resultFor = (_) => const CoverUnavailable(CoverFailureReason.locked);
    await tester.pumpWidget(
      _wrap(CoverImage(item: _item(), service: locked, requestWidthPx: 256)),
    );
    await tester.pump();
    expect(find.text(CoverFailureReason.locked.message), findsOneWidget);

    final corrupt = FakeCoverService()
      ..resultFor = (_) => const CoverUnavailable(CoverFailureReason.corrupt);
    await tester.pumpWidget(
      _wrap(CoverImage(item: _item(), service: corrupt, requestWidthPx: 256)),
    );
    await tester.pump();
    expect(find.text(CoverFailureReason.corrupt.message), findsOneWidget);
  });

  testWidgets(
    'didUpdateWidget cancels the old request and ignores its result',
    (tester) async {
      final service = FakeCoverService()..pending = true;
      final oldItem = _item(id: 'old', hash: 'hash-old');

      await tester.pumpWidget(
        _wrap(CoverImage(item: oldItem, service: service, requestWidthPx: 256)),
      );
      expect(service.requests, hasLength(1));
      expect(service.requests.single.bookId, 'old');

      await tester.pumpWidget(
        _wrap(
          CoverImage(
            item: _item(id: 'new', hash: 'hash-new'),
            service: service,
            requestWidthPx: 256,
          ),
        ),
      );
      expect(service.cancelled, hasLength(1));
      expect(service.requests, hasLength(2));

      service.complete('old', CoverReady(File('old.png')));
      await tester.pump();

      // The late result must not swap the new card to the stale image.
      expect(find.byType(Image), findsNothing);
      service.complete('new', CoverReady(File('new.png')));
      await tester.pump();
      expect(service.requests.last.bookId, 'new');
    },
  );

  testWidgets('dispose cancels a pending cover request', (tester) async {
    final service = FakeCoverService()..pending = true;
    await tester.pumpWidget(
      _wrap(CoverImage(item: _item(), service: service, requestWidthPx: 256)),
    );
    await tester.pumpWidget(const SizedBox.shrink());

    expect(service.cancelled, hasLength(1));
  });

  testWidgets('long titles clamp to two lines and RTL layout works', (
    tester,
  ) async {
    final service = FakeCoverService()..pending = true;
    final title = 'Very long title ' * 12;

    await tester.pumpWidget(
      Directionality(
        textDirection: TextDirection.rtl,
        child: MediaQuery(
          data: MediaQueryData(textScaler: TextScaler.linear(2)),
          child: Material(
            child: BookCoverCard(
              item: _item(title: title, lastOpenedAt: DateTime(2026, 1, 2)),
              coverService: service,
              requestWidthPx: 256,
              onOpen: () {},
              onMenu: () {},
            ),
          ),
        ),
      ),
    );

    final titleWidget = tester.widget<Text>(
      find.ancestor(of: find.text(title), matching: find.byType(Text)),
    );
    expect(titleWidget.maxLines, 2);
    expect(titleWidget.overflow, TextOverflow.ellipsis);
    expect(find.byTooltip('More options for $title'), findsOneWidget);
  });

  testWidgets('progress badge exposes a semantic label', (tester) async {
    final service = FakeCoverService()..pending = true;
    await tester.pumpWidget(
      _wrap(
        BookCoverCard(
          item: _item(progressPercent: 42, lastOpenedAt: DateTime(2026, 1, 2)),
          coverService: service,
          requestWidthPx: 256,
          onOpen: () {},
          onMenu: () {},
        ),
      ),
    );

    expect(find.bySemanticsLabel('42 percent read'), findsOneWidget);
  });
}
