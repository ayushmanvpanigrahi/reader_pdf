import 'dart:async';
import 'dart:io';
import 'dart:typed_data';

import 'package:flutter_test/flutter_test.dart';
import 'package:pdf_reader/features/library/data/cover/pdfrx_cover_thumbnail_service.dart';
import 'package:pdf_reader/features/library/domain/cover/cover_cache_key.dart';
import 'package:pdf_reader/features/library/domain/cover/cover_thumbnail_service.dart';

const _pngSignature = <int>[0x89, 0x50, 0x4E, 0x47, 0x0D, 0x0A, 0x1A, 0x0A];

CoverRequest _request({String id = 'book-1', String hash = 'abcdef123456'}) {
  return CoverRequest(
    bookId: id,
    contentHash: hash,
    absolutePdfPath: '/tmp/not-used.pdf',
    targetWidthPx: 256,
  );
}

String _expectedPath(Directory cacheDirectory, CoverRequest request) {
  final key = coverCacheKey(
    bookId: request.bookId,
    contentHash: request.contentHash,
    bucket: coverWidthBucket(request.targetWidthPx),
  );
  return '${cacheDirectory.path}${Platform.pathSeparator}covers'
      '${Platform.pathSeparator}$key';
}

void main() {
  late Directory temp;
  late int renderCount;
  late Completer<void>? gate;

  setUp(() async {
    temp = await Directory.systemTemp.createTemp('cover_service_test');
    renderCount = 0;
    gate = null;
  });

  tearDown(() {
    if (temp.existsSync()) temp.deleteSync(recursive: true);
  });

  PdfrxCoverThumbnailService makeService() {
    return PdfrxCoverThumbnailService(
      cacheDirectory: temp,
      renderer: (request, out) async {
        renderCount++;
        final wait = gate;
        if (wait != null) await wait.future;
        await out.parent.create(recursive: true);
        await out.writeAsBytes(Uint8List.fromList(_pngSignature), flush: true);
        return CoverReady(out);
      },
    );
  }

  test('a disk cache hit skips the renderer', () async {
    final service = makeService();
    final request = _request();

    final first = await service.request(request).future;
    final second = await service.request(request).future;

    expect(first, isA<CoverReady>());
    expect(second, isA<CoverReady>());
    expect(renderCount, 1);
    expect(File(_expectedPath(temp, request)).existsSync(), isTrue);
  });

  test('a 0-byte cached file is treated as a miss and regenerated', () async {
    final service = makeService();
    final request = _request();
    final broken = File(_expectedPath(temp, request));
    await broken.parent.create(recursive: true);
    await broken.writeAsBytes(const <int>[]);

    final result = await service.request(request).future;

    expect(result, isA<CoverReady>());
    expect(renderCount, 1);
    expect(broken.lengthSync(), _pngSignature.length);
  });

  test('in-flight dedupe renders once and leaves no tmp file', () async {
    final service = makeService();
    gate = Completer<void>();
    final request = _request();

    final first = service.request(request).future;
    final second = service.request(request).future;
    await Future<void>.delayed(Duration.zero);

    expect(renderCount, 1);
    gate!.complete();
    final results = await Future.wait([first, second]);

    expect(results, everyElement(isA<CoverReady>()));
    expect(renderCount, 1);
    final covers = Directory('${temp.path}${Platform.pathSeparator}covers');
    expect(
      covers.listSync().where((entity) => entity.path.endsWith('.tmp')),
      isEmpty,
    );
  });

  test('deleting a book removes its cached covers', () async {
    final service = makeService();
    final request = _request(id: 'delete-me');

    await service.request(request).future;
    final cached = File(_expectedPath(temp, request));
    expect(cached.existsSync(), isTrue);

    await service.deleteCoversForBook('delete-me');
    expect(cached.existsSync(), isFalse);
  });
}
