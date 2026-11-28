import 'package:material_ui/material_ui.dart';
import 'package:pdfrx/pdfrx.dart';

import 'app/app.dart';
import 'app/di/injection.dart';
import 'core/utils/app_logger.dart';

void main() async {
  WidgetsFlutterBinding.ensureInitialized();

  // Required for direct PdfDocument/PdfPage rendering (covers). Verified:
  // pdfrxFlutterInitialize() returns Future<void> in resolved pdfrx 2.13.1.
  await pdfrxFlutterInitialize();

  AppLogger.info('Starting AI PDF Reader application...', tag: 'Bootstrap');
  await setupInjection();

  runApp(const ReaderApp());
}
