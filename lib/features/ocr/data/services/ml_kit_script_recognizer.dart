import 'package:flutter/services.dart';
import 'package:google_mlkit_text_recognition/google_mlkit_text_recognition.dart';

import '../../domain/models/ocr_capabilities.dart';
import '../../domain/models/ocr_page_result.dart';

/// Injectable script recognizer wrapper for testability and lazy native init.
abstract interface class ScriptTextRecognizer {
  OcrEngineScript get script;

  Future<List<OcrLine>> recognize(InputImage image);

  Future<void> close();
}

/// Lazy ML Kit [TextRecognizer] wrapper for a single [OcrEngineScript].
final class MlKitScriptRecognizer implements ScriptTextRecognizer {
  MlKitScriptRecognizer(this.script);

  @override
  final OcrEngineScript script;

  TextRecognizer? _recognizer;

  TextRecognizer get _client => _recognizer ??= TextRecognizer(
    script: switch (script) {
      OcrEngineScript.latin => TextRecognitionScript.latin,
      OcrEngineScript.devanagari => TextRecognitionScript.devanagiri,
    },
  );

  @override
  Future<List<OcrLine>> recognize(InputImage image) async {
    try {
      final result = await _client.processImage(image);
      return <OcrLine>[
        for (final block in result.blocks)
          for (final line in block.lines)
            OcrLine(
              text: line.text,
              box: line.boundingBox,
              script: script,
              languages: block.recognizedLanguages
                  .where((lang) => lang.trim().isNotEmpty && lang != 'und')
                  .toList(growable: false),
              confidence: line.confidence,
            ),
      ];
    } on PlatformException catch (error) {
      throw OcrScriptUnavailable(
        'The ${script.name} text model is not available in this build (${error.code}).',
        script: script,
      );
    }
  }

  @override
  Future<void> close() async {
    final instance = _recognizer;
    _recognizer = null;
    if (instance != null) {
      await instance.close();
    }
  }
}
