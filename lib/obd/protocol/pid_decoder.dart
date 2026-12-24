import 'dart:convert';

import '../models/pid_definition.dart';
import '../models/pid_reading.dart';
import 'iso_tp_reassembler.dart';

/// Standart SAE J1979 OBD-II PID kataloğu ve çözümleyicisi.
class PidDecoder {
  static const Map<String, PidDefinition> standardPids = {
    '0103': PidDefinition(
      mode: 0x01,
      pidHex: '03',
      nameTurkish: 'Yakıt Sistemi Döngü Durumu',
      unit: '',
      minBytes: 1,
      formula: 'A',
      minRange: 0,
      maxRange: 16,
      decimals: 0,
    ),
    '0104': PidDefinition(
      mode: 0x01,
      pidHex: '04',
      nameTurkish: 'Hesaplanan Motor Yükü',
      unit: '%',
      minBytes: 1,
      formula: 'A * 100 / 255',
      minRange: 0,
      maxRange: 100,
    ),
    '0105': PidDefinition(
      mode: 0x01,
      pidHex: '05',
      nameTurkish: 'Motor Suyu Sıcaklığı',
      unit: '°C',
      minBytes: 1,
      formula: 'A - 40',
      minRange: -40,
      maxRange: 130,
      decimals: 0,
    ),
    '0106': PidDefinition(
      mode: 0x01,
      pidHex: '06',
      nameTurkish: 'Kısa Süreli Yakıt Düzeltmesi (STFT)',
      unit: '%',
      minBytes: 1,
      formula: '(A - 128) * 100 / 128',
      minRange: -25,
      maxRange: 25,
    ),
    '0107': PidDefinition(
      mode: 0x01,
      pidHex: '07',
      nameTurkish: 'Uzun Süreli Yakıt Düzeltmesi (LTFT)',
      unit: '%',
      minBytes: 1,
      formula: '(A - 128) * 100 / 128',
      minRange: -25,
      maxRange: 25,
    ),
    '010A': PidDefinition(
      mode: 0x01,
      pidHex: '0A',
      nameTurkish: 'Yakıt Basıncı',
      unit: 'kPa',
      minBytes: 1,
      formula: 'A * 3',
      minRange: 0,
      maxRange: 765,
      decimals: 0,
    ),
    '010B': PidDefinition(
      mode: 0x01,
      pidHex: '0B',
      nameTurkish: 'Emme Manifoldu Basıncı (MAP)',
      unit: 'kPa',
      minBytes: 1,
      formula: 'A',
      minRange: 10,
      maxRange: 255,
      decimals: 0,
    ),
    '010C': PidDefinition(
      mode: 0x01,
      pidHex: '0C',
      nameTurkish: 'Motor Devri',
      unit: 'RPM',
      minBytes: 2,
      formula: '(A * 256 + B) / 4',
      minRange: 0,
      maxRange: 8000,
      decimals: 0,
    ),
    '010D': PidDefinition(
      mode: 0x01,
      pidHex: '0D',
      nameTurkish: 'Araç Hızı',
      unit: 'km/saat',
      minBytes: 1,
      formula: 'A',
      minRange: 0,
      maxRange: 260,
      decimals: 0,
    ),
    '010E': PidDefinition(
      mode: 0x01,
      pidHex: '0E',
      nameTurkish: 'Ateşleme Avansı',
      unit: '°',
      minBytes: 1,
      formula: 'A / 2 - 64',
      minRange: -64,
      maxRange: 64,
    ),
    '010F': PidDefinition(
      mode: 0x01,
      pidHex: '0F',
      nameTurkish: 'Emme Havası Sıcaklığı',
      unit: '°C',
      minBytes: 1,
      formula: 'A - 40',
      minRange: -40,
      maxRange: 90,
      decimals: 0,
    ),
    '0110': PidDefinition(
      mode: 0x01,
      pidHex: '10',
      nameTurkish: 'MAF Sensörü (Hava Akış Sensörü)',
      unit: 'g/s',
      minBytes: 2,
      formula: '(A * 256 + B) / 100',
      minRange: 0,
      maxRange: 300,
      decimals: 2,
    ),
    '0111': PidDefinition(
      mode: 0x01,
      pidHex: '11',
      nameTurkish: 'Gaz Kelebeği Açıklığı',
      unit: '%',
      minBytes: 1,
      formula: 'A * 100 / 255',
      minRange: 0,
      maxRange: 100,
    ),
    '0114': PidDefinition(
      mode: 0x01,
      pidHex: '14',
      nameTurkish: 'Oksijen Sensörü (Banka 1, Sensör 1)',
      unit: 'V',
      minBytes: 2,
      formula: 'A / 200',
      minRange: 0,
      maxRange: 1.275,
      decimals: 3,
    ),
    '011F': PidDefinition(
      mode: 0x01,
      pidHex: '1F',
      nameTurkish: 'Motor Çalışma Süresi',
      unit: 'sn',
      minBytes: 2,
      formula: 'A * 256 + B',
      minRange: 0,
      maxRange: 65535,
      decimals: 0,
    ),
    '0121': PidDefinition(
      mode: 0x01,
      pidHex: '21',
      nameTurkish: 'Arıza Lambası Yanık Kat Edilen Mesafe',
      unit: 'km',
      minBytes: 2,
      formula: 'A * 256 + B',
      minRange: 0,
      maxRange: 65535,
      decimals: 0,
    ),
    '0123': PidDefinition(
      mode: 0x01,
      pidHex: '23',
      nameTurkish: 'Yakıt Rayı (Rail) Basıncı',
      unit: 'bar',
      minBytes: 2,
      formula: '(A * 256 + B) * 10 / 100',
      minRange: 0,
      maxRange: 2500,
      decimals: 0,
    ),
    '012C': PidDefinition(
      mode: 0x01,
      pidHex: '2C',
      nameTurkish: 'EGR Valfi Açıklığı',
      unit: '%',
      minBytes: 1,
      formula: 'A * 100 / 255',
      minRange: 0,
      maxRange: 100,
    ),
    '012F': PidDefinition(
      mode: 0x01,
      pidHex: '2F',
      nameTurkish: 'Yakıt Deposu Seviyesi',
      unit: '%',
      minBytes: 1,
      formula: 'A * 100 / 255',
      minRange: 0,
      maxRange: 100,
    ),
    '0131': PidDefinition(
      mode: 0x01,
      pidHex: '31',
      nameTurkish: 'Arıza Silindikten Sonraki Mesafe',
      unit: 'km',
      minBytes: 2,
      formula: 'A * 256 + B',
      minRange: 0,
      maxRange: 65535,
      decimals: 0,
    ),
    '0133': PidDefinition(
      mode: 0x01,
      pidHex: '33',
      nameTurkish: 'Barometrik Atmosfer Basıncı',
      unit: 'kPa',
      minBytes: 1,
      formula: 'A',
      minRange: 60,
      maxRange: 110,
      decimals: 0,
    ),
    '013C': PidDefinition(
      mode: 0x01,
      pidHex: '3C',
      nameTurkish: 'Katalizör Sıcaklığı (B1S1)',
      unit: '°C',
      minBytes: 2,
      formula: '((A * 256 + B) / 10) - 40',
      minRange: 100,
      maxRange: 950,
      decimals: 0,
    ),
    '0142': PidDefinition(
      mode: 0x01,
      pidHex: '42',
      nameTurkish: 'Akü / Kontrol Modülü Voltajı',
      unit: 'V',
      minBytes: 2,
      formula: '(A * 256 + B) / 1000',
      minRange: 10,
      maxRange: 16,
      decimals: 2,
    ),
    '0144': PidDefinition(
      mode: 0x01,
      pidHex: '44',
      nameTurkish: 'Hava / Yakıt Eşdeğerlik Oranı (Lambda)',
      unit: 'λ',
      minBytes: 2,
      formula: '(A * 256 + B) * 2 / 65535',
      minRange: 0.7,
      maxRange: 1.3,
      decimals: 3,
    ),
    '0146': PidDefinition(
      mode: 0x01,
      pidHex: '46',
      nameTurkish: 'Ortam Hava Sıcaklığı',
      unit: '°C',
      minBytes: 1,
      formula: 'A - 40',
      minRange: -40,
      maxRange: 60,
      decimals: 0,
    ),
    '0149': PidDefinition(
      mode: 0x01,
      pidHex: '49',
      nameTurkish: 'Gaz Pedalı Konumu (D)',
      unit: '%',
      minBytes: 1,
      formula: 'A * 100 / 255',
      minRange: 0,
      maxRange: 100,
    ),
    '014A': PidDefinition(
      mode: 0x01,
      pidHex: '4A',
      nameTurkish: 'Gaz Pedalı Konumu (E)',
      unit: '%',
      minBytes: 1,
      formula: 'A * 100 / 255',
      minRange: 0,
      maxRange: 100,
    ),
    '015C': PidDefinition(
      mode: 0x01,
      pidHex: '5C',
      nameTurkish: 'Motor Yağı Sıcaklığı',
      unit: '°C',
      minBytes: 1,
      formula: 'A - 40',
      minRange: -40,
      maxRange: 150,
      decimals: 0,
    ),
    '015E': PidDefinition(
      mode: 0x01,
      pidHex: '5E',
      nameTurkish: 'Anlık Yakıt Debisi',
      unit: 'L/saat',
      minBytes: 2,
      formula: '(A * 256 + B) / 20',
      minRange: 0,
      maxRange: 80,
      decimals: 2,
    ),
    '0178': PidDefinition(
      mode: 0x01,
      pidHex: '78',
      nameTurkish: 'Egzoz Gazı Sıcaklığı (EGT)',
      unit: '°C',
      minBytes: 3,
      formula: '((B * 256 + C) / 10) - 40',
      minRange: -40,
      maxRange: 1000,
      decimals: 0,
    ),
  };

  /// ISO-TP birleştirilmiş ECU yükünden canlı PID okuması çözümler.
  static PidReading? decodePidPayload(
    EcuPayload payload,
    PidDefinition definition, {
    DateTime? timestamp,
  }) {
    final bytes = payload.bytes;
    final expectedModeResponse = definition.mode + 0x40;
    final expectedPid = int.parse(definition.pidHex, radix: 16);

    if (bytes.length < 2 ||
        bytes[0] != expectedModeResponse ||
        bytes[1] != expectedPid) {
      return null;
    }

    final dataBytes = bytes.sublist(2);
    if (dataBytes.length < definition.minBytes) return null;

    final value = definition.evaluate(dataBytes);
    return PidReading(
      commandHex: definition.commandHex,
      nameTurkish: definition.nameTurkish,
      value: value,
      unit: definition.unit,
      rawBytes: dataBytes,
      timestamp: timestamp ?? DateTime.now(),
      ecuAddress: payload.ecuAddress,
    );
  }

  /// 0100, 0120, 0140 vb. desteklenen PID bit maskesinden destekli PID setini çıkarır.
  static Set<String> parseSupportedPidsBitmap(
    int basePidOffset,
    List<int> payloadBytes,
  ) {
    // Beklenen yanıt: 41 <basePid> B0 B1 B2 B3
    if (payloadBytes.length < 6 || payloadBytes[0] != 0x41) {
      return const {};
    }
    final maskBytes = payloadBytes.sublist(2, 6);
    final supported = <String>{};

    for (var byteIdx = 0; byteIdx < 4; byteIdx++) {
      final b = maskBytes[byteIdx];
      for (var bit = 7; bit >= 0; bit--) {
        if ((b & (1 << bit)) != 0) {
          final pidNum = basePidOffset + (byteIdx * 8) + (8 - bit);
          final hex = pidNum.toRadixString(16).padLeft(2, '0').toUpperCase();
          supported.add('01$hex');
        }
      }
    }
    return supported;
  }

  /// Mod 09 PID 02 yanıtından 17 haneli şasi numarasını (VIN) ayıklar.
  static String? decodeVinFromMode09(List<int> payloadBytes) {
    if (payloadBytes.length < 4 ||
        payloadBytes[0] != 0x49 ||
        payloadBytes[1] != 0x02) {
      return null;
    }
    // Bazı ECU'lar 49 02 01 <17 byte VIN>, bazıları doğrudan 49 02 <17 byte VIN> döner.
    final startIdx = payloadBytes[2] <= 0x0A ? 3 : 2;
    final rawAscii = payloadBytes
        .sublist(startIdx)
        .where((b) => b >= 0x30 && b <= 0x5A)
        .toList();
    final vin = ascii.decode(rawAscii, allowInvalid: true).trim();
    return vin.length >= 11 ? vin : null;
  }

  /// UDS `22 F1 90` (`62 F1 90 <17 byte VIN>`) yanıtından şasi numarasını (VIN) ayıklar.
  static String? decodeVinFromUds22F190(List<int> payloadBytes) {
    if (payloadBytes.length < 6 ||
        payloadBytes[0] != 0x62 ||
        payloadBytes[1] != 0xF1 ||
        payloadBytes[2] != 0x90) {
      return null;
    }
    final rawAscii = payloadBytes
        .sublist(3)
        .where((b) => b >= 0x30 && b <= 0x5A)
        .toList();
    final vin = ascii.decode(rawAscii, allowInvalid: true).trim();
    return vin.length >= 11 ? vin : null;
  }

  /// Mod 09 PID 04 yanıtından Kalibrasyon Kimliğini (CALID) ayıklar.
  static String? decodeCalibrationIdFromMode09(List<int> payloadBytes) {
    if (payloadBytes.length < 4 ||
        payloadBytes[0] != 0x49 ||
        payloadBytes[1] != 0x04) {
      return null;
    }
    final startIdx = payloadBytes[2] <= 0x0A ? 3 : 2;
    final chars = payloadBytes
        .sublist(startIdx)
        .where((b) => b >= 0x20 && b <= 0x7E)
        .toList();
    final calid = ascii.decode(chars, allowInvalid: true).trim();
    return calid.isNotEmpty ? calid : null;
  }

  /// Mod 02 (`42 <baseOffset> <FrameNo> B0 B1 B2 B3`) desteklenen Dondurulmuş Kare PID bit maskesini çözer.
  static Set<String> parseMode02SupportedPidsBitmap(
    List<int> payloadBytes, {
    int baseOffset = 0,
  }) {
    final expectedPid = baseOffset & 0xFF;
    if (payloadBytes.length < 7 ||
        payloadBytes[0] != 0x42 ||
        payloadBytes[1] != expectedPid) {
      return const <String>{};
    }
    final maskBytes = payloadBytes.sublist(3, 7);
    final supported = <String>{};
    for (var byteIdx = 0; byteIdx < 4; byteIdx++) {
      final b = maskBytes[byteIdx];
      for (var bit = 7; bit >= 0; bit--) {
        if ((b & (1 << bit)) != 0) {
          final pidNum = baseOffset + (byteIdx * 8) + (8 - bit);
          final hex = pidNum.toRadixString(16).padLeft(2, '0').toUpperCase();
          supported.add('01$hex');
        }
      }
    }
    return supported;
  }

  /// Mod 09 PID 06 yanıtından Kalibrasyon Doğrulama Numarasını (CVN) ayıklar.
  static String? decodeCvnFromMode09(List<int> payloadBytes) {
    if (payloadBytes.length < 6 ||
        payloadBytes[0] != 0x49 ||
        payloadBytes[1] != 0x06) {
      return null;
    }
    final startIdx = payloadBytes[2] <= 0x0A && payloadBytes.length >= 7 ? 3 : 2;
    final cvnBytes = payloadBytes.sublist(
      startIdx,
      (startIdx + 4).clamp(startIdx, payloadBytes.length),
    );
    if (cvnBytes.isEmpty) return null;
    return cvnBytes
        .map((b) => (b & 0xFF).toRadixString(16).padLeft(2, '0').toUpperCase())
        .join();
  }

  /// Mod 09 PID 0A yanıtından ECU donanım/sistem adını ayıklar.
  static String? decodeEcuNameFromMode09(List<int> payloadBytes) {
    if (payloadBytes.length < 4 ||
        payloadBytes[0] != 0x49 ||
        payloadBytes[1] != 0x0A) {
      return null;
    }
    final startIdx = payloadBytes[2] <= 0x0A ? 3 : 2;
    final chars = payloadBytes
        .sublist(startIdx)
        .where((b) => b >= 0x20 && b <= 0x7E)
        .toList();
    final name = ascii.decode(chars, allowInvalid: true).trim();
    return name.isNotEmpty ? name : null;
  }
}
