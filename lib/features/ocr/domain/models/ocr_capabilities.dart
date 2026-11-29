import 'package:flutter/foundation.dart';
import 'package:pdf_reader/core/errors/failures.dart';

/// On-device ML Kit recognition scripts modeled by the app.
enum OcrEngineScript { latin, devanagari }

/// User-facing OCR mode choices (OCR_DEVANAGARI_MULTISCRIPT_GUIDE §4).
enum OcrScriptMode { auto, latin, devanagari, enhancedCloud }

/// Single source of truth for what scripts can run on-device on each platform.
abstract final class OcrCapabilities {
  static Set<OcrEngineScript> onDevice({
    TargetPlatform? platformOverride,
    bool? isWebOverride,
  }) {
    final web = isWebOverride ?? kIsWeb;
    if (web) return const <OcrEngineScript>{};

    final platform = platformOverride ?? defaultTargetPlatform;
    if (platform == TargetPlatform.android) {
      return const <OcrEngineScript>{
        OcrEngineScript.latin,
        OcrEngineScript.devanagari,
      };
    }
    if (platform == TargetPlatform.iOS) {
      // google_mlkit_text_recognition 1.0.3 supports Latin only on iOS.
      return const <OcrEngineScript>{OcrEngineScript.latin};
    }
    return const <OcrEngineScript>{};
  }

  static bool supportsModeOnDevice(
    OcrScriptMode mode, {
    TargetPlatform? platformOverride,
    bool? isWebOverride,
  }) {
    final available = onDevice(
      platformOverride: platformOverride,
      isWebOverride: isWebOverride,
    );
    return switch (mode) {
      OcrScriptMode.latin => available.contains(OcrEngineScript.latin),
      OcrScriptMode.devanagari => available.contains(
        OcrEngineScript.devanagari,
      ),
      OcrScriptMode.auto => available.isNotEmpty,
      OcrScriptMode.enhancedCloud => false,
    };
  }
}

/// Failure thrown/returned when a requested on-device script model is absent
/// or unsupported on the current platform/build.
class OcrScriptUnavailable extends Failure implements Exception {
  final OcrEngineScript script;

  const OcrScriptUnavailable(super.message, {required this.script})
    : super(code: 'ocr_script_unavailable');

  @override
  List<Object?> get props => [...super.props, script];
}
