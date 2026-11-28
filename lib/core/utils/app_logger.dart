import 'dart:developer' as developer;

/// Application logger with automatic redaction of sensitive credentials and tokens.
class AppLogger {
  static final RegExp _sensitivePattern = RegExp(
    r'(authorization\s*[:=]\s*(?:bearer\s+)?[^\s,;]+|api[-_]?key\s*[:=]\s*[^\s,;]+|bearer\s+[a-zA-Z0-9_\-\.]+|\b(?:sk|key|token)[-_][a-zA-Z0-9_\-\.]{8,})',
    caseSensitive: false,
  );

  static void info(String message, {String tag = 'App'}) {
    developer.log(sanitize(message), name: tag, level: 800);
  }

  static void debug(String message, {String tag = 'App'}) {
    developer.log(sanitize(message), name: tag, level: 700);
  }

  static void warning(
    String message, {
    String tag = 'App',
    Object? error,
    StackTrace? stackTrace,
  }) {
    developer.log(
      sanitize(message),
      name: tag,
      level: 900,
      error: error,
      stackTrace: stackTrace,
    );
  }

  static void error(
    String message, {
    String tag = 'App',
    Object? error,
    StackTrace? stackTrace,
  }) {
    developer.log(
      sanitize(message),
      name: tag,
      level: 1000,
      error: error,
      stackTrace: stackTrace,
    );
  }

  /// Sanitizes messages by masking potential sensitive tokens or keys.
  static String sanitize(String input) {
    return input.replaceAllMapped(_sensitivePattern, (match) {
      final text = match.group(0)!;
      final lower = text.toLowerCase();
      if (lower.startsWith('authorization')) {
        return 'authorization: [REDACTED]';
      }
      if (lower.startsWith('api-key') ||
          lower.startsWith('api_key') ||
          lower.startsWith('apikey')) {
        final separator = text.contains('=') ? '=' : ': ';
        final keyPart = text.split(RegExp(r'[:=]')).first.trim();
        return '$keyPart$separator[REDACTED]';
      }
      if (lower.startsWith('bearer ')) {
        return 'Bearer [REDACTED]';
      }
      return '[REDACTED]';
    });
  }
}
