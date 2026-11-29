import 'dart:typed_data';

import 'package:material_ui/material_ui.dart';

import '../../../../core/design_system/design_system.dart';

typedef EnhancedOcrConsentChoice = ({bool send, bool remember});

/// Shows the exact PNG bytes that will leave the device (OCR-6 §9).
Future<EnhancedOcrConsentChoice?> showEnhancedOcrConsentDialog({
  required BuildContext context,
  required String providerName,
  required String modelId,
  required Uint8List previewPng,
  required bool isRegion,
}) {
  return showFolioDialog<EnhancedOcrConsentChoice>(
    context: context,
    semanticLabel: 'Enhanced OCR consent',
    title: const Text('Send image for OCR?'),
    content: SingleChildScrollView(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        mainAxisSize: MainAxisSize.min,
        children: [
          ClipRRect(
            borderRadius: BorderRadius.circular(Radii.md),
            child: Container(
              color: Theme.of(context).colorScheme.surfaceContainerLowest,
              constraints: const BoxConstraints(maxHeight: 180),
              child: Image.memory(
                previewPng,
                fit: BoxFit.contain,
                semanticLabel: 'Exact image that will be sent',
              ),
            ),
          ),
          const SizedBox(height: Space.md),
          Text(
            'This ${isRegion ? 'selected area' : 'page'} will be sent to '
            '$providerName using $modelId for transcription. Do not use this '
            'for confidential text unless you trust that provider.',
            style: AppText.bodySm,
          ),
          const SizedBox(height: Space.sm),
          Text(
            'AI-transcribed text may contain errors. Review it before copying '
            'or explaining it.',
            style: AppText.labelSm.copyWith(
              color: Theme.of(context).colorScheme.onSurfaceVariant,
            ),
          ),
        ],
      ),
    ),
    actions: <Widget>[
      TextButton(
        onPressed: () => Navigator.of(context).pop(),
        child: const Text('Cancel'),
      ),
      TextButton(
        onPressed: () =>
            Navigator.of(context).pop(const (send: true, remember: false)),
        child: const Text('Send once'),
      ),
      FilledButton(
        onPressed: () =>
            Navigator.of(context).pop(const (send: true, remember: true)),
        child: const Text('Always for this provider'),
      ),
    ],
  );
}
