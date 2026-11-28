import 'dart:io';

import 'package:path/path.dart' as p;
import 'package:path_provider/path_provider.dart';

/// Resolves a stored (preferably relative) book path to a real file path.
typedef PathResolver = Future<String> Function(String storedPath);

/// Resolves paths against the app-managed `books/` directory at runtime.
///
/// Legacy rows may contain absolute paths; those are accepted when the file
/// still exists, otherwise the basename is resolved against the managed base.
/// No new absolute path is ever written to storage by this resolver.
final class FileLibraryPathResolver {
  FileLibraryPathResolver({Future<Directory> Function()? documentsDirectory})
    : _documentsDirectory =
          documentsDirectory ?? getApplicationDocumentsDirectory;

  final Future<Directory> Function() _documentsDirectory;

  Future<String> resolve(String storedPath) async {
    if (p.isAbsolute(storedPath) && _fileExists(storedPath)) {
      return storedPath;
    }
    final base = await _documentsDirectory();
    final relative = p.isAbsolute(storedPath)
        ? p.basename(storedPath)
        : storedPath;
    return p.join(base.path, 'books', relative);
  }

  static bool _fileExists(String path) {
    try {
      return File(path).existsSync();
    } catch (_) {
      return false;
    }
  }
}
