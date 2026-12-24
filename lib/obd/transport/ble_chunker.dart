import 'dart:math';

/// BLE GATT MTU farkındalıklı sıralı parçalayıcı (OBDLink CX gibi `QueuedWrites`
/// desteklemeyen adaptörler için önceki parçanın yazma onayı bitmeden sonraki
/// parça asla gönderilmez).
class BleChunker {
  const BleChunker._();

  static const int minSafePayloadBytes = 20;
  static const int maxSafePayloadBytes = 244;

  /// Müzakere edilen BLE ATT MTU değerinden güvenli yazma yükü boyutunu hesaplar.
  /// Adaptör MTU yanıtı vermezse veya geçersizse güvenli 20 bayt tabanına düşer.
  static int payloadSizeForMtu(int negotiatedMtu) {
    if (negotiatedMtu <= 23) return minSafePayloadBytes;
    final usable = negotiatedMtu - 3;
    return usable.clamp(minSafePayloadBytes, maxSafePayloadBytes);
  }

  /// Bayt dizisini müzakere edilen MTU yük boyutuna göre sıralı parçalara böler.
  static List<List<int>> split(
    List<int> bytes, {
    required int negotiatedMtu,
  }) {
    if (bytes.isEmpty) return const [];
    final chunkSize = payloadSizeForMtu(negotiatedMtu);
    final chunks = <List<int>>[];
    for (var offset = 0; offset < bytes.length; offset += chunkSize) {
      final end = min(offset + chunkSize, bytes.length);
      chunks.add(List<int>.unmodifiable(bytes.sublist(offset, end)));
    }
    return List.unmodifiable(chunks);
  }

  /// Parçaları kesinlikle sıralı gönderir: `writeChunk` Future'ı (ACK / onCharacteristicWrite)
  /// tamamlanmadan bir sonraki parça gönderilmez.
  static Future<void> writeSequentially({
    required List<int> bytes,
    required int negotiatedMtu,
    required Future<void> Function(List<int> chunk, int chunkIndex) writeChunk,
  }) async {
    final chunks = split(bytes, negotiatedMtu: negotiatedMtu);
    for (var i = 0; i < chunks.length; i++) {
      await writeChunk(chunks[i], i);
    }
  }
}
