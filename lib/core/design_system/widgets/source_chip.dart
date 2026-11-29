import 'package:material_ui/material_ui.dart';

import '../../../features/ocr/domain/models/ocr_capabilities.dart';
import '../app_text.dart';
import '../app_tokens.dart';

/// Pill badge identifying whether text came from native PDF text or OCR.
class SourceChip extends StatelessWidget {
  const SourceChip({
    super.key,
    required this.isOcr,
    this.ocrMode,
    this.detectedLanguages = const <String>{},
    this.isRegion = false,
    this.providerId,
    this.modelId,
  });

  final bool isOcr;
  final OcrScriptMode? ocrMode;
  final Set<String> detectedLanguages;
  final bool isRegion;
  final String? providerId;
  final String? modelId;

  String _label() {
    if (!isOcr) return 'PDF text';
    final mode = switch (ocrMode) {
      OcrScriptMode.auto => 'ML Kit · Latin + Devanagari',
      OcrScriptMode.devanagari => 'ML Kit · Devanagari',
      OcrScriptMode.latin => 'ML Kit · Latin',
      OcrScriptMode.enhancedCloud =>
        'Enhanced OCR · ${modelId ?? providerId ?? 'model'}',
      null => 'ML Kit OCR',
    };
    return isRegion ? '$mode · Area' : mode;
  }

  @override
  Widget build(BuildContext context) {
    final colors = Theme.of(context).colorScheme;
    final foreground = isOcr ? colors.tertiary : colors.secondary;
    final background = foreground.withValues(alpha: 0.16);

    final languages = detectedLanguages.where((item) => item.trim().isNotEmpty);
    final label = _label();
    final text = languages.isEmpty ? label : '$label · ${languages.join(', ')}';

    return Container(
      padding: const EdgeInsets.symmetric(horizontal: Space.sm, vertical: 3),
      decoration: BoxDecoration(
        color: background,
        borderRadius: BorderRadius.circular(Radii.sm),
      ),
      child: Text(
        text,
        style: AppText.labelSm.copyWith(
          color: foreground,
          fontWeight: FontWeight.w700,
        ),
        maxLines: 1,
        overflow: TextOverflow.ellipsis,
      ),
    );
  }
}
