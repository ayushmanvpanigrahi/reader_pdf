import 'package:flutter_test/flutter_test.dart';
import 'package:pdf_reader/features/ocr/domain/models/ocr_capabilities.dart';
import 'package:pdf_reader/features/ocr/domain/models/ocr_page_result.dart';
import 'package:pdf_reader/features/ocr/domain/services/ocr_result_cache.dart';

OcrCacheKey _key({
  String bookId = 'b1',
  int page = 1,
  OcrScriptMode mode = OcrScriptMode.auto,
  String engine = 'ocr2',
}) {
  return OcrCacheKey(
    bookId: bookId,
    filePath: 'book.pdf',
    pageNumber: page,
    mode: mode,
    engineVersion: engine,
  );
}

OcrPageResult _result(String text, {String bookId = 'b1'}) {
  return OcrPageResult(
    bookId: bookId,
    pageNumber: 1,
    text: text,
    source: OcrSource.ocr,
    status: OcrStatus.success,
  );
}

void main() {
  test('keys differ by page, mode and engine version', () {
    expect(_key(), _key());
    expect(_key(page: 2) == _key(), isFalse);
    expect(_key(mode: OcrScriptMode.latin) == _key(), isFalse);
    expect(_key(engine: 'ocr3') == _key(), isFalse);
  });

  test('returns cached result and evicts the least recently used entry', () {
    final cache = InMemoryOcrResultCache(maxEntries: 2);
    final a = _key(page: 1);
    final b = _key(page: 2);
    final c = _key(page: 3);

    cache.put(a, _result('page 1'));
    cache.put(b, _result('page 2'));
    expect(cache.get(a)?.text, 'page 1');
    cache.put(c, _result('page 3'));

    expect(cache.get(b), isNull);
    expect(cache.get(a), isNotNull);
    expect(cache.get(c), isNotNull);
    expect(cache.length, 2);
  });

  test('removeWhere clears only the requested book', () {
    final cache = InMemoryOcrResultCache();
    cache.put(_key(bookId: 'b1'), _result('b1', bookId: 'b1'));
    cache.put(_key(bookId: 'b2'), _result('b2', bookId: 'b2'));

    cache.removeWhere(bookId: 'b1');

    expect(cache.length, 1);
    expect(cache.get(_key(bookId: 'b2'))?.text, 'b2');
    cache.clear();
    expect(cache.length, 0);
  });
}
