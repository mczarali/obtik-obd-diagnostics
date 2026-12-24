/// Desteklenen OBD-II / DoIP araç teşhis bağlantı türleri.
enum ObdConnectionType {
  bluetoothClassic('Bluetooth Classic (SPP)'),
  ble('Bluetooth Düşük Enerji (BLE)'),
  wifi('Wi-Fi Adaptör'),
  doipEthernet('DoIP Ethernet (ISO 13400)'),
  virtualSimulator('Sanal ELM327 Simülatörü');

  const ObdConnectionType(this.labelTurkish);
  final String labelTurkish;
}
