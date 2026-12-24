import 'dart:async';

import 'package:flutter/services.dart';

import 'is_socket_exception.dart';

/// Ham Dart, ağ ve platform kanalı istisnalarını kullanıcıya sızdırmadan
/// %100 doğal ve anlaşılır Türkçe hata mesajlarına dönüştürür.
class TurkishErrorFormatter {
  static String format(Object error, {String? fallbackTurkish}) {
    if (error is TimeoutException) {
      return 'İşlem zaman aşımına uğradı. Adaptör veya ağ yanıt vermiyor.';
    }
    if (isSocketException(error)) {
      return 'Ağ/Wi-Fi bağlantısı kurulamadı. OBD adaptörünün Wi-Fi ağına bağlı olduğunuzdan emin olun.';
    }
    if (error is PlatformException) {
      return _mapPlatformCode(error.code, error.message);
    }
    if (error is FormatException) {
      return 'Gelen veri biçimi geçersiz veya çözümlenemedi.';
    }

    var raw = error.toString().trim();
    const prefixes = [
      'Bad state: ',
      'Invalid argument(s): ',
      'Exception: ',
      'StateError: ',
    ];
    for (final prefix in prefixes) {
      if (raw.startsWith(prefix)) {
        raw = raw.substring(prefix.length).trim();
      }
    }

    // İngilizce teknik sızıntı kalıntılarını yakala
    final lower = raw.toLowerCase();
    if (lower.contains('connection refused') ||
        lower.contains('network is unreachable') ||
        lower.contains('broken pipe') ||
        lower.contains('socket')) {
      return 'OBD adaptörü ile soket bağlantısı kesildi veya erişilemedi.';
    }
    if (lower.contains('bluetooth') && lower.contains('permission')) {
      return 'Bluetooth tarama ve bağlantı izni verilmedi.';
    }
    if (lower.contains('timeoutexception') || lower.contains('future not completed')) {
      return 'Adaptörden beklenen süre içinde yanıt alınamadı.';
    }
    if (raw.isEmpty) {
      return fallbackTurkish ?? 'Beklenmeyen bir teknik hata oluştu.';
    }
    return raw;
  }

  static String _mapPlatformCode(String code, String? detail) {
    switch (code) {
      case 'PERMISSION_DENIED':
        return 'Bluetooth veya Yakındaki Cihazlar izni verilmedi.';
      case 'BT_UNAVAILABLE':
      case 'BLUETOOTH_OFF':
        return 'Cihazın Bluetooth özelliği kapalı veya kullanılamıyor.';
      case 'CONNECT_FAILED':
      case 'BLE_CONNECT_ERROR':
        return 'OBD-II adaptörüne Bluetooth üzerinden bağlanılamadı.';
      case 'CONNECT_TIMEOUT':
        return 'Adaptör bağlantı süresi doldu. Adaptörün takılı ve kontağın açık olduğunu doğrulayın.';
      case 'BLE_WRITE_ERROR':
      case 'WRITE_FAILED':
        return 'OBD adaptörüne komut gönderilemedi. Adaptörü çıkarıp yeniden takmayı deneyin.';
      case 'NO_DEVICE':
        return 'Seçili OBD-II adaptörü bulunamadı.';
      case 'SCAN_BUSY':
        return 'Cihaz taraması zaten devam ediyor, lütfen bekleyin.';
      default:
        return detail != null &&
                detail.trim().isNotEmpty &&
                !detail.toLowerCase().contains('exception')
            ? detail.trim()
            : 'Donanım bağlantı köprüsünde bir hata oluştu ($code).';
    }
  }
}
