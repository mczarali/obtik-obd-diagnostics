import 'adapter_quality_report.dart';
import 'obd_protocol.dart';

/// Bağlı araçtan el sıkışma (handshake) ile okunan ECU kimlik ve protokol özeti.
class EcuIdentity {
  const EcuIdentity({
    required this.protocol,
    required this.adapterVersion,
    required this.ecuAddresses,
    required this.supportedPids,
    this.vin,
    this.calibrationId,
    this.cvn,
    this.ecuName,
    this.batteryVoltage,
    this.adapterQuality,
  });

  final ObdProtocol protocol;
  final String adapterVersion;
  final List<String> ecuAddresses;
  final Set<String> supportedPids;
  final String? vin;
  final String? calibrationId;
  final String? cvn;
  final String? ecuName;
  final double? batteryVoltage;
  final AdapterQualityReport? adapterQuality;

  String get primaryEcuAddress =>
      ecuAddresses.isNotEmpty ? ecuAddresses.first : '7E8';
}
