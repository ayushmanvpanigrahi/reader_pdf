import 'package:dio/dio.dart';

import '../../../../core/network/dio_client.dart';

/// Minimal, testable boundary around a provider's HTTP wire format.
abstract interface class VisionOcrTransport {
  Future<VisionOcrTransportResponse> postChatCompletion({
    required String baseUrl,
    required Map<String, dynamic> body,
    required String apiKey,
    CancelToken? cancelToken,
  });
}

class VisionOcrTransportResponse {
  const VisionOcrTransportResponse({required this.data, this.actualModelId});

  final Map<String, dynamic> data;

  /// The provider's echoed model id, when supplied. This is what the UI shows.
  final String? actualModelId;
}

/// OpenAI-compatible `/chat/completions` transport.
///
/// Authentication is added per request. Bodies (which contain image data) are
/// never logged by this class or by `RedactedLoggingInterceptor`.
class OpenAiCompatibleVisionOcrTransport implements VisionOcrTransport {
  const OpenAiCompatibleVisionOcrTransport({required this.client});

  final DioClient client;

  @override
  Future<VisionOcrTransportResponse> postChatCompletion({
    required String baseUrl,
    required Map<String, dynamic> body,
    required String apiKey,
    CancelToken? cancelToken,
  }) async {
    final request = RequestOptions(
      path: '/chat/completions',
      baseUrl: baseUrl,
      method: 'POST',
      data: body,
      headers: <String, dynamic>{
        'Content-Type': 'application/json',
        'Accept': 'application/json',
        'Authorization': 'Bearer $apiKey',
      },
      responseType: ResponseType.json,
      cancelToken: cancelToken,
    );
    try {
      final response = await client.dio.fetch<Map<String, dynamic>>(request);
      final data = response.data;
      if (data == null) {
        throw const FormatException('Empty response from vision provider.');
      }
      return VisionOcrTransportResponse(
        data: data,
        actualModelId: data['model'] as String?,
      );
    } on DioException catch (error) {
      throw client.mapDioException(error);
    }
  }
}
