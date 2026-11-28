import 'dart:async';

import 'package:flutter/semantics.dart';
import 'package:material_ui/material_ui.dart';

import '../app_tokens.dart';

/// Round copy button that shows inline check feedback inside the sheet
/// instead of a SnackBar (UI_03 §6.5).
class InlineCopyButton extends StatefulWidget {
  const InlineCopyButton({
    super.key,
    required this.enabled,
    required this.onCopy,
    this.size = 56,
    this.tooltip = 'Copy passage',
    this.disabledTooltip = 'Nothing to copy',
    this.onError,
  });

  final bool enabled;
  final Future<void> Function() onCopy;
  final double size;
  final String tooltip;
  final String disabledTooltip;
  final ValueChanged<Object>? onError;

  @override
  State<InlineCopyButton> createState() => _InlineCopyButtonState();
}

class _InlineCopyButtonState extends State<InlineCopyButton> {
  bool _copied = false;
  Timer? _resetTimer;

  @override
  void dispose() {
    _resetTimer?.cancel();
    super.dispose();
  }

  Future<void> _handlePressed() async {
    if (!widget.enabled) return;
    try {
      await widget.onCopy();
      if (!mounted) return;
      _resetTimer?.cancel();
      setState(() => _copied = true);
      final view = View.maybeOf(context);
      if (view != null) {
        SemanticsService.sendAnnouncement(view, 'Copied', TextDirection.ltr);
      }
      _resetTimer = Timer(const Duration(milliseconds: 1500), () {
        if (mounted) {
          setState(() => _copied = false);
        }
      });
    } catch (error) {
      if (!mounted) return;
      widget.onError?.call(error);
    }
  }

  @override
  Widget build(BuildContext context) {
    final colors = Theme.of(context).colorScheme;
    final tooltipText = widget.enabled
        ? (_copied ? 'Copied' : widget.tooltip)
        : widget.disabledTooltip;

    return Semantics(
      button: true,
      enabled: widget.enabled,
      label: tooltipText,
      child: Tooltip(
        message: tooltipText,
        child: Material(
          color: colors.surfaceContainerHigh,
          shape: CircleBorder(
            side: BorderSide(
              color: _copied
                  ? colors.primary
                  : colors.outlineVariant.withValues(alpha: 0.4),
            ),
          ),
          clipBehavior: Clip.antiAlias,
          child: InkWell(
            onTap: widget.enabled ? _handlePressed : null,
            child: SizedBox(
              width: widget.size,
              height: widget.size,
              child: Icon(
                _copied ? Icons.check : Icons.content_copy_outlined,
                size: ControlSize.iconMd,
                color: !widget.enabled
                    ? colors.onSurface.withValues(alpha: 0.38)
                    : (_copied ? colors.primary : colors.onSurface),
              ),
            ),
          ),
        ),
      ),
    );
  }
}
