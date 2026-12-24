import 'dart:convert';
import 'dart:typed_data';

/// ISO 13400-2 DoIP protokol sürüm sabitleri.
abstract final class DoipProtocol {
  static const int version = 0x02;
  static const int inverseVersion = 0xFD;
  static const int defaultPort = 13400;
  static const int defaultTesterAddress = 0x0E80;
  static const int defaultGatewayAddress = 0x0E00;
  static const int headerLength = 8;
}

/// ISO 13400-2 yük (payload) türleri.
abstract final class DoipPayloadType {
  static const int genericNegativeAck = 0x0000;
  static const int vehicleIdentificationRequest = 0x0001;
  static const int vehicleAnnouncementResponse = 0x0004;
  static const int routingActivationRequest = 0x0005;
  static const int routingActivationResponse = 0x0006;
  static const int aliveCheckRequest = 0x0007;
  static const int aliveCheckResponse = 0x0008;
  static const int diagnosticMessage = 0x8001;
  static const int diagnosticMessagePositiveAck = 0x8002;
  static const int diagnosticMessageNegativeAck = 0x8003;
}

/// Çözümlenmiş tek bir ISO 13400-2 DoIP çerçevesi.
class DoipFrame {
  const DoipFrame({
    required this.protocolVersion,
    required this.inverseProtocolVersion,
    required this.payloadType,
    required this.payload,
  });

  final int protocolVersion;
  final int inverseProtocolVersion;
  final int payloadType;
  final Uint8List payload;
}

/// UDP `0x0004` Araç Duyurusu / Kimlik Yanıtı.
class DoipVehicleAnnouncement {
  const DoipVehicleAnnouncement({
    required this.vin,
    required this.logicalAddress,
    required this.eidHex,
    required this.gidHex,
    required this.furtherAction,
    required this.sourceIp,
    required this.port,
  });

  final String vin;
  final int logicalAddress;
  final String eidHex;
  final String gidHex;
  final int furtherAction;
  final String sourceIp;
  final int port;

  String get logicalAddressHex =>
      logicalAddress.toRadixString(16).toUpperCase().padLeft(4, '0');
}

/// TCP `0x0006` Yönlendirme Aktivasyonu yanıtı.
class DoipRoutingActivationResponse {
  const DoipRoutingActivationResponse({
    required this.testerLogicalAddress,
    required this.entityLogicalAddress,
    required this.responseCode,
  });

  final int testerLogicalAddress;
  final int entityLogicalAddress;
  final int responseCode;

  bool get isActivated => responseCode == 0x10;
}

/// TCP `0x8001` DoIP Teşhis Mesajı zarfı.
class DoipDiagnosticMessage {
  const DoipDiagnosticMessage({
    required this.sourceAddress,
    required this.targetAddress,
    required this.udsPayload,
  });

  final int sourceAddress;
  final int targetAddress;
  final Uint8List udsPayload;
}

/// Saf Dart ISO 13400-2 DoIP çerçeve kodlayıcı / çözümleyici.
class DoipCodec {
  const DoipCodec._();

  static Uint8List encodeFrame({
    required int payloadType,
    List<int> payload = const [],
    int protocolVersion = DoipProtocol.version,
  }) {
    final len = payload.length;
    final out = Uint8List(DoipProtocol.headerLength + len);
    final bd = ByteData.view(out.buffer);
    bd.setUint8(0, protocolVersion & 0xFF);
    bd.setUint8(1, (~protocolVersion) & 0xFF);
    bd.setUint16(2, payloadType & 0xFFFF, Endian.big);
    bd.setUint32(4, len, Endian.big);
    if (len > 0) {
      out.setRange(DoipProtocol.headerLength, out.length, payload);
    }
    return out;
  }

  /// UDP `0x0001` Vehicle Identification Request (boş yük).
  static Uint8List encodeVehicleIdentificationRequest() {
    return encodeFrame(
      payloadType: DoipPayloadType.vehicleIdentificationRequest,
    );
  }

  /// TCP `0x0005` Routing Activation Request (varsayılan salt-okunur teşhis aktivasyonu 0x00).
  static Uint8List encodeRoutingActivationRequest({
    int sourceAddress = DoipProtocol.defaultTesterAddress,
    int activationType = 0x00,
  }) {
    final payload = Uint8List(7);
    final bd = ByteData.view(payload.buffer);
    bd.setUint16(0, sourceAddress & 0xFFFF, Endian.big);
    bd.setUint8(2, activationType & 0xFF);
    bd.setUint32(3, 0, Endian.big);
    return encodeFrame(
      payloadType: DoipPayloadType.routingActivationRequest,
      payload: payload,
    );
  }

  /// TCP `0x0008` Alive Check Response.
  static Uint8List encodeAliveCheckResponse({
    int sourceAddress = DoipProtocol.defaultTesterAddress,
  }) {
    final payload = Uint8List(2);
    ByteData.view(payload.buffer).setUint16(0, sourceAddress & 0xFFFF, Endian.big);
    return encodeFrame(
      payloadType: DoipPayloadType.aliveCheckResponse,
      payload: payload,
    );
  }

  /// TCP `0x8001` Diagnostic Message (`[SA 2B, TA 2B, ...UDS]`).
  static Uint8List encodeDiagnosticMessage({
    required int sourceAddress,
    required int targetAddress,
    required List<int> udsPayload,
  }) {
    final payload = Uint8List(4 + udsPayload.length);
    final bd = ByteData.view(payload.buffer);
    bd.setUint16(0, sourceAddress & 0xFFFF, Endian.big);
    bd.setUint16(2, targetAddress & 0xFFFF, Endian.big);
    payload.setRange(4, payload.length, udsPayload);
    return encodeFrame(
      payloadType: DoipPayloadType.diagnosticMessage,
      payload: payload,
    );
  }

  /// `0x0004` Vehicle Announcement / ID yanıtını çözer.
  static DoipVehicleAnnouncement decodeVehicleAnnouncement(
    Uint8List payload, {
    required String sourceIp,
    int port = DoipProtocol.defaultPort,
  }) {
    if (payload.length < 32) {
      throw const FormatException('DoIP 0x0004 duyuru yükü 32 bayttan kısa.');
    }
    final vinBytes = payload.sublist(0, 17);
    final vin = ascii
        .decode(vinBytes, allowInvalid: true)
        .replaceAll(RegExp(r'[^A-Z0-9]'), '')
        .trim();
    final bd = ByteData.sublistView(payload);
    final logicalAddr = bd.getUint16(17, Endian.big);
    final eidHex = _toHex(payload.sublist(19, 25));
    final gidHex = _toHex(payload.sublist(25, 31));
    final furtherAction = payload[31];
    return DoipVehicleAnnouncement(
      vin: vin,
      logicalAddress: logicalAddr,
      eidHex: eidHex,
      gidHex: gidHex,
      furtherAction: furtherAction,
      sourceIp: sourceIp,
      port: port,
    );
  }

  /// `0x0006` Routing Activation yanıtını çözer.
  static DoipRoutingActivationResponse decodeRoutingActivationResponse(
    Uint8List payload,
  ) {
    if (payload.length < 9) {
      throw const FormatException('DoIP 0x0006 yönlendirme yanıtı 9 bayttan kısa.');
    }
    final bd = ByteData.sublistView(payload);
    return DoipRoutingActivationResponse(
      testerLogicalAddress: bd.getUint16(0, Endian.big),
      entityLogicalAddress: bd.getUint16(2, Endian.big),
      responseCode: bd.getUint8(4),
    );
  }

  /// `0x8001` Diagnostic Message zarfını çözer.
  static DoipDiagnosticMessage decodeDiagnosticMessage(Uint8List payload) {
    if (payload.length < 5) {
      throw const FormatException('DoIP 0x8001 teşhis mesajı eksik.');
    }
    final bd = ByteData.sublistView(payload);
    return DoipDiagnosticMessage(
      sourceAddress: bd.getUint16(0, Endian.big),
      targetAddress: bd.getUint16(2, Endian.big),
      udsPayload: Uint8List.fromList(payload.sublist(4)),
    );
  }

  static String describeDiagnosticNackTurkish(int nackCode) {
    return switch (nackCode) {
      0x02 => 'Geçersiz kaynak mantıksal adresi (NACK 0x02)',
      0x03 => 'Bilinmeyen hedef ECU adresi (NACK 0x03)',
      0x04 => 'Teşhis mesajı çok büyük (NACK 0x04)',
      0x05 => 'Araç geçidi bellek yetersiz (NACK 0x05)',
      0x06 => 'Hedef ECU erişilemiyor (NACK 0x06)',
      0x07 => 'Bilinmeyen ağ (NACK 0x07)',
      0x08 => 'Taşıma protokolü hatası (NACK 0x08)',
      _ => 'DoIP teşhis reddi (NACK 0x${nackCode.toRadixString(16).toUpperCase().padLeft(2, "0")})',
    };
  }

  static String _toHex(List<int> bytes) {
    final sb = StringBuffer();
    for (final b in bytes) {
      sb.write(b.toRadixString(16).toUpperCase().padLeft(2, '0'));
    }
    return sb.toString();
  }
}

/// Parçalı veya birleşik TCP akışlarından tam ISO 13400-2 DoIP çerçeveleri çıkarır.
class DoipStreamDecoder {
  static const int maxAllowedPayloadBytes = 4 * 1024 * 1024;
  final List<int> _buffer = <int>[];

  List<DoipFrame> addBytes(List<int> bytes) {
    if (bytes.isEmpty) return const [];
    _buffer.addAll(bytes);
    final frames = <DoipFrame>[];

    while (_buffer.length >= DoipProtocol.headerLength) {
      final ver = _buffer[0];
      final inv = _buffer[1];
      if (((ver ^ inv) & 0xFF) != 0xFF) {
        // Senkronizasyon kayması varsa 1 bayt kaydır
        _buffer.removeAt(0);
        continue;
      }
      final hdr = Uint8List.fromList(_buffer.sublist(0, DoipProtocol.headerLength));
      final bd = ByteData.view(hdr.buffer);
      final payloadType = bd.getUint16(2, Endian.big);
      final payloadLen = bd.getUint32(4, Endian.big);
      if (payloadLen > maxAllowedPayloadBytes) {
        _buffer.clear();
        throw StateError('DoIP çerçeve uzunluğu güvenlik sınırını aştı ($payloadLen B).');
      }
      final totalLen = DoipProtocol.headerLength + payloadLen;
      if (_buffer.length < totalLen) {
        break;
      }
      final payload = Uint8List.fromList(
        _buffer.sublist(DoipProtocol.headerLength, totalLen),
      );
      _buffer.removeRange(0, totalLen);
      frames.add(
        DoipFrame(
          protocolVersion: ver,
          inverseProtocolVersion: inv,
          payloadType: payloadType,
          payload: payload,
        ),
      );
    }
    return frames;
  }

  void clear() => _buffer.clear();
}
