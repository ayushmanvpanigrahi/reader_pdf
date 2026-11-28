import 'dart:async';
import 'dart:typed_data';

import 'package:bloc_test/bloc_test.dart';
import 'package:cross_file/cross_file.dart';
import 'package:file_picker/file_picker.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:pdf_reader/features/library/domain/models/book.dart';
import 'package:pdf_reader/features/library/presentation/cubit/library_cubit.dart';
import 'package:pdf_reader/features/library/presentation/cubit/library_state.dart';

import '../../../helpers/fake_library_data.dart';

Book _book(
  String id,
  String title, {
  DateTime? createdAt,
  DateTime? lastReadAt,
  int pageCount = 10,
}) {
  final created = createdAt ?? DateTime(2026, 1, 1);
  return Book(
    id: id,
    title: title,
    filePath: 'books/$id.pdf',
    fileSize: 1000,
    pageCount: pageCount,
    createdAt: created,
    lastReadAt: lastReadAt ?? created,
  );
}

base class _FakePlatformFile extends PlatformFile {
  _FakePlatformFile({required this.name, required String path})
    : uri = Uri.file(path);

  @override
  final String name;

  @override
  final Uri uri;

  static const int size = 2048;

  @override
  XFile get xFile =>
      XFile.fromData(Uint8List(0), name: name, path: uri.toFilePath());

  @override
  int? lengthSync() => size;

  @override
  Future<int?> length() async => size;

  @override
  Future<Uint8List> readAsBytes() async => Uint8List(0);

  @override
  Stream<Uint8List> readAsByteStream() => Stream.value(Uint8List(0));
}

LibraryCubit _cubit({
  required FakeBookRepository books,
  FakeProgressRepository? progress,
  FakeCoverService? covers,
  FilePickerFn? filePicker,
}) {
  return LibraryCubit(
    bookRepository: books,
    progressRepository: progress ?? FakeProgressRepository(),
    coverService: covers,
    pathResolver: (stored) async => 'C:/app/$stored',
    contentHashBuilder: (book, absolute) => 'hash-${book.id}',
    searchDebounce: Duration.zero,
    filePicker: filePicker,
  );
}

Future<void> _settle() => Future<void>.delayed(const Duration(milliseconds: 5));

void main() {
  test('loadBooks sorts by title and computes content hashes', () async {
    final books = FakeBookRepository(
      books: [_book('b', 'Zebra'), _book('a', 'alpha')],
    );
    final cubit = _cubit(books: books);

    await cubit.loadBooks();

    expect(cubit.state.status, LibraryStatus.ready);
    expect(cubit.state.items.map((item) => item.title), ['alpha', 'Zebra']);
    expect(cubit.state.items.map((item) => item.contentHash), [
      'hash-a',
      'hash-b',
    ]);
    expect(cubit.state.totalCount, 2);
    await cubit.close();
  });

  test(
    'search is debounced and filters by title, case-insensitively',
    () async {
      final books = FakeBookRepository(
        books: [_book('a', 'Alpha Guide'), _book('b', 'Beta Manual')],
      );
      final cubit = _cubit(books: books);
      await cubit.loadBooks();

      cubit.setQuery('  BETA  ');
      await _settle();
      expect(cubit.state.query, '  BETA  ');
      expect(cubit.state.items.map((item) => item.title), ['Beta Manual']);

      cubit.setQuery('');
      await _settle();
      expect(cubit.state.items, hasLength(2));
      await cubit.close();
    },
  );

  test('tabs filter correctly and folders is an honest placeholder', () async {
    final opened = DateTime(2026, 2, 1);
    final books = FakeBookRepository(
      books: [
        _book(
          'a',
          'Alpha',
          createdAt: DateTime(2026, 1, 1),
          lastReadAt: opened,
        ),
        _book(
          'b',
          'Beta',
          createdAt: DateTime(2026, 1, 2),
          lastReadAt: DateTime(2026, 1, 2),
        ),
      ],
    );
    final cubit = _cubit(books: books);
    await cubit.loadBooks();

    cubit.setTab(LibraryTab.recent);
    expect(cubit.state.items.map((item) => item.title), ['Alpha']);

    cubit.setTab(LibraryTab.folders);
    expect(cubit.state.items, isEmpty);
    expect(cubit.state.folderPlaceholder, isTrue);
    expect(cubit.state.status, LibraryStatus.ready);

    cubit.setTab(LibraryTab.library);
    expect(cubit.state.items, hasLength(2));
    expect(cubit.state.folderPlaceholder, isFalse);
    await cubit.close();
  });

  test('sort changes order by title, date added and last opened', () async {
    final books = FakeBookRepository(
      books: [
        _book(
          'a',
          'Zebra',
          createdAt: DateTime(2026, 1, 1),
          lastReadAt: DateTime(2026, 3, 1),
        ),
        _book(
          'b',
          'alpha',
          createdAt: DateTime(2026, 2, 1),
          lastReadAt: DateTime(2026, 2, 2),
        ),
      ],
    );
    final cubit = _cubit(books: books);
    await cubit.loadBooks();

    expect(cubit.state.items.map((item) => item.title), ['alpha', 'Zebra']);

    cubit.setSort(LibrarySort.dateAdded);
    expect(cubit.state.items.map((item) => item.title), ['alpha', 'Zebra']);

    cubit.setSort(LibrarySort.lastOpened);
    expect(cubit.state.items.map((item) => item.title), ['Zebra', 'alpha']);
    await cubit.close();
  });

  test('loadBooks emits failure state on repository error', () async {
    final books = FakeBookRepository()..failLoad = true;
    final cubit = _cubit(books: books);

    await cubit.loadBooks();

    expect(cubit.state.status, LibraryStatus.failure);
    expect(cubit.state.failure, isNotNull);
    expect(cubit.state.failure!.message, contains('Could not load books'));
    await cubit.close();
  });

  test('importPdf copies a file then refreshes and requests a cover', () async {
    final books = FakeBookRepository();
    final covers = FakeCoverService();
    final cubit = _cubit(
      books: books,
      covers: covers,
      filePicker: () async => [
        _FakePlatformFile(name: 'Imported.pdf', path: 'C:/source/Imported.pdf'),
      ],
    );

    await cubit.importPdf();
    await _settle();

    expect(cubit.state.status, LibraryStatus.ready);
    expect(cubit.state.items, hasLength(1));
    expect(cubit.state.items.single.title, 'Imported.pdf');
    expect(covers.requests, hasLength(1));
    expect(covers.requests.single.absolutePdfPath, contains('Imported.pdf'));
    await cubit.close();
  });

  test(
    'pickPdfForImport detects duplicate title and supports rename or re-import',
    () async {
      final books = FakeBookRepository(
        books: [_book('existing-1', 'My Book')],
      );
      final covers = FakeCoverService();
      final cubit = _cubit(
        books: books,
        covers: covers,
        filePicker: () async => [
          _FakePlatformFile(name: 'my_book.pdf', path: 'C:/source/my_book.pdf'),
        ],
      );
      await cubit.loadBooks();

      final pending = await cubit.pickPdfForImport();
      expect(pending, isNotNull);
      expect(pending!.existingDuplicate?.id, 'existing-1');
      expect(pending.suggestedTitle, 'my book');

      await cubit.completeImport(pending, customTitle: 'My Book (2)');
      expect(cubit.state.items, hasLength(2));
      expect(
        cubit.state.items.map((item) => item.title),
        containsAll(['My Book', 'My Book (2)']),
      );

      await cubit.completeImport(pending, replaceExisting: true);
      expect(cubit.state.items, hasLength(2));
      expect(covers.deleted, contains('existing-1'));
      await cubit.close();
    },
  );

  test('renameBook changes the title through the repository', () async {
    final books = FakeBookRepository(books: [_book('a', 'Old title')]);
    final cubit = _cubit(books: books);
    await cubit.loadBooks();

    await cubit.renameBook('a', '  New title  ');

    expect(cubit.state.items.single.title, 'New title');
    await cubit.close();
  });

  test('deleteBook removes the book and its cover cache', () async {
    final books = FakeBookRepository(books: [_book('a', 'Delete me')]);
    final covers = FakeCoverService();
    final cubit = _cubit(books: books, covers: covers);
    await cubit.loadBooks();

    await cubit.deleteBook('a');

    expect(cubit.state.status, LibraryStatus.empty);
    expect(covers.deleted, ['a']);
    await cubit.close();
  });

  test('watchBooks keeps the grid in sync after a rename', () async {
    final books = FakeBookRepository(books: [_book('a', 'Old')]);
    final cubit = _cubit(books: books);
    await cubit.loadBooks();
    cubit.startWatching();

    await books.updateBookTitle('a', 'Fresh');
    await _settle();

    expect(cubit.state.items.single.title, 'Fresh');
    await cubit.close();
  });

  test('empty library emits the empty state', () async {
    final cubit = _cubit(books: FakeBookRepository());

    await cubit.loadBooks();

    expect(cubit.state.status, LibraryStatus.empty);
    expect(cubit.state.items, isEmpty);
    await cubit.close();
  });

  test('late watcher emissions after close do not change state', () async {
    final books = FakeBookRepository(books: [_book('a', 'Old')]);
    final cubit = _cubit(books: books);
    cubit.startWatching();
    await cubit.loadBooks();
    await cubit.close();

    await books.updateBookTitle('a', 'Ignored');
    await _settle();

    expect(cubit.state.items.single.title, 'Old');
  });

  group('blocTest contract', () {
    blocTest<LibraryCubit, LibraryState>(
      'emits loading then ready with sorted books',
      build: () => _cubit(
        books: FakeBookRepository(
          books: [_book('b', 'Zebra'), _book('a', 'alpha')],
        ),
      ),
      act: (cubit) => cubit.loadBooks(),
      expect: () => [
        isA<LibraryState>().having(
          (state) => state.status,
          'status',
          LibraryStatus.loading,
        ),
        isA<LibraryState>()
            .having((state) => state.status, 'status', LibraryStatus.ready)
            .having(
              (state) => state.items.map((item) => item.title).toList(),
              'titles',
              ['alpha', 'Zebra'],
            ),
      ],
    );

    blocTest<LibraryCubit, LibraryState>(
      'emits the empty status for an empty library',
      build: () => _cubit(books: FakeBookRepository()),
      act: (cubit) => cubit.loadBooks(),
      expect: () => [
        isA<LibraryState>().having(
          (state) => state.status,
          'status',
          LibraryStatus.loading,
        ),
        isA<LibraryState>().having(
          (state) => state.status,
          'status',
          LibraryStatus.empty,
        ),
      ],
    );

    blocTest<LibraryCubit, LibraryState>(
      'emits failure when the repository throws',
      build: () => _cubit(books: FakeBookRepository()..failLoad = true),
      act: (cubit) => cubit.loadBooks(),
      expect: () => [
        isA<LibraryState>().having(
          (state) => state.status,
          'status',
          LibraryStatus.loading,
        ),
        isA<LibraryState>()
            .having((state) => state.status, 'status', LibraryStatus.failure)
            .having((state) => state.failure, 'failure', isNotNull),
      ],
    );

    blocTest<LibraryCubit, LibraryState>(
      'debounced search emits filtered books',
      build: () => _cubit(
        books: FakeBookRepository(
          books: [_book('a', 'Alpha Guide'), _book('b', 'Beta Manual')],
        ),
      ),
      act: (cubit) async {
        await cubit.loadBooks();
        cubit.setQuery('beta');
        await _settle();
      },
      expect: () => [
        isA<LibraryState>().having(
          (state) => state.status,
          'status',
          LibraryStatus.loading,
        ),
        isA<LibraryState>().having(
          (state) => state.status,
          'status',
          LibraryStatus.ready,
        ),
        isA<LibraryState>()
            .having((state) => state.query, 'query', 'beta')
            .having(
              (state) => state.items.map((item) => item.title).toList(),
              'titles',
              ['Beta Manual'],
            ),
      ],
    );

    blocTest<LibraryCubit, LibraryState>(
      'tab changes emit the recent-only view',
      build: () => _cubit(
        books: FakeBookRepository(
          books: [
            _book(
              'a',
              'Alpha',
              createdAt: DateTime(2026, 1, 1),
              lastReadAt: DateTime(2026, 2, 1),
            ),
            _book(
              'b',
              'Beta',
              createdAt: DateTime(2026, 1, 2),
              lastReadAt: DateTime(2026, 1, 2),
            ),
          ],
        ),
      ),
      act: (cubit) async {
        await cubit.loadBooks();
        cubit.setTab(LibraryTab.recent);
      },
      expect: () => [
        isA<LibraryState>().having(
          (state) => state.status,
          'status',
          LibraryStatus.loading,
        ),
        isA<LibraryState>().having(
          (state) => state.status,
          'status',
          LibraryStatus.ready,
        ),
        isA<LibraryState>()
            .having((state) => state.tab, 'tab', LibraryTab.recent)
            .having(
              (state) => state.items.map((item) => item.title).toList(),
              'titles',
              ['Alpha'],
            ),
      ],
    );
  });
}
