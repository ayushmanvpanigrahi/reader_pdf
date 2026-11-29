import 'dart:typed_data';

import 'package:dio/dio.dart';
import 'package:material_ui/material_ui.dart';

import 'package:pdf_reader/features/ai/domain/repositories/ai_provider_settings_repository.dart';
import 'package:pdf_reader/features/ocr/data/services/pdf_ocr_image_renderer.dart';
import 'package:pdf_reader/features/ocr/domain/models/ocr_region.dart';
import 'package:pdf_reader/features/ocr/domain/services/enhanced_ocr_settings.dart';
import 'package:pdf_reader/features/text_selection/presentation/widgets/enhanced_ocr_consent_dialog.dart';

/// Everything the cubit needs after the user has approved the exact image.
typedef PreparedEnhancedOcrRequest = ({
  Uint8List imagePng,
  String providerId,
  String modelId,
  OcrRegion? region,
  CancelToken cancelToken,
});

/// Coordinates consent and rendering outside the reader's state logic.
///
/// The image shown in the dialog is the same byte array passed to the vision
/// service. Nothing is sent until the user chooses "Send once" or "Always".
class EnhancedOcrFlow {
  const EnhancedOcrFlow({
    required this.renderer,
    required this.providerSettings,
    required this.consentSettings,
  });

  static const int uploadLongSidePx = 2000;
  static const int uploadMaxPixels = 3_000_000;

  final IPdfOcrImageRenderer renderer;
  final IAiProviderSettingsRepository providerSettings;
  final EnhancedOcrSettings consentSettings;

  Future<PreparedEnhancedOcrRequest?> prepare({
    required BuildContext context,
    required String filePath,
    required int pageNumber,
    OcrRegion? region,
  }) async {
    if (consentSettings.consent == EnhancedOcrConsent.disabled) {
      _message(context, 'Enhanced OCR is turned off in Settings.');
      return null;
    }

    final config = await providerSettings.getVisionProvider();
    if (!context.mounted) return null;
    if (config == null || !config.isVisionReady) {
      _message(
        context,
        'Add a vision provider and model in Settings before using Enhanced OCR.',
      );
      return null;
    }

    final alreadyAllowed = await consentSettings.shouldAlwaysAllow(config.id);
    if (!context.mounted) return null;

    final Uint8List image;
    try {
      image = await renderer.renderPng(
        filePath: filePath,
        pageNumber: pageNumber,
        region: region,
        longSidePx: uploadLongSidePx,
        maxPixels: uploadMaxPixels,
      );
    } catch (error) {
      if (!context.mounted) return null;
      _message(context, 'Could not prepare the image for Enhanced OCR.');
      return null;
    }
    if (!context.mounted) return null;

    if (!alreadyAllowed) {
      final choice = await showEnhancedOcrConsentDialog(
        context: context,
        providerName: config.displayName,
        modelId: config.preferredVisionModelId,
        previewPng: image,
        isRegion: region != null,
      );
      if (choice == null || !choice.send) return null;
      if (!context.mounted) return null;
      if (choice.remember) {
        await consentSettings.rememberProvider(config.id);
      }
    }

    return (
      imagePng: image,
      providerId: config.id,
      modelId: config.preferredVisionModelId,
      region: region,
      cancelToken: CancelToken(),
    );
  }

  void _message(BuildContext context, String message) {
    ScaffoldMessenger.maybeOf(context)?.showSnackBar(
      SnackBar(content: Text(message), duration: const Duration(seconds: 3)),
    );
  }
}
