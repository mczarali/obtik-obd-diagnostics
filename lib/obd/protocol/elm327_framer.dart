import 'dart:convert';

/// ELM327 yanıt durum sınıflandırması.
enum ElmFrameStatus {
  ok('Başarılı'),
  noData('Veri Yok (NO DATA)'),
  stopped('İletişim Durduruldu'),
  busInitError('Veri Yolu Başlatma Hatası'),
  canError('CAN İletişim Hatası'),
  bufferFull('Adaptör Tamponu Dolu'),
  unableToConnect('Araca Bağlanılamadı'),
  unknownCommand('Desteklenmeyen Adaptör Komutu');

  const ElmFrameStatus(this.labelTurkish);
  final String labelTurkish;
}

/// '>' istemi ile ayrılmış tek bir ELM327 yanıt çerçevesi.
class ElmFrame {
  const ElmFrame({
    required this.rawText,
    required this.lines,
    required this.status,
  });

  final String rawText;
  final List<String> lines;
  final ElmFrameStatus status;

  bool get isSuccess => status == ElmFrameStatus.ok;
}

/// Parçalanmış Bluetooth/BLE/Wi-Fi bayt akışını '>' istemine göre tam ELM327 çerçevelerine ayırır.
class Elm327Framer {
  final StringBuffer _buffer = StringBuffer();

  /// Gelen ham baytları ekler ve tamamlanan tüm çerçeveleri döndürür.
  List<ElmFrame> feed(List<int> bytes, {String? lastSentCommand}) {
    final decoded = ascii.decode(bytes, allowInvalid: true);
    _buffer.write(decoded);

    final content = _buffer.toString();
    final frames = <ElmFrame>[];
    var startIndex = 0;

    while (true) {
      final promptIdx = content.indexOf('>', startIndex);
      if (promptIdx < 0) break;
      final segment = content.substring(startIndex, promptIdx);
      frames.add(_parseSegment(segment, lastSentCommand: lastSentCommand));
      startIndex = promptIdx + 1;
    }

    if (startIndex > 0) {
      final remaining = content.substring(startIndex);
      _buffer
        ..clear()
        ..write(remaining);
    }

    return frames;
  }

  void reset() => _buffer.clear();

  ElmFrame _parseSegment(String segment, {String? lastSentCommand}) {
    final normalizedCmd =
        lastSentCommand?.replaceAll(' ', '').trim().toUpperCase();
    final rawLines = segment
        .replaceAll('\r\n', '\n')
        .replaceAll('\r', '\n')
        .split('\n')
        .map((e) => e.trim())
        .where((e) => e.isNotEmpty)
        .toList();

    final cleanLines = <String>[];
    var status = ElmFrameStatus.ok;

    for (final line in rawLines) {
      final upper = line.toUpperCase();
      final compact = upper.replaceAll(' ', '');

      // Yankılanan komutu (echo) ve arama ilerleme satırlarını ayıkla
      if (normalizedCmd != null &&
          normalizedCmd.isNotEmpty &&
          compact == normalizedCmd) {
        continue;
      }
      if (upper == 'SEARCHING...' || upper.startsWith('SEARCHING')) {
        continue;
      }

      if (upper.contains('UNABLE TO CONNECT')) {
        status = ElmFrameStatus.unableToConnect;
      } else if (upper.contains('BUS INIT') && upper.contains('ERROR')) {
        status = ElmFrameStatus.busInitError;
      } else if (upper.contains('CAN ERROR') || upper.contains('FB ERROR')) {
        status = ElmFrameStatus.canError;
      } else if (upper.contains('BUFFER FULL')) {
        status = ElmFrameStatus.bufferFull;
      } else if (upper == 'NO DATA') {
        status = ElmFrameStatus.noData;
      } else if (upper == 'STOPPED') {
        status = ElmFrameStatus.stopped;
      } else if (upper == '?') {
        status = ElmFrameStatus.unknownCommand;
      } else {
        cleanLines.add(line);
      }
    }

    return ElmFrame(
      rawText: segment.trim(),
      lines: cleanLines,
      status: status,
    );
  }
}
