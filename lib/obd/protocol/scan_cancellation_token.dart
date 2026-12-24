/// Uzun süren çoklu ECU veya adaptör yetenek taramalarını kilitlenmeden
/// anında iptal etmek için kullanılan hafif iptal belirteci.
class ScanCancelledException implements Exception {
  const ScanCancelledException([this.reason = 'Tarama kullanıcı tarafından iptal edildi.']);
  final String reason;

  @override
  String toString() => 'ScanCancelledException: $reason';
}

class ScanCancellationToken {
  bool _cancelled = false;
  final List<void Function()> _listeners = [];

  bool get isCancelled => _cancelled;

  void cancel() {
    if (_cancelled) return;
    _cancelled = true;
    for (final cb in List<void Function()>.from(_listeners)) {
      cb();
    }
    _listeners.clear();
  }

  void onCancel(void Function() listener) {
    if (_cancelled) {
      listener();
    } else {
      _listeners.add(listener);
    }
  }

  void throwIfCancelled() {
    if (_cancelled) {
      throw const ScanCancelledException();
    }
  }
}
