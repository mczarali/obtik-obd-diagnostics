/// Tek bir ECU'dan ayrıştırılmış tam OBD-II / UDS / KWP2000 yanıt yükü.
class EcuPayload {
  const EcuPayload({
    required this.ecuAddress,
    required this.bytes,
  });

  final String ecuAddress;
  final List<int> bytes;
}

/// ATH1 (başlıklı) veya ATH0 (başlıksız) ELM327 satırlarını ECU adresine göre
/// gruplayıp ISO 15765-2 CAN / CAN FD tek ve çoklu çerçevelerini (4095+ 32-bit
/// FF kaçışı, CAN FD SF kaçışı, PSA 6xx 11-bit başlıkları, sırasız CF) ve
/// klasik ISO 9141 / KWP2000 çerçevelerini birleştirir.
class IsoTpReassembler {
  // Standart 7xx (7E8..7EF) ve OEM/PSA 5xx/6xx (652, 688, 68D vb.) 11-bit CAN başlıkları
  // ile 29-bit ISO 15765-2 fiziksel CAN başlıkları (18DAF110, 18DAF128 vb.)
  static final RegExp _can11HeaderRegex = RegExp(r'^[0-7][0-9A-F]{2}$');
  static final RegExp _can29HeaderRegex = RegExp(r'^18DA[0-9A-F]{4}$');

  /// ELM327 çerçeve satırlarını ECU bazında ham veri baytlarına dönüştürür.
  static List<EcuPayload> reassemble(List<String> lines) {
    final groupedCan = <String, _CanMultiFrameBuilder>{};
    final legacyResults = <EcuPayload>[];

    for (final rawLine in lines) {
      final tokens = _tokenizeHex(rawLine);
      if (tokens.isEmpty) continue;

      final first = tokens.first;
      // 11-bit CAN başlığı (ör. 7E8 04 41 0C 1A F8 veya PSA 652 10 0B 59 02...)
      // veya 29-bit CAN başlığı (18DAF110 ...)
      if ((_can11HeaderRegex.hasMatch(first) && tokens.length >= 2) ||
          (_can29HeaderRegex.hasMatch(first) && tokens.length >= 2)) {
        final ecuAddress = first;
        final dataHex =
            tokens.skip(1).map((t) => int.parse(t, radix: 16)).toList();
        if (dataHex.isEmpty) continue;

        final builder = groupedCan.putIfAbsent(
          ecuAddress,
          () => _CanMultiFrameBuilder(ecuAddress),
        );
        builder.addCanFrame(dataHex);
        continue;
      }

      // Başlıksız veya tek satırlı sıkışık hex yanıt (ör. 410C1AF8 veya 486B10410C1AF8CS)
      final compactHex = rawLine.replaceAll(' ', '').toUpperCase();
      if (_isPureHex(compactHex) && compactHex.length >= 4) {
        final allBytes = _hexStringToBytes(compactHex);
        // ISO 9141 / KWP2000 başlık kontrolü: 48 6B <ECU> <Mode+40> ... <CS>
        if (allBytes.length >= 6 &&
            ((allBytes[0] == 0x48 && allBytes[1] == 0x6B) ||
                (allBytes[0] == 0x80 || (allBytes[0] & 0xC0) == 0x80))) {
          final ecuAddr =
              allBytes[2].toRadixString(16).padLeft(2, '0').toUpperCase();
          // Başlık (3 bayt) ve son sağlama toplamı (1 bayt) düşülür.
          final payload = allBytes.sublist(3, allBytes.length - 1);
          legacyResults.add(EcuPayload(ecuAddress: ecuAddr, bytes: payload));
        } else {
          // Başlıksız ham OBD/UDS yanıtı (ATH0)
          legacyResults.add(EcuPayload(ecuAddress: '7E8', bytes: allBytes));
        }
      }
    }

    final results = <EcuPayload>[];
    for (final builder in groupedCan.values) {
      results.addAll(builder.build());
    }
    results.addAll(legacyResults);
    return results;
  }

  static List<String> _tokenizeHex(String line) {
    final trimmed = line.trim().toUpperCase();
    if (trimmed.contains(' ')) {
      final parts = trimmed.split(RegExp(r'\s+'));
      if (parts.every((p) => _isPureHex(p))) return parts;
      return const [];
    }
    // Boşluksuz ATS0 CAN çerçevesi (ör. 7E804410C1AF8 veya PSA 652100B5902FF...)
    if (_isPureHex(trimmed)) {
      // ISO 9141 / KWP2000 (486B... veya 8x...) çift uzunluklu satırları CAN 11-bit sanma!
      if (trimmed.length.isEven &&
          (trimmed.startsWith('486B') ||
              (trimmed.length >= 12 &&
                  (int.parse(trimmed.substring(0, 2), radix: 16) & 0xC0) ==
                      0x80))) {
        return [trimmed];
      }
      if (trimmed.length >= 5 &&
          trimmed.length.isOdd &&
          _can11HeaderRegex.hasMatch(trimmed.substring(0, 3))) {
        final header = trimmed.substring(0, 3);
        final rest = trimmed.substring(3);
        if (rest.length.isEven) {
          return [header, ..._splitTwoChars(rest)];
        }
      }
      if (trimmed.length >= 10 &&
          _can29HeaderRegex.hasMatch(trimmed.substring(0, 8))) {
        final header = trimmed.substring(0, 8);
        final rest = trimmed.substring(8);
        if (rest.length.isEven) {
          return [header, ..._splitTwoChars(rest)];
        }
      }
      return [trimmed];
    }
    return const [];
  }

  static List<String> _splitTwoChars(String hex) {
    final result = <String>[];
    for (var i = 0; i + 1 < hex.length; i += 2) {
      result.add(hex.substring(i, i + 2));
    }
    return result;
  }

  static List<int> _hexStringToBytes(String hex) {
    final bytes = <int>[];
    for (var i = 0; i + 1 < hex.length; i += 2) {
      bytes.add(int.parse(hex.substring(i, i + 2), radix: 16));
    }
    return bytes;
  }

  static bool _isPureHex(String value) {
    if (value.isEmpty) return false;
    for (var i = 0; i < value.length; i++) {
      final c = value.codeUnitAt(i);
      final isNum = c >= 48 && c <= 57;
      final isUpperHex = c >= 65 && c <= 70;
      if (!isNum && !isUpperHex) return false;
    }
    return true;
  }
}

class _CanMultiFrameBuilder {
  _CanMultiFrameBuilder(this.ecuAddress);

  final String ecuAddress;
  final List<EcuPayload> _completed = <EcuPayload>[];
  List<int>? _multiBuffer;
  int _expectedLength = 0;
  int _expectedSeq = 1;
  final Map<int, List<int>> _outOfOrderBuffer = <int, List<int>>{};
  final List<List<int>> _consecutiveFrames = <List<int>>[];

  void addCanFrame(List<int> frameBytes) {
    final pci = frameBytes[0];
    final frameType = (pci & 0xF0) >> 4;

    if (frameType == 0) {
      // Single Frame: Klasik 0x0L (L=1..7) veya CAN FD kaçışı 0x00 <LEN> (L=8..62)
      final lowLen = pci & 0x0F;
      if (lowLen == 0 && frameBytes.length >= 2) {
        final fdLen = frameBytes[1];
        final end = (2 + fdLen).clamp(2, frameBytes.length);
        _completed.add(
          EcuPayload(ecuAddress: ecuAddress, bytes: frameBytes.sublist(2, end)),
        );
      } else {
        final end = (1 + lowLen).clamp(1, frameBytes.length);
        _completed.add(
          EcuPayload(ecuAddress: ecuAddress, bytes: frameBytes.sublist(1, end)),
        );
      }
    } else if (frameType == 1) {
      // First Frame: 12-bit (0x1L LL) veya 32-bit kaçış (0x10 0x00 L3 L2 L1 L0, >4095B)
      _flushMultiIfActive();
      if (frameBytes.length < 3) return;
      final len12 = ((pci & 0x0F) << 8) | frameBytes[1];
      if (len12 == 0 && frameBytes.length >= 6) {
        _expectedLength = (frameBytes[2] << 24) |
            (frameBytes[3] << 16) |
            (frameBytes[4] << 8) |
            frameBytes[5];
        _multiBuffer = List<int>.from(frameBytes.sublist(6));
      } else {
        _expectedLength = len12;
        _multiBuffer = List<int>.from(frameBytes.sublist(2));
      }
      _expectedSeq = 1;
      _outOfOrderBuffer.clear();
      _consecutiveFrames.clear();
    } else if (frameType == 2 && _multiBuffer != null) {
      // Consecutive Frame (0x2N ...) — sıra numarası doğrulama ve yeniden sıralama
      final seq = pci & 0x0F;
      final chunk = frameBytes.sublist(1);
      final targetSeq = _expectedSeq & 0x0F;
      if (seq == targetSeq) {
        _consecutiveFrames.add(chunk);
        _expectedSeq++;
        while (_outOfOrderBuffer.containsKey(_expectedSeq & 0x0F)) {
          _consecutiveFrames.add(_outOfOrderBuffer.remove(_expectedSeq & 0x0F)!);
          _expectedSeq++;
        }
      } else {
        _outOfOrderBuffer.putIfAbsent(seq, () => chunk);
      }
    }
    // frameType == 3 (Flow Control) çerçeveleri göz ardı edilir.
  }

  void _flushMultiIfActive() {
    if (_multiBuffer == null) return;
    final assembled = List<int>.from(_multiBuffer!);
    for (final chunk in _consecutiveFrames) {
      assembled.addAll(chunk);
    }
    // ISO-TP expectedLength ile PSA 0x00/0x55/0xAA/0xFF çerçeve sonu dolguları kesilir.
    final clamped = _expectedLength > 0 && _expectedLength <= assembled.length
        ? assembled.sublist(0, _expectedLength)
        : assembled;
    _completed.add(EcuPayload(ecuAddress: ecuAddress, bytes: clamped));
    _multiBuffer = null;
    _expectedLength = 0;
    _expectedSeq = 1;
    _outOfOrderBuffer.clear();
    _consecutiveFrames.clear();
  }

  List<EcuPayload> build() {
    _flushMultiIfActive();
    return _completed;
  }
}
