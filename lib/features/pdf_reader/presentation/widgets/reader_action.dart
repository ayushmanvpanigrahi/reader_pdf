import 'package:material_ui/material_ui.dart';

import '../cubit/pdf_reader_state.dart';

enum ReaderMenuGroup { reading, text, book }

final class ReaderAction {
  const ReaderAction({
    required this.id,
    required this.icon,
    required this.label,
    required this.onSelected,
    this.priority = 0,
    this.group = ReaderMenuGroup.reading,
    this.isActive = false,
    this.isEnabled = true,
    this.trailingText,
  });

  final String id;
  final IconData icon;
  final String label;
  final VoidCallback onSelected;
  final int priority;
  final ReaderMenuGroup group;
  final bool isActive;
  final bool isEnabled;
  final String? trailingText;
}

final class ReaderHeaderLayout {
  const ReaderHeaderLayout({
    required this.headerActions,
    required this.overflowActions,
    required this.allActions,
  });

  final List<ReaderAction> headerActions;
  final List<ReaderAction> overflowActions;
  final List<ReaderAction> allActions;
}

/// Computes which registered actions fit in the floating reader header pill
/// while keeping the back button, title minimum width, and hamburger slot
/// visible at all screen sizes (UI_03 §3.3).
ReaderHeaderLayout computeReaderHeaderLayout({
  required List<ReaderAction> actions,
  required double pillWidth,
}) {
  const backSlot = 48.0;
  const actionSlot = 48.0;
  const minTitle = 96.0;

  final inner = (pillWidth - 16).clamp(0.0, double.infinity);
  final slots = ((inner - backSlot - minTitle) / actionSlot).floor();
  final quick = (slots - 1).clamp(0, actions.length);

  final indexed = actions.indexed.toList()
    ..sort((a, b) {
      final byPriority = b.$2.priority.compareTo(a.$2.priority);
      return byPriority != 0 ? byPriority : a.$1.compareTo(b.$1);
    });

  final headerIds = indexed.take(quick).map((e) => e.$2.id).toSet();
  final headerActions = actions
      .where((action) => headerIds.contains(action.id))
      .toList(growable: false);
  final overflowActions = actions
      .where((action) => !headerIds.contains(action.id))
      .toList(growable: false);

  return ReaderHeaderLayout(
    headerActions: headerActions,
    overflowActions: overflowActions,
    allActions: List<ReaderAction>.unmodifiable(actions),
  );
}

String readingModeLabel(PdfReadingMode mode) => switch (mode) {
  PdfReadingMode.standard => 'Original',
  PdfReadingMode.sepia => 'Warm Sepia',
  PdfReadingMode.nightComfort => 'Night Comfort',
  PdfReadingMode.oledDark => 'E-Ink OLED',
};

/// Builds the registry of currently implemented reader actions.
List<ReaderAction> buildReaderActions({
  required PdfReadingMode readingMode,
  required Axis scrollDirection,
  required bool isBookmarked,
  required bool isOcrSupported,
  required bool isOcrAreaSelection,
  required VoidCallback onOpenTone,
  required VoidCallback onRunOcr,
  required VoidCallback onSelectOcrArea,
  required VoidCallback onToggleBookmark,
  required VoidCallback onToggleScrollDirection,
  required VoidCallback onToggleFullScreen,
}) {
  return <ReaderAction>[
    ReaderAction(
      id: 'tone',
      icon: Icons.tune,
      label: 'Reading Tone',
      priority: 30,
      group: ReaderMenuGroup.reading,
      trailingText: readingModeLabel(readingMode),
      onSelected: onOpenTone,
    ),
    ReaderAction(
      id: 'ocr',
      icon: Icons.document_scanner_outlined,
      label: isOcrSupported
          ? 'OCR This Page'
          : 'OCR This Page (Android/iOS only)',
      priority: 20,
      group: ReaderMenuGroup.text,
      isEnabled: isOcrSupported,
      onSelected: onRunOcr,
    ),
    ReaderAction(
      id: 'ocr_area',
      icon: isOcrAreaSelection ? Icons.close : Icons.crop_free,
      label: isOcrAreaSelection
          ? 'Cancel area selection'
          : 'Select area for OCR',
      priority: 19,
      group: ReaderMenuGroup.text,
      isEnabled: isOcrSupported,
      isActive: isOcrAreaSelection,
      onSelected: onSelectOcrArea,
    ),
    ReaderAction(
      id: 'bookmark',
      icon: isBookmarked ? Icons.bookmark : Icons.bookmark_border,
      label: isBookmarked ? 'Remove bookmark' : 'Bookmark this page',
      priority: 10,
      group: ReaderMenuGroup.book,
      isActive: isBookmarked,
      onSelected: onToggleBookmark,
    ),
    ReaderAction(
      id: 'scroll_mode',
      icon: scrollDirection == Axis.vertical
          ? Icons.swap_vert
          : Icons.swap_horiz,
      label: 'Scroll direction',
      priority: 5,
      group: ReaderMenuGroup.reading,
      trailingText: scrollDirection == Axis.vertical
          ? 'Vertical'
          : 'Horizontal',
      onSelected: onToggleScrollDirection,
    ),
    ReaderAction(
      id: 'fullscreen',
      icon: Icons.fullscreen,
      label: 'Hide controls',
      priority: 1,
      group: ReaderMenuGroup.reading,
      onSelected: onToggleFullScreen,
    ),
  ];
}
