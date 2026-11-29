import 'dart:convert';

import 'package:shared_preferences/shared_preferences.dart';

import '../models/ai_provider_config.dart';

/// Stores only non-secret provider configuration. API keys stay in
/// [ISecureStorageService]; this repository never sees or persists them.
abstract interface class IAiProviderSettingsRepository {
  Future<AiProviderConfig?> getVisionProvider();
  Future<void> saveVisionProvider(AiProviderConfig config);
  Future<void> clearVisionProvider();
}

class AiProviderSettingsRepository implements IAiProviderSettingsRepository {
  static const String visionProviderKey = 'ai_vision_provider_config_v1';

  final SharedPreferences prefs;

  AiProviderSettingsRepository({required this.prefs});

  @override
  Future<AiProviderConfig?> getVisionProvider() async {
    final raw = prefs.getString(visionProviderKey);
    if (raw == null || raw.isEmpty) return null;
    try {
      final decoded = jsonDecode(raw);
      if (decoded is! Map) return null;
      return AiProviderConfig.fromJson(decoded.cast<Object?, Object?>());
    } catch (_) {
      return null;
    }
  }

  @override
  Future<void> saveVisionProvider(AiProviderConfig config) async {
    await prefs.setString(visionProviderKey, jsonEncode(config.toJson()));
  }

  @override
  Future<void> clearVisionProvider() async {
    await prefs.remove(visionProviderKey);
  }
}
