import 'dart:convert';
import 'dart:typed_data';

import 'package:dio/dio.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:pdf_reader/core/utils/app_logger.dart';
import 'package:pdf_reader/features/ai/data/services/open_ai_compatible_vision_ocr_service.dart';
import 'package:pdf_reader/features/ai/data/services/vision_ocr_transport.dart';
import 'package:pdf_reader/features/ai/domain/models/ai_provider_config.dart';
import 'package:pdf_reader/features/ai/domain/repositories/ai_provider_settings_repository.dart';
import 'package:pdf_reader/features/ocr/domain/models/ocr_capabilities.dart';
import 'package:pdf_reader/features/ocr/domain/models/ocr_page_result.dart';

class _FakeSettings implements IAiProviderSettingsRepository {
  _FakeSettings(this.config);

  AiProviderConfig? config;

  @override
  Future<AiProviderConfig?> getVisionProvider() async => config;

  @override
  Future<void> saveVisionProvider(AiProviderConfig config) async {
    this.config = config;
  }

  @override
  Future<void> clearVisionProvider() async => config = null;
}

class _FakeTransport implements VisionOcrTransport {
  _FakeTransport({this.response, this.onCall});

  final Map<String, dynamic>? response;
  final Future<void> Function(CancelToken? token)? onCall;

  int calls = 0;
  String? baseUrl;
  String? apiKey;
  Map<String, dynamic>? body;

  @override
  Future<VisionOcrTransportResponse> postChatCompletion({
    required String baseUrl,
    required Map<String, dynamic> body,
    required String apiKey,
    CancelToken? cancelToken,
  }) async {
    calls++;
    this.baseUrl = baseUrl;
    this.apiKey = apiKey;
    this.body = body;
    await onCall?.call(cancelToken);
    final data = response;
    if (data == null) {
      throw StateError('No fake response configured.');
    }
    return VisionOcrTransportResponse(
      data: data,
      actualModelId: data['model'] as String?,
    );
  }
}

void main() {
  const providerId = 'vision-provider';
  const modelId = 'configured-vision-model';
  const verse =
      'भूमिरापोऽनलो वायुः खं मनो बुद्धिरेव च ।\n'
      'अहंकार इतीयं मे भिन्ना प्रकृतिरष्टधा ॥ ४ ॥';

  final config = AiProviderConfig(
    id: providerId,
    displayName: 'Acme Vision',
    baseUrl: 'https://api.example.com/v1/',
    adapterType: AiAdapterType.openAiCompatible,
    preferredVisionModelId: modelId,
    visionEnabled: true,
    visionCertainty: AiCapabilityCertainty.userConfigured,
  );

  final image = Uint8List.fromList(utf8.encode('fake-png-bytes'));

  OpenAiCompatibleVisionOcrService buildService({
    required _FakeSettings settings,
    required _FakeTransport transport,
    String? apiKey = 'sk-test-secret',
  }) {
    return OpenAiCompatibleVisionOcrService(
      settings: settings,
      secretStore: (_) async => apiKey,
      transport: transport,
    );
  }

  test(
    'successful vision OCR preserves Unicode and labels AI output',
    () async {
      final settings = _FakeSettings(config);
      final transport = _FakeTransport(
        response: <String, dynamic>{
          'model': 'echoed-model',
          'choices': <Map<String, dynamic>>[
            <String, dynamic>{
              'message': <String, dynamic>{'content': verse},
            },
          ],
        },
      );
      final service = buildService(settings: settings, transport: transport);

      final result = await service.recognize(
        bookId: 'b1',
        pageNumber: 7,
        imagePng: image,
        providerId: providerId,
        modelId: modelId,
      );

      expect(result.status, OcrStatus.success);
      expect(result.mode, OcrScriptMode.enhancedCloud);
      expect(result.text, verse);
      expect(result.modelId, 'echoed-model');
      expect(result.notes, contains('AI-transcribed — may contain errors.'));
      expect(
        result.notes,
        contains('Enhanced OCR · echoed-model via Acme Vision.'),
      );
      expect(transport.calls, 1);
      expect(transport.baseUrl, 'https://api.example.com/v1');
      expect(transport.apiKey, 'sk-test-secret');
    },
  );

  test(
    'image payload is present in the request but never in sanitized logs',
    () async {
      final transport = _FakeTransport(
        response: <String, dynamic>{
          'choices': <Map<String, dynamic>>[
            <String, dynamic>{
              'message': <String, dynamic>{'content': 'Transcribed'},
            },
          ],
        },
      );
      final service = buildService(
        settings: _FakeSettings(config),
        transport: transport,
      );

      await service.recognize(
        bookId: 'b1',
        pageNumber: 1,
        imagePng: image,
        providerId: providerId,
        modelId: modelId,
      );

      final body = transport.body!;
      final content = body['messages'] as List;
      final userParts = (content.last as Map)['content'] as List;
      final imagePart = userParts.last as Map;
      final url = ((imagePart['image_url'] as Map)['url'] as String);
      expect(url, startsWith('data:image/png;base64,'));

      final sanitized = AppLogger.sanitize(
        'request=${jsonEncode(body)} authorization: Bearer abcdefghijklmnop',
      );
      expect(sanitized, isNot(contains('data:image/png;base64,')));
      expect(sanitized, contains('[IMAGE DATA REDACTED]'));
      expect(sanitized, contains('[REDACTED]'));
    },
  );

  test(
    'missing API key returns unsupported without sending an image',
    () async {
      final transport = _FakeTransport();
      final service = buildService(
        settings: _FakeSettings(config),
        transport: transport,
        apiKey: null,
      );

      final result = await service.recognize(
        bookId: 'b1',
        pageNumber: 1,
        imagePng: image,
        providerId: providerId,
        modelId: modelId,
      );

      expect(result.status, OcrStatus.unsupported);
      expect(result.errorMessage, contains('No API key'));
      expect(transport.calls, 0);
    },
  );

  test('cancelled request maps to cancelled and never falls back', () async {
    final cancelToken = CancelToken();
    final transport = _FakeTransport(
      onCall: (token) async {
        token?.cancel('user cancelled');
        throw DioException(
          requestOptions: RequestOptions(path: '/chat/completions'),
          type: DioExceptionType.cancel,
        );
      },
    );
    final service = buildService(
      settings: _FakeSettings(config),
      transport: transport,
    );

    final result = await service.recognize(
      bookId: 'b1',
      pageNumber: 1,
      imagePng: image,
      providerId: providerId,
      modelId: modelId,
      cancelToken: cancelToken,
    );

    expect(result.status, OcrStatus.cancelled);
    expect(result.mode, OcrScriptMode.enhancedCloud);
    expect(result.notes, contains('Enhanced OCR was cancelled.'));
  });
}
