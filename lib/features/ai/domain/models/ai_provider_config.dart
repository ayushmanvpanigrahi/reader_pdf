import 'package:equatable/equatable.dart';

/// Wire format used by a provider. This is app-owned and independent of any
/// vendor SDK so P3 can add more adapters without touching features.
enum AiAdapterType { openAiCompatible }

/// How a capability was learned. Never infer vision support from model names.
enum AiCapabilityCertainty {
  verifiedMetadata,
  verifiedDocs,
  userConfigured,
  unknown,
}

/// Non-secret configuration for one AI provider.
///
/// API keys are stored separately in [ISecureStorageService] and deliberately
/// never appear in this model, logs, or JSON persistence.
class AiProviderConfig extends Equatable {
  const AiProviderConfig({
    required this.id,
    required this.displayName,
    required this.baseUrl,
    required this.adapterType,
    required this.preferredVisionModelId,
    this.visionEnabled = false,
    this.visionCertainty = AiCapabilityCertainty.unknown,
  });

  final String id;
  final String displayName;
  final String baseUrl;
  final AiAdapterType adapterType;

  /// The model OCR requests will use. Empty means no vision provider is ready.
  final String preferredVisionModelId;
  final bool visionEnabled;
  final AiCapabilityCertainty visionCertainty;

  String get normalizedBaseUrl => baseUrl.trim().replaceAll(RegExp(r'/+$'), '');

  bool get isVisionReady =>
      visionEnabled && preferredVisionModelId.trim().isNotEmpty;

  /// Returns null when valid, otherwise a user-facing validation message.
  static String? validateBaseUrl(String input) {
    final value = input.trim();
    if (value.isEmpty) return 'Enter the provider base URL.';
    final uri = Uri.tryParse(value);
    if (uri == null || !uri.hasScheme || uri.host.isEmpty) {
      return 'Enter a full URL, for example https://api.example.com/v1.';
    }
    final isLocalhost =
        uri.host == 'localhost' || uri.host == '127.0.0.1' || uri.host == '::1';
    if (uri.scheme != 'https' && !(uri.scheme == 'http' && isLocalhost)) {
      return 'Use HTTPS. HTTP is only allowed for localhost development.';
    }
    return null;
  }

  static AiProviderConfig? fromJson(Map<Object?, Object?> json) {
    final id = json['id'] as String?;
    final baseUrl = json['baseUrl'] as String?;
    final adapterName = json['adapterType'] as String?;
    if (id == null || id.isEmpty || baseUrl == null || baseUrl.isEmpty) {
      return null;
    }
    final adapter = AiAdapterType.values.firstWhere(
      (value) => value.name == adapterName,
      orElse: () => AiAdapterType.openAiCompatible,
    );
    final certainty = AiCapabilityCertainty.values.firstWhere(
      (value) => value.name == json['visionCertainty'],
      orElse: () => AiCapabilityCertainty.unknown,
    );
    return AiProviderConfig(
      id: id,
      displayName: (json['displayName'] as String?) ?? id,
      baseUrl: baseUrl,
      adapterType: adapter,
      preferredVisionModelId: (json['preferredVisionModelId'] as String?) ?? '',
      visionEnabled: json['visionEnabled'] as bool? ?? false,
      visionCertainty: certainty,
    );
  }

  Map<String, dynamic> toJson() => <String, dynamic>{
    'id': id,
    'displayName': displayName,
    'baseUrl': baseUrl,
    'adapterType': adapterType.name,
    'preferredVisionModelId': preferredVisionModelId,
    'visionEnabled': visionEnabled,
    'visionCertainty': visionCertainty.name,
  };

  AiProviderConfig copyWith({
    String? id,
    String? displayName,
    String? baseUrl,
    AiAdapterType? adapterType,
    String? preferredVisionModelId,
    bool? visionEnabled,
    AiCapabilityCertainty? visionCertainty,
  }) {
    return AiProviderConfig(
      id: id ?? this.id,
      displayName: displayName ?? this.displayName,
      baseUrl: baseUrl ?? this.baseUrl,
      adapterType: adapterType ?? this.adapterType,
      preferredVisionModelId:
          preferredVisionModelId ?? this.preferredVisionModelId,
      visionEnabled: visionEnabled ?? this.visionEnabled,
      visionCertainty: visionCertainty ?? this.visionCertainty,
    );
  }

  @override
  List<Object?> get props => [
    id,
    displayName,
    baseUrl,
    adapterType,
    preferredVisionModelId,
    visionEnabled,
    visionCertainty,
  ];
}
