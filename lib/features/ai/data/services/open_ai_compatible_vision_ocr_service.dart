import 'dart:convert';
import 'dart:typed_data';

import 'package:dio/dio.dart';

import '../../../../core/utils/app_logger.dart';
import '../../../ocr/domain/models/ocr_capabilities.dart';
import '../../../ocr/domain/models/ocr_page_result.dart';
import '../../../ocr/domain/models/ocr_region.dart';
import '../../domain/repositories/ai_provider_settings_repository.dart';
import '../../domain/services/vision_ocr_service.dart';
import 'vision_ocr_transport.dart';

/// OCR-6: opt-in cloud transcription through a vision-capable provider.
///
/// No fallback, no retries, and no automatic mode switching. The caller has
/// already obtained consent and rendered exactly the bytes sent here.
class OpenAiCompatibleVisionOcrService implements VisionOcrService {
  static const String engineVersion = 'enhanced-cloud-openai-compatible-v1';
  static const int maxImageBytes = 4 * 1024 * 1024;
  static const String _systemPrompt =
      'You are an OCR engine. Transcribe exactly the text visible in the '
      'image. Preserve the original script (Devanagari stays Devanagari) and '
      'all diacritics (IAST: ā ī ū ṛ ṝ ḷ ṃ ṁ ḥ ś ṣ ṇ ṭ ḍ ñ ṅ). Do not '
      'translate, correct, complete or explain. Keep line breaks. Mark '
      'unreadable parts as [?]. Output only the transcription.';

  const OpenAiCompatibleVisionOcrService({
    required this.settings,
    required this.secretStore,
    required this.transport,
  });

  final IAiProviderSettingsRepository settings;
  final Future<String?> Function(String providerId) secretStore;
  final VisionOcrTransport transport;

  @override
  Future<OcrPageResult> recognize({
    required String bookId,
    required int pageNumber,
    required Uint8List imagePng,
    required String providerId,
    required String modelId,
    OcrRegion? region,
    CancelToken? cancelToken,
  }) async {
    final base = _result(
      bookId: bookId,
      pageNumber: pageNumber,
      region: region,
      providerId: providerId,
      modelId: modelId,
    );

    if (imagePng.isEmpty) {
      return _failed(base, 'There is no image to send.');
    }
    if (imagePng.length > maxImageBytes) {
      return _failed(
        base,
        'The image is too large for cloud OCR. Try a smaller selected area.',
      );
    }

    final config = await settings.getVisionProvider();
    if (config == null ||
        config.id != providerId ||
        !config.isVisionReady ||
        config.adapterType.name != 'openAiCompatible') {
      return _unsupported(
        base,
        'Enhanced OCR provider is not configured. Add a vision model in Settings.',
      );
    }
    if (config.preferredVisionModelId != modelId) {
      return _unsupported(
        base,
        'The selected vision model is no longer configured.',
      );
    }

    final apiKey = await secretStore(providerId);
    if (apiKey == null || apiKey.trim().isEmpty) {
      return _unsupported(
        base,
        'No API key is saved for ${config.displayName}. Add one in Settings.',
      );
    }

    final dataUri = 'data:image/png;base64,${base64Encode(imagePng)}';
    final body = <String, dynamic>{
      'model': modelId,
      'temperature': 0,
      'messages': <Map<String, dynamic>>[
        <String, dynamic>{'role': 'system', 'content': _systemPrompt},
        <String, dynamic>{
          'role': 'user',
          'content': <Map<String, dynamic>>[
            <String, dynamic>{
              'type': 'text',
              'text': region == null
                  ? 'Transcribe this page exactly.'
                  : 'Transcribe this page region exactly.',
            },
            <String, dynamic>{
              'type': 'image_url',
              'image_url': <String, dynamic>{'url': dataUri},
            },
          ],
        },
      ],
    };

    AppLogger.info(
      '[VisionOcr] provider=$providerId model=$modelId '
      'bytes=${imagePng.length} region=${region?.cacheKey ?? 'page'}',
    );

    try {
      final response = await transport.postChatCompletion(
        baseUrl: config.normalizedBaseUrl,
        body: body,
        apiKey: apiKey,
        cancelToken: cancelToken,
      );
      final text = _extractText(response.data);
      if (text.trim().isEmpty) {
        return _failed(base, 'The vision provider returned no transcription.');
      }
      final actualModel = response.actualModelId?.trim().isNotEmpty == true
          ? response.actualModelId!.trim()
          : modelId;
      return base.copyWith(
        text: text,
        status: OcrStatus.success,
        modelId: actualModel,
        notes: <String>[
          'AI-transcribed — may contain errors.',
          'Enhanced OCR · $actualModel via ${config.displayName}.',
          if (region != null) 'Cropped OCR from the selected area.',
        ],
      );
    } catch (error) {
      if (cancelToken?.isCancelled ?? false) {
        return base.copyWith(
          status: OcrStatus.cancelled,
          errorMessage: 'Enhanced OCR was cancelled.',
          notes: const <String>['Enhanced OCR was cancelled.'],
        );
      }
      AppLogger.warning('[VisionOcr] request failed', error: error);
      final detail = AppLogger.sanitize(error.toString());
      return _failed(
        base,
        detail.isNotEmpty
            ? 'Enhanced OCR failed. $detail'
            : 'Enhanced OCR failed. Please try again.',
      );
    }
  }

  String _extractText(Map<String, dynamic> data) {
    final choices = data['choices'];
    if (choices is! List || choices.isEmpty) return '';
    final first = choices.first;
    if (first is! Map) return '';
    final message = first['message'];
    if (message is! Map) return '';
    final content = message['content'];
    if (content is String) return content;
    if (content is List) {
      final parts = <String>[];
      for (final part in content) {
        if (part is Map && part['type'] == 'text' && part['text'] is String) {
          parts.add(part['text'] as String);
        }
      }
      return parts.join('\n');
    }
    return '';
  }

  OcrPageResult _result({
    required String bookId,
    required int pageNumber,
    required OcrRegion? region,
    required String providerId,
    required String modelId,
  }) {
    return OcrPageResult(
      bookId: bookId,
      pageNumber: pageNumber,
      text: '',
      mode: OcrScriptMode.enhancedCloud,
      source: OcrSource.ocr,
      status: OcrStatus.failed,
      region: region,
      providerId: providerId,
      modelId: modelId,
    );
  }

  OcrPageResult _unsupported(OcrPageResult base, String message) {
    return base.copyWith(
      status: OcrStatus.unsupported,
      errorMessage: message,
      notes: <String>[message],
    );
  }

  OcrPageResult _failed(OcrPageResult base, String message) {
    return base.copyWith(
      status: OcrStatus.failed,
      errorMessage: message,
      notes: <String>[message],
    );
  }
}
