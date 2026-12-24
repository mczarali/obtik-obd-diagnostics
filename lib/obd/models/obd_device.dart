import 'obd_connection_type.dart';

/// Keşfedilmiş veya tanımlanmış bir OBD-II adaptör cihazını temsil eder.
class ObdDevice {
  const ObdDevice({
    required this.id,
    required this.name,
    required this.address,
    required this.connectionType,
    this.port = 35000,
    this.doipLogicalAddress,
    this.rssi,
    this.isPaired = false,
  });

  final String id;
  final String name;
  final String address;
  final ObdConnectionType connectionType;
  final int port;
  final int? doipLogicalAddress;
  final int? rssi;
  final bool isPaired;

  static const ObdDevice defaultWifiAdapter = ObdDevice(
    id: 'wifi-192.168.0.10:35000',
    name: 'Wi-Fi OBD-II Adaptörü',
    address: '192.168.0.10',
    port: 35000,
    connectionType: ObdConnectionType.wifi,
  );

  static const ObdDevice defaultDoipGateway = ObdDevice(
    id: 'doip-169.254.0.1:13400',
    name: 'DoIP Araç Geçidi (ISO 13400)',
    address: '169.254.0.1',
    port: 13400,
    connectionType: ObdConnectionType.doipEthernet,
  );

  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      other is ObdDevice &&
          runtimeType == other.runtimeType &&
          id == other.id &&
          address == other.address &&
          connectionType == other.connectionType;

  @override
  int get hashCode => Object.hash(id, address, connectionType);
}
