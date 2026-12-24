---
trigger: glob
globs: "android/**, ios/**, lib/obd/transport/**"
description: BLE GATT MTU parçalama, tek kanallı kuyruk, Wi-Fi TCP ve DoIP taşıma dayanıklılığı kuralları.
---

# BLE, SPP, Wi-Fi ve DoIP Taşıma Dayanıklılığı Kuralları

1. **BLE GATT Servis ve Karakteristik Önceliği:**
   - Birincil: Servis `FFF0` → RX/Notify `FFF1`, TX/Write `FFF2`.
   - Yedek: Servis `FFE0` → `FFE1` (ve bilinen `AE00` / Nordic UART `6E400001`).
2. **Android (Kotlin `ObdTransportBridge.kt`):**
   - Tüm `BluetoothGatt` işlemleri (MTU, keşif, CCCD yazma, karakteristik yazma) **tek kanallı sıralı kuyruktan** geçer.
   - `requestMtu(512)` çağrısından sonra `onMtuChanged` beklenir; adaptör yanıt vermezse zaman aşımıyla güvenli `20` bayt parçalama moduna düşülür.
   - `QueuedWrites` desteklemeyen adaptörler (OBDLink CX vb.) için `(negotiatedMtu - 3)` boyutunu aşan tüm yazmalar sıralı parçalanır ve her parça için **`onCharacteristicWrite`** onayı beklenmeden sonraki parça gönderilemez (senkron `while` döngüsüyle ardışık yazma YASAKTIR).
   - Android 13+ (API 33+) yeni `writeCharacteristic(char, bytes, writeType)` ile eski API dalı temiz ayrılır.
   - Kopma/kapanma anında tek istemci BLE bağlantısı sızıntı bırakmadan serbest bırakılır.
3. **iOS (Swift `ObdTransportBridge.swift`):**
   - Parça boyutu `peripheral.maximumWriteValueLength(for: writeType)` ile dinamik hesaplanır.
   - `.withResponse` yazmalarında `peripheral(_:didWriteValueFor:error:)` beklenir.
   - Yalnızca `.writeWithoutResponse` destekleyen adaptörlerde sonsuz `didWriteValueFor` beklemesi YAPILMAZ; `peripheralIsReady(toSendWriteWithoutResponse:)` ve/veya kısa pacing kullanılır.
4. **Wi-Fi TCP (`192.168.0.10:35000`) & DoIP (`13400`):**
   - Bağlantı zaman aşımı, `tcpNoDelay`, soket hata/kapanma temizliği ve kilitlenmeden yeniden bağlanma zorunludur.
   - Tek kanallı komut kuyruğu, aynı anda birden fazla UI bileşeninin adaptöre komut basmasını ve yanıt karışmasını kesin engeller.
   - DoIP taşıyıcısı (`RawDatagramSocket` UDP `13400` + `Socket` TCP `13400`) yalnızca salt-okunur teşhis trafiği taşır.
