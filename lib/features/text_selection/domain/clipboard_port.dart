import 'package:flutter/services.dart';

/// App-owned clipboard abstraction so tests can assert exact copied text
/// without touching platform channels (UI_03 §6.5).
abstract interface class ClipboardPort {
  Future<void> setText(String text);
}

final class SystemClipboardPort implements ClipboardPort {
  const SystemClipboardPort();

  @override
  Future<void> setText(String text) {
    return Clipboard.setData(ClipboardData(text: text));
  }
}
