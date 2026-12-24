import 'dart:collection';

/// Günlük kayıt önem derecesi.
enum LogLevel { bilgi, uyari, hata, protokol }

/// Tek bir günlük kaydı.
class DiagnosticLogEntry {
  const DiagnosticLogEntry({
    required this.timestamp,
    required this.level,
    required this.source,
    required this.message,
  });

  final DateTime timestamp;
  final LogLevel level;
  final String source;
  final String message;

  String formatLine() {
    final hh = timestamp.hour.toString().padLeft(2, '0');
    final mm = timestamp.minute.toString().padLeft(2, '0');
    final ss = timestamp.second.toString().padLeft(2, '0');
    final tag = level.name.toUpperCase();
    return '[$hh:$mm:$ss][$tag][$source] $message';
  }
}

/// API anahtarı gibi hassas verileri otomatik maskeleyen halka tampon günlükleyicisi.
class DiagnosticLogger {
  DiagnosticLogger({this.maxEntries = 300});

  final int maxEntries;
  final ListQueue<DiagnosticLogEntry> _entries =
      ListQueue<DiagnosticLogEntry>();

  static final RegExp _aqKeyPattern = RegExp(r'AQ\.[A-Za-z0-9_\-]{12,}');
  static final RegExp _googleKeyPattern = RegExp(r'AIza[A-Za-z0-9_\-]{16,}');
  static final RegExp _bearerPattern = RegExp(
    r'Bearer\s+[A-Za-z0-9._\-]{12,}',
    caseSensitive: false,
  );

  List<DiagnosticLogEntry> get entries => List.unmodifiable(_entries);

  /// Hassas anahtar veya gizli belirteçleri geri döndürülemez biçimde maskeler.
  static String redactSecrets(String raw) {
    var result = raw.replaceAll(_aqKeyPattern, 'AQ.[GİZLİ]');
    result = result.replaceAll(_googleKeyPattern, 'AIza[GİZLİ]');
    result = result.replaceAll(_bearerPattern, 'Bearer [GİZLİ]');
    return result;
  }

  void log(LogLevel level, String source, String message) {
    if (_entries.length >= maxEntries) {
      _entries.removeFirst();
    }
    _entries.addLast(
      DiagnosticLogEntry(
        timestamp: DateTime.now(),
        level: level,
        source: source,
        message: redactSecrets(message),
      ),
    );
  }

  void info(String source, String message) =>
      log(LogLevel.bilgi, source, message);
  void warn(String source, String message) =>
      log(LogLevel.uyari, source, message);
  void error(String source, String message) =>
      log(LogLevel.hata, source, message);
  void protocol(String source, String message) =>
      log(LogLevel.protokol, source, message);

  void clear() => _entries.clear();
}
