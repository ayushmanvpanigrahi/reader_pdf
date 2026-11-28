import 'package:flutter_test/flutter_test.dart';
import 'package:pdf_reader/features/library/domain/cover/cover_cache_key.dart';

void main() {
  group('coverCacheKey', () {
    test('is stable for the same inputs', () {
      final first = coverCacheKey(
        bookId: 'book-1',
        contentHash: 'abcdef1234567890',
        bucket: 384,
      );
      final second = coverCacheKey(
        bookId: 'book-1',
        contentHash: 'abcdef1234567890',
        bucket: 384,
      );

      expect(first, second);
      expect(first, endsWith('.png'));
      expect(first, contains('_384_v$coverRendererVersion.png'));
    });

    test('changes with content hash, bucket and renderer version', () {
      const base = (bookId: 'book-1', contentHash: 'abcdef1234567890');

      final key = coverCacheKey(
        bookId: base.bookId,
        contentHash: base.contentHash,
        bucket: 256,
      );
      expect(
        coverCacheKey(
          bookId: base.bookId,
          contentHash: '9999999999999999',
          bucket: 256,
        ),
        isNot(key),
      );
      expect(
        coverCacheKey(
          bookId: base.bookId,
          contentHash: base.contentHash,
          bucket: 512,
        ),
        isNot(key),
      );
      expect(
        coverCacheKey(
          bookId: base.bookId,
          contentHash: base.contentHash,
          bucket: 256,
          version: coverRendererVersion + 1,
        ),
        isNot(key),
      );
    });

    test('never uses Object.hashCode for the key', () {
      final key = coverCacheKey(
        bookId: 'book-1',
        contentHash: 'abcdef1234567890',
        bucket: 256,
      );
      expect(key, isNot(contains('hashCode')));
      expect(key, matches(RegExp(r'^[A-Za-z0-9._-]+$')));
    });
  });

  group('coverWidthBucket', () {
    test('snaps up to 256/384/512', () {
      expect(coverWidthBucket(100), 256);
      expect(coverWidthBucket(256), 256);
      expect(coverWidthBucket(257), 384);
      expect(coverWidthBucket(384), 384);
      expect(coverWidthBucket(385), 512);
      expect(coverWidthBucket(2000), 512);
    });
  });

  group('contentHashForBook', () {
    test('is deterministic and changes when metadata changes', () {
      final first = contentHashForBook(
        bookId: 'book-1',
        fileSize: 100,
        modifiedMicroseconds: 1234,
      );
      expect(
        contentHashForBook(
          bookId: 'book-1',
          fileSize: 100,
          modifiedMicroseconds: 1234,
        ),
        first,
      );
      expect(
        contentHashForBook(
          bookId: 'book-1',
          fileSize: 101,
          modifiedMicroseconds: 1234,
        ),
        isNot(first),
      );
    });
  });
}
