import CoreBluetooth
import Flutter
import Foundation
import UIKit
import UniformTypeIdentifiers

/// iOS CoreBluetooth BLE OBD-II taşıma köprüsü.
///
/// Faz 2A.2 Sağlamlaştırması:
/// - FFF0 (RX: FFF1, TX: FFF2) öncelikli, FFE0/FFE1 yedekli karakteristik seçimi.
/// - Dinamik parça boyutu: `peripheral.maximumWriteValueLength(for: writeType)` (taban 20B).
/// - `.withResponse` karakteristiklerinde `didWriteValueFor` onayı beklenir.
/// - Yalnızca `.writeWithoutResponse` destekleyen karakteristiklerde sonsuz bekleme
///   yapılmaz; `canSendWriteWithoutResponse` + `peripheralIsReady(toSendWriteWithoutResponse:)`
///   ve kısa pacing ile güvenli sıralı gönderim sağlanır.
final class ObdTransportBridge: NSObject, CBCentralManagerDelegate, CBPeripheralDelegate, FlutterStreamHandler, UIDocumentPickerDelegate, UIAdaptivePresentationControllerDelegate {
  static let methodChannelName = "com.zaralioglu.obtik/obd_transport"
  static let rxEventChannelName = "com.zaralioglu.obtik/obd_rx"
  static let stateEventChannelName = "com.zaralioglu.obtik/obd_state"

  private final class QueuedWrite {
    var chunks: [Data]
    let writeType: CBCharacteristicWriteType
    let result: FlutterResult
    init(chunks: [Data], writeType: CBCharacteristicWriteType, result: @escaping FlutterResult) {
      self.chunks = chunks
      self.writeType = writeType
      self.result = result
    }
  }

  private var centralManager: CBCentralManager!
  private var discoveredPeripherals: [String: CBPeripheral] = [:]
  private var discoveredDevices: [[String: Any?]] = []
  private var connectedPeripheral: CBPeripheral?
  private var writeCharacteristic: CBCharacteristic?
  private var notifyCharacteristic: CBCharacteristic?
  private var pendingServicesCount: Int = 0
  private var isNotifyReady: Bool = false
  private var isScanInProgress: Bool = false
  private var connectTimeoutWork: DispatchWorkItem?
  private var writeTimeoutWork: DispatchWorkItem?
  private var writePaceWork: DispatchWorkItem?

  private var writeQueue: [QueuedWrite] = []
  private var activeWrite: QueuedWrite?
  private var waitingForWriteWithoutResponseReady: Bool = false

  private var rxSink: FlutterEventSink?
  private var stateSink: FlutterEventSink?
  private var pendingScanResult: FlutterResult?
  private var pendingConnectResult: FlutterResult?
  private var pendingFilePickResult: FlutterResult?

  private let knownServiceUuids: Set<String> = [
    "FFF0", "FFE0", "AE00", "6E400001-B5A3-F393-E0A9-E50E24DCCA9E"
  ]

  override init() {
    super.init()
    self.centralManager = CBCentralManager(delegate: self, queue: nil)
  }

  deinit {
    connectTimeoutWork?.cancel()
    writeTimeoutWork?.cancel()
    writePaceWork?.cancel()
    failAllQueuedWrites(code: "BLE_DISPOSED", message: "BLE taşıma köprüsü kapatıldı.")
    pendingFilePickResult?(nil)
    pendingFilePickResult = nil
    pendingScanResult?(nil)
    pendingScanResult = nil
    pendingConnectResult?(nil)
    pendingConnectResult = nil
  }

  func register(with messenger: FlutterBinaryMessenger) {
    let methodChannel = FlutterMethodChannel(name: Self.methodChannelName, binaryMessenger: messenger)
    methodChannel.setMethodCallHandler(handle)

    let rxChannel = FlutterEventChannel(name: Self.rxEventChannelName, binaryMessenger: messenger)
    rxChannel.setStreamHandler(self)

    let stateChannel = FlutterEventChannel(name: Self.stateEventChannelName, binaryMessenger: messenger)
    stateChannel.setStreamHandler(StateStreamProxy { [weak self] sink in
      self?.stateSink = sink
    })
  }

  func onListen(withArguments arguments: Any?, eventSink events: @escaping FlutterEventSink) -> FlutterError? {
    rxSink = events
    return nil
  }

  func onCancel(withArguments arguments: Any?) -> FlutterError? {
    rxSink = nil
    return nil
  }

  private func handle(_ call: FlutterMethodCall, result: @escaping FlutterResult) {
    switch call.method {
    case "ensureBluetoothPermissions":
      result(centralManager.state != .unauthorized)
    case "scanDevices":
      let args = call.arguments as? [String: Any]
      let type = args?["connectionType"] as? String ?? "ble"
      if type == "bluetoothClassic" {
        result(FlutterError(
          code: "UNSUPPORTED_IOS_SPP",
          message: "iOS cihazlarda Bluetooth Classic (SPP) desteklenmez. Lütfen BLE veya Wi-Fi OBD-II adaptörü kullanın.",
          details: nil
        ))
        return
      }
      startBleScan(result: result)
    case "connectDevice":
      let args = call.arguments as? [String: Any]
      let address = args?["address"] as? String ?? ""
      let type = args?["connectionType"] as? String ?? "ble"
      if type == "bluetoothClassic" {
        result(FlutterError(
          code: "UNSUPPORTED_IOS_SPP",
          message: "iOS cihazlarda Bluetooth Classic (SPP) desteklenmez. Lütfen BLE veya Wi-Fi adaptörü seçin.",
          details: nil
        ))
        return
      }
      connectBle(identifier: address, result: result)
    case "writeBytes":
      guard let args = call.arguments as? [String: Any],
            let typedData = args["bytes"] as? FlutterStandardTypedData,
            let peripheral = connectedPeripheral,
            let char = writeCharacteristic else {
        result(FlutterError(code: "NOT_CONNECTED", message: "Aktif BLE bağlantısı yok.", details: nil))
        return
      }
      enqueueSequentialBleWrite(data: typedData.data, peripheral: peripheral, characteristic: char, result: result)
    case "disconnectDevice":
      disconnectInternal()
      result(nil)
    case "pickOdxPdxFile":
      presentOdxDocumentPicker(result: result)
    default:
      result(FlutterMethodNotImplemented)
    }
  }

  private func presentOdxDocumentPicker(result: @escaping FlutterResult) {
    guard pendingFilePickResult == nil else {
      result(FlutterError(code: "PICKER_BUSY", message: "Dosya seçici zaten açık.", details: nil))
      return
    }
    guard var presenter = UIApplication.shared.connectedScenes
      .compactMap({ $0 as? UIWindowScene })
      .flatMap({ $0.windows })
      .first(where: { $0.isKeyWindow })?.rootViewController else {
      result(FlutterError(code: "NO_VIEW_CONTROLLER", message: "Dosya seçici penceresi açılamadı.", details: nil))
      return
    }
    while let next = presenter.presentedViewController {
      presenter = next
    }
    pendingFilePickResult = result
    let picker = UIDocumentPickerViewController(forOpeningContentTypes: [UTType.data], asCopy: true)
    picker.delegate = self
    picker.presentationController?.delegate = self
    picker.allowsMultipleSelection = false
    presenter.present(picker, animated: true)
  }

  func presentationControllerDidDismiss(_ presentationController: UIPresentationController) {
    pendingFilePickResult?(nil)
    pendingFilePickResult = nil
  }

  func documentPickerWasCancelled(_ controller: UIDocumentPickerViewController) {
    pendingFilePickResult?(nil)
    pendingFilePickResult = nil
  }

  func documentPicker(_ controller: UIDocumentPickerViewController, didPickDocumentsAt urls: [URL]) {
    guard let pending = pendingFilePickResult else { return }
    pendingFilePickResult = nil
    guard let url = urls.first else {
      pending(nil)
      return
    }
    let maxBytes: Int64 = 25 * 1024 * 1024
    do {
      let attrs = try FileManager.default.attributesOfItem(atPath: url.path)
      if let fileSize = (attrs[.size] as? NSNumber)?.int64Value, fileSize > maxBytes {
        try? FileManager.default.removeItem(at: url)
        pending(FlutterError(code: "ODX_TOO_LARGE", message: "Seçilen ODX/PDX dosyası 25 MB güvenlik sınırını aşıyor.", details: nil))
        return
      }
      pending(url.path)
    } catch {
      pending(FlutterError(code: "ODX_READ_ERROR", message: error.localizedDescription, details: nil))
    }
  }

  private func enqueueSequentialBleWrite(
    data: Data,
    peripheral: CBPeripheral,
    characteristic: CBCharacteristic,
    result: @escaping FlutterResult
  ) {
    if data.isEmpty {
      result(nil)
      return
    }
    // Karakteristik özellik kontrolü: .write destekliyorsa onaylı (.withResponse),
    // yalnızca .writeWithoutResponse destekliyorsa akış kontrollü (.withoutResponse) kullan.
    let writeType: CBCharacteristicWriteType = characteristic.properties.contains(.write)
      ? .withResponse
      : .withoutResponse
    let maxChunk = min(max(20, peripheral.maximumWriteValueLength(for: writeType)), 512)

    var chunks: [Data] = []
    var offset = 0
    while offset < data.count {
      let end = min(offset + maxChunk, data.count)
      chunks.append(data.subdata(in: offset..<end))
      offset = end
    }

    writeQueue.append(QueuedWrite(chunks: chunks, writeType: writeType, result: result))
    if activeWrite == nil && writePaceWork == nil {
      pumpNextBleWriteChunk()
    }
  }

  private func pumpNextBleWriteChunk() {
    guard let peripheral = connectedPeripheral, let char = writeCharacteristic else {
      failAllQueuedWrites(code: "NOT_CONNECTED", message: "BLE bağlantısı yazma sırasında koptu.")
      return
    }

    if activeWrite == nil {
      guard !writeQueue.isEmpty else { return }
      activeWrite = writeQueue.removeFirst()
    }

    guard let current = activeWrite else { return }
    if current.chunks.isEmpty {
      activeWrite = nil
      current.result(nil)
      pumpNextBleWriteChunk()
      return
    }

    if current.writeType == .withoutResponse {
      if !peripheral.canSendWriteWithoutResponse {
        waitingForWriteWithoutResponseReady = true
        writeTimeoutWork?.cancel()
        let timeoutItem = DispatchWorkItem { [weak self] in
          guard let self = self, self.waitingForWriteWithoutResponseReady, let timedOut = self.activeWrite else { return }
          self.waitingForWriteWithoutResponseReady = false
          self.activeWrite = nil
          timedOut.result(FlutterError(code: "BLE_WRITE_TIMEOUT", message: "BLE yazma akışı hazır durumuna geçmedi (zaman aşımı).", details: nil))
          self.pumpNextBleWriteChunk()
        }
        writeTimeoutWork = timeoutItem
        DispatchQueue.main.asyncAfter(deadline: .now() + 2.5, execute: timeoutItem)
        return
      }
      writeTimeoutWork?.cancel()
      writeTimeoutWork = nil
      waitingForWriteWithoutResponseReady = false
      let chunk = current.chunks.removeFirst()
      peripheral.writeValue(chunk, for: char, type: .withoutResponse)

      if current.chunks.isEmpty {
        activeWrite = nil
        current.result(nil)
        if !writeQueue.isEmpty {
          schedulePacedBlePump()
        }
      } else {
        // Kısa pacing: tampon taşmasını önler, didWriteValueFor beklemez
        schedulePacedBlePump()
      }
      return
    }

    // .withResponse: didWriteValueFor gelene dek sonraki parçayı gönderme
    let chunk = current.chunks.removeFirst()
    writeTimeoutWork?.cancel()
    let timeoutItem = DispatchWorkItem { [weak self] in
      guard let self = self, let timedOut = self.activeWrite else { return }
      self.activeWrite = nil
      timedOut.result(FlutterError(code: "BLE_WRITE_TIMEOUT", message: "BLE parça yazma onayı zaman aşımına uğradı.", details: nil))
      self.pumpNextBleWriteChunk()
    }
    writeTimeoutWork = timeoutItem
    DispatchQueue.main.asyncAfter(deadline: .now() + 2.5, execute: timeoutItem)
    peripheral.writeValue(chunk, for: char, type: .withResponse)
  }

  func peripheral(_ peripheral: CBPeripheral, didWriteValueFor characteristic: CBCharacteristic, error: Error?) {
    writeTimeoutWork?.cancel()
    writeTimeoutWork = nil
    guard let current = activeWrite else { return }
    if let err = error {
      activeWrite = nil
      current.result(FlutterError(code: "BLE_WRITE_ERROR", message: err.localizedDescription, details: nil))
      pumpNextBleWriteChunk()
      return
    }
    if current.chunks.isEmpty {
      activeWrite = nil
      current.result(nil)
    }
    pumpNextBleWriteChunk()
  }

  func peripheralIsReady(toSendWriteWithoutResponse peripheral: CBPeripheral) {
    if waitingForWriteWithoutResponseReady {
      writeTimeoutWork?.cancel()
      writeTimeoutWork = nil
      waitingForWriteWithoutResponseReady = false
      pumpNextBleWriteChunk()
    }
  }

  private func schedulePacedBlePump() {
    writePaceWork?.cancel()
    let paceItem = DispatchWorkItem { [weak self] in
      guard let self = self else { return }
      self.writePaceWork = nil
      self.pumpNextBleWriteChunk()
    }
    writePaceWork = paceItem
    DispatchQueue.main.asyncAfter(deadline: .now() + 0.012, execute: paceItem)
  }

  private func failAllQueuedWrites(code: String, message: String) {
    writeTimeoutWork?.cancel()
    writeTimeoutWork = nil
    writePaceWork?.cancel()
    writePaceWork = nil
    waitingForWriteWithoutResponseReady = false
    if let current = activeWrite {
      activeWrite = nil
      current.result(FlutterError(code: code, message: message, details: nil))
    }
    while !writeQueue.isEmpty {
      let item = writeQueue.removeFirst()
      item.result(FlutterError(code: code, message: message, details: nil))
    }
  }

  private func startBleScan(result: @escaping FlutterResult) {
    guard centralManager.state == .poweredOn else {
      result(FlutterError(code: "BT_DISABLED", message: "Bluetooth açık değil.", details: nil))
      return
    }
    guard !isScanInProgress else {
      result(FlutterError(code: "SCAN_BUSY", message: "BLE taraması zaten devam ediyor.", details: nil))
      return
    }
    isScanInProgress = true
    discoveredPeripherals.removeAll()
    discoveredDevices.removeAll()
    pendingScanResult = result
    centralManager.scanForPeripherals(withServices: nil, options: [CBCentralManagerScanOptionAllowDuplicatesKey: false])
    DispatchQueue.main.asyncAfter(deadline: .now() + 3.5) { [weak self] in
      guard let self = self else { return }
      self.centralManager.stopScan()
      self.isScanInProgress = false
      self.pendingScanResult?(self.discoveredDevices)
      self.pendingScanResult = nil
    }
  }

  private func connectBle(identifier: String, result: @escaping FlutterResult) {
    var peripheral = discoveredPeripherals[identifier]
    if peripheral == nil, let uuid = UUID(uuidString: identifier) {
      peripheral = centralManager.retrievePeripherals(withIdentifiers: [uuid]).first
    }
    guard let targetPeripheral = peripheral else {
      result(FlutterError(code: "DEVICE_NOT_FOUND", message: "BLE OBD-II adaptörü bulunamadı.", details: nil))
      return
    }
    disconnectInternal()
    stateSink?("connecting")
    pendingConnectResult = result
    pendingServicesCount = 0
    isNotifyReady = false
    notifyCharacteristic = nil
    connectedPeripheral = targetPeripheral
    targetPeripheral.delegate = self

    let timeoutItem = DispatchWorkItem { [weak self] in
      guard let self = self, let pending = self.pendingConnectResult else { return }
      self.pendingConnectResult = nil
      self.disconnectInternal()
      self.stateSink?("error")
      pending(FlutterError(code: "CONNECT_TIMEOUT", message: "BLE bağlantı süresi doldu.", details: nil))
    }
    connectTimeoutWork = timeoutItem
    DispatchQueue.main.asyncAfter(deadline: .now() + 10.0, execute: timeoutItem)

    centralManager.connect(targetPeripheral, options: nil)
  }

  private func disconnectInternal() {
    connectTimeoutWork?.cancel()
    connectTimeoutWork = nil
    failAllQueuedWrites(code: "BLE_DISCONNECTED", message: "BLE bağlantısı kapatıldı.")
    if let p = connectedPeripheral {
      centralManager.cancelPeripheralConnection(p)
    }
    connectedPeripheral = nil
    writeCharacteristic = nil
    notifyCharacteristic = nil
    pendingServicesCount = 0
    isNotifyReady = false
    stateSink?("disconnected")
  }

  func centralManagerDidUpdateState(_ central: CBCentralManager) {
    if central.state != .poweredOn {
      stateSink?("disconnected")
    }
  }

  func centralManager(_ central: CBCentralManager, didDiscover peripheral: CBPeripheral, advertisementData: [String: Any], rssi RSSI: NSNumber) {
    let id = peripheral.identifier.uuidString
    if discoveredPeripherals[id] == nil {
      discoveredPeripherals[id] = peripheral
      discoveredDevices.append([
        "id": id,
        "name": peripheral.name ?? "BLE OBD-II Adaptörü",
        "address": id,
        "rssi": RSSI.intValue,
        "isPaired": false
      ])
    }
  }

  func centralManager(_ central: CBCentralManager, didConnect peripheral: CBPeripheral) {
    peripheral.discoverServices(nil)
  }

  func centralManager(_ central: CBCentralManager, didFailToConnect peripheral: CBPeripheral, error: Error?) {
    connectTimeoutWork?.cancel()
    connectTimeoutWork = nil
    stateSink?("error")
    pendingConnectResult?(FlutterError(code: "BLE_CONNECT_FAILED", message: error?.localizedDescription ?? "Bağlantı hatası", details: nil))
    pendingConnectResult = nil
  }

  func centralManager(_ central: CBCentralManager, didDisconnectPeripheral peripheral: CBPeripheral, error: Error?) {
    connectTimeoutWork?.cancel()
    connectTimeoutWork = nil
    failAllQueuedWrites(code: "BLE_DISCONNECTED", message: "BLE cihaz bağlantısı kesildi.")
    connectedPeripheral = nil
    writeCharacteristic = nil
    notifyCharacteristic = nil
    pendingServicesCount = 0
    isNotifyReady = false
    stateSink?("disconnected")
    if let pending = pendingConnectResult {
      pending(FlutterError(code: "BLE_DISCONNECTED", message: "Adaptör bağlantısı el sıkışma tamamlanmadan kesildi.", details: nil))
      pendingConnectResult = nil
    }
  }

  func peripheral(_ peripheral: CBPeripheral, didDiscoverServices error: Error?) {
    guard error == nil, let services = peripheral.services, !services.isEmpty else {
      connectTimeoutWork?.cancel()
      connectTimeoutWork = nil
      let pending = pendingConnectResult
      pendingConnectResult = nil
      disconnectInternal()
      stateSink?("error")
      pending?(FlutterError(code: "BLE_SERVICE_ERROR", message: "Servis keşfi başarısız.", details: nil))
      return
    }
    pendingServicesCount = services.count
    for service in services {
      peripheral.discoverCharacteristics(nil, for: service)
    }
  }

  private func matchesShortUuid(_ uuid: CBUUID, shortHex: String) -> Bool {
    let u = uuid.uuidString.uppercased()
    return u == shortHex || u == "0000\(shortHex)-0000-1000-8000-00805F9B34FB"
  }

  func peripheral(_ peripheral: CBPeripheral, didDiscoverCharacteristicsFor service: CBService, error: Error?) {
    pendingServicesCount = max(0, pendingServicesCount - 1)
    if error == nil, let chars = service.characteristics {
      let svcId = service.uuid.uuidString.uppercased()
      // FFF0 -> FFF2 (TX) & FFF1 (RX) en yüksek öncelik
      if matchesShortUuid(service.uuid, shortHex: "FFF0") {
        for ch in chars {
          if matchesShortUuid(ch.uuid, shortHex: "FFF2") { writeCharacteristic = ch }
          if matchesShortUuid(ch.uuid, shortHex: "FFF1") { notifyCharacteristic = ch }
        }
      } else if matchesShortUuid(service.uuid, shortHex: "FFE0") && (writeCharacteristic == nil || notifyCharacteristic == nil) {
        for ch in chars where matchesShortUuid(ch.uuid, shortHex: "FFE1") {
          if writeCharacteristic == nil { writeCharacteristic = ch }
          if notifyCharacteristic == nil { notifyCharacteristic = ch }
        }
      } else {
        let isPreferred = knownServiceUuids.contains(svcId)
        for ch in chars {
          let hasFff2 = writeCharacteristic.map { matchesShortUuid($0.uuid, shortHex: "FFF2") } ?? false
          let hasFff1 = notifyCharacteristic.map { matchesShortUuid($0.uuid, shortHex: "FFF1") } ?? false
          if (ch.properties.contains(.write) || ch.properties.contains(.writeWithoutResponse)) && (writeCharacteristic == nil || isPreferred) {
            if !hasFff2 {
              writeCharacteristic = ch
            }
          }
          if (ch.properties.contains(.notify) || ch.properties.contains(.indicate)) && (notifyCharacteristic == nil || isPreferred) {
            if !hasFff1 {
              notifyCharacteristic = ch
            }
          }
        }
      }
    }

    if pendingServicesCount == 0 {
      guard writeCharacteristic != nil else {
        connectTimeoutWork?.cancel()
        connectTimeoutWork = nil
        let pending = pendingConnectResult
        pendingConnectResult = nil
        disconnectInternal()
        stateSink?("error")
        pending?(FlutterError(code: "BLE_CHAR_MISSING", message: "Uyumlu BLE yazma karakteristiği bulunamadı.", details: nil))
        return
      }
      if let notifyChar = notifyCharacteristic {
        peripheral.setNotifyValue(true, for: notifyChar)
      } else {
        completeBleConnectIfReady()
      }
    }
  }

  func peripheral(_ peripheral: CBPeripheral, didUpdateNotificationStateFor characteristic: CBCharacteristic, error: Error?) {
    if let err = error {
      connectTimeoutWork?.cancel()
      connectTimeoutWork = nil
      let pending = pendingConnectResult
      pendingConnectResult = nil
      disconnectInternal()
      stateSink?("error")
      pending?(FlutterError(code: "BLE_NOTIFY_ERROR", message: err.localizedDescription, details: nil))
      return
    }
    isNotifyReady = true
    completeBleConnectIfReady()
  }

  private func completeBleConnectIfReady() {
    guard writeCharacteristic != nil, (notifyCharacteristic == nil || isNotifyReady), let pending = pendingConnectResult else {
      return
    }
    connectTimeoutWork?.cancel()
    connectTimeoutWork = nil
    stateSink?("connected")
    pending(nil)
    pendingConnectResult = nil
  }

  func peripheral(_ peripheral: CBPeripheral, didUpdateValueFor characteristic: CBCharacteristic, error: Error?) {
    guard error == nil, let data = characteristic.value else { return }
    rxSink?(FlutterStandardTypedData(bytes: data))
  }
}

private final class StateStreamProxy: NSObject, FlutterStreamHandler {
  private let assign: (FlutterEventSink?) -> Void
  init(_ assign: @escaping (FlutterEventSink?) -> Void) { self.assign = assign }
  func onListen(withArguments arguments: Any?, eventSink events: @escaping FlutterEventSink) -> FlutterError? {
    assign(events)
    return nil
  }
  func onCancel(withArguments arguments: Any?) -> FlutterError? {
    assign(nil)
    return nil
  }
}
