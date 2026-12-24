import 'dart:async';

import '../models/adapter_capability_profile.dart';
import 'diagnostic_security_guard.dart';
import 'elm327_framer.dart';
import 'scan_cancellation_token.dart';

typedef AdapterCommandSender = Future<ElmFrame> Function(String command);

/// Adaptör MAC/SSID bazlı yetenek profili önbellek arayüzü.
abstract interface class AdapterProfileCache {
  Future<AdapterCapabilityProfile?> get(String adapterKey);
  Future<void> put(String adapterKey, AdapterCapabilityProfile profile);
}

/// Testler ve oturum içi kullanım için bellek içi önbellek.
class InMemoryAdapterProfileCache implements AdapterProfileCache {
  final Map<String, AdapterCapabilityProfile> _store = {};

  @override
  Future<AdapterCapabilityProfile?> get(String adapterKey) async =>
      _store[adapterKey];

  @override
  Future<void> put(String adapterKey, AdapterCapabilityProfile profile) async {
    _store[adapterKey] = profile;
  }
}

/// Yalnızca ATI metnine güvenmeden gerçek ELM327 v1.0->v2.3 + STN komut setini
/// salt-okunur ölçen ve ağırlıklı sınıflandıran Dahili Adaptör Yetenek Testi motoru.
///
/// KESİN YASAK: Adaptör EEPROM ayarını değiştiren `ATPP xx SV yy` / `ON` / `OFF`
/// komutları asla gönderilmez (`DiagnosticSecurityGuard` tarafından da bloklanır).
class AdapterCapabilityProfiler {
  AdapterCapabilityProfiler({
    this.cache,
    this.postResetDelay = const Duration(milliseconds: 1000),
  });

  final AdapterProfileCache? cache;
  final Duration postResetDelay;

  /// Salt-okunur 114+ komutluk ELM327 v1.0 -> v2.3 + STN matrisini üretir.
  static List<AdapterProbeCommand> buildReadOnlyMatrix() {
    final list = <AdapterProbeCommand>[
      // === v1.0 Çekirdek (24 komut) ===
      const AdapterProbeCommand(command: 'ATI', versionGroup: 'v1.0', descriptionTurkish: 'Adaptör kimliği', isCriticalGate: true),
      const AdapterProbeCommand(command: 'ATE0', versionGroup: 'v1.0', descriptionTurkish: 'Komut yankısı kapalı', isCriticalGate: true),
      const AdapterProbeCommand(command: 'ATE1', versionGroup: 'v1.0', descriptionTurkish: 'Komut yankısı açık'),
      const AdapterProbeCommand(command: 'ATE0', versionGroup: 'v1.0', descriptionTurkish: 'Yankıyı tekrar kapat', isCriticalGate: true),
      const AdapterProbeCommand(command: 'ATL0', versionGroup: 'v1.0', descriptionTurkish: 'Satır besleme kapalı', isCriticalGate: true),
      const AdapterProbeCommand(command: 'ATL1', versionGroup: 'v1.0', descriptionTurkish: 'Satır besleme açık'),
      const AdapterProbeCommand(command: 'ATL0', versionGroup: 'v1.0', descriptionTurkish: 'Satır besleme kapalı'),
      const AdapterProbeCommand(command: 'ATH0', versionGroup: 'v1.0', descriptionTurkish: 'Başlıklar kapalı'),
      const AdapterProbeCommand(command: 'ATH1', versionGroup: 'v1.0', descriptionTurkish: 'CAN/ISO başlıkları açık', isCriticalGate: true),
      const AdapterProbeCommand(command: 'ATR0', versionGroup: 'v1.0', descriptionTurkish: 'Yanıt alımı kapalı'),
      const AdapterProbeCommand(command: 'ATR1', versionGroup: 'v1.0', descriptionTurkish: 'Yanıt alımı açık', isCriticalGate: true),
      const AdapterProbeCommand(command: 'ATRV', versionGroup: 'v1.0', descriptionTurkish: 'Akü voltajı okuma'),
      const AdapterProbeCommand(command: 'ATDP', versionGroup: 'v1.0', descriptionTurkish: 'Aktif protokol adı'),
      const AdapterProbeCommand(command: 'ATDPN', versionGroup: 'v1.0', descriptionTurkish: 'Aktif protokol numarası', isCriticalGate: true),
      const AdapterProbeCommand(command: 'ATTP0', versionGroup: 'v1.0', descriptionTurkish: 'Otomatik protokol (RAM)', isCriticalGate: true),
      const AdapterProbeCommand(command: 'ATTP6', versionGroup: 'v1.0', descriptionTurkish: 'CAN 11-bit 500k dene (RAM)'),
      const AdapterProbeCommand(command: 'ATSH7DF', versionGroup: 'v1.0', descriptionTurkish: 'Fonksiyonel CAN başlığı', isCriticalGate: true),
      const AdapterProbeCommand(command: 'ATSH7E0', versionGroup: 'v1.0', descriptionTurkish: 'Fiziksel Motor ECU başlığı', isCriticalGate: true),
      const AdapterProbeCommand(command: 'ATST32', versionGroup: 'v1.0', descriptionTurkish: 'Kısa keşif zaman aşımı', isCriticalGate: true),
      const AdapterProbeCommand(command: 'ATST64', versionGroup: 'v1.0', descriptionTurkish: 'Standart zaman aşımı', isCriticalGate: true),
      const AdapterProbeCommand(command: 'ATCF700', versionGroup: 'v1.0', descriptionTurkish: 'CAN donanım filtresi', isCriticalGate: true),
      const AdapterProbeCommand(command: 'ATCM700', versionGroup: 'v1.0', descriptionTurkish: 'CAN donanım maskesi', isCriticalGate: true),
      const AdapterProbeCommand(command: 'ATCM000', versionGroup: 'v1.0', descriptionTurkish: 'CAN maske temizleme', isCriticalGate: true),

      // === v1.1 (10 komut — ATPPS önemsiz/bilgi amaçlı, EEPROM yazma YOK) ===
      const AdapterProbeCommand(command: 'ATPPS', versionGroup: 'v1.1', descriptionTurkish: 'Salt-okunur PP özeti (PPS KO teşhisi etkilemez)'),
      const AdapterProbeCommand(command: 'ATFC SH 7E0', versionGroup: 'v1.1', descriptionTurkish: 'Akış kontrol başlığı', isCriticalGate: true),
      const AdapterProbeCommand(command: 'ATFC SD 30 00 00', versionGroup: 'v1.1', descriptionTurkish: 'Akış kontrol verisi', isCriticalGate: true),
      const AdapterProbeCommand(command: 'ATFC SM 0', versionGroup: 'v1.1', descriptionTurkish: 'Otomatik akış kontrol modu', isCriticalGate: true),
      const AdapterProbeCommand(command: 'ATCFC0', versionGroup: 'v1.1', descriptionTurkish: 'CAN akış kontrol kapalı'),
      const AdapterProbeCommand(command: 'ATCFC1', versionGroup: 'v1.1', descriptionTurkish: 'CAN akış kontrol açık', isCriticalGate: true),
      const AdapterProbeCommand(command: 'ATCAF0', versionGroup: 'v1.1', descriptionTurkish: 'CAN otomatik biçim kapalı'),
      const AdapterProbeCommand(command: 'ATCAF1', versionGroup: 'v1.1', descriptionTurkish: 'CAN otomatik biçim açık', isCriticalGate: true),
      const AdapterProbeCommand(command: 'ATCS', versionGroup: 'v1.1', descriptionTurkish: 'CAN hata sayacı özeti'),
      const AdapterProbeCommand(command: 'ATD', versionGroup: 'v1.1', descriptionTurkish: 'Geçici varsayılanları yükle'),

      // === v1.2 (10 komut) ===
      const AdapterProbeCommand(command: 'ATAT0', versionGroup: 'v1.2', descriptionTurkish: 'Uyarlamalı zamanlama kapalı'),
      const AdapterProbeCommand(command: 'ATAT1', versionGroup: 'v1.2', descriptionTurkish: 'Uyarlamalı zamanlama (Oto1)', isCriticalGate: true),
      const AdapterProbeCommand(command: 'ATAT2', versionGroup: 'v1.2', descriptionTurkish: 'Agresif uyarlamalı zamanlama'),
      const AdapterProbeCommand(command: 'ATAT1', versionGroup: 'v1.2', descriptionTurkish: 'Oto1 geri yükle'),
      const AdapterProbeCommand(command: 'ATKW', versionGroup: 'v1.2', descriptionTurkish: 'ISO/KWP anahtar kelimeleri'),
      const AdapterProbeCommand(command: 'ATKW0', versionGroup: 'v1.2', descriptionTurkish: 'KW kontrol kapalı'),
      const AdapterProbeCommand(command: 'ATKW1', versionGroup: 'v1.2', descriptionTurkish: 'KW kontrol açık'),
      const AdapterProbeCommand(command: 'ATAR', versionGroup: 'v1.2', descriptionTurkish: 'Otomatik alıcı adresi'),
      const AdapterProbeCommand(command: 'ATDM1', versionGroup: 'v1.2', descriptionTurkish: 'J1939 DM1 izleme (bilgi)'),
      const AdapterProbeCommand(command: 'ATIIA10', versionGroup: 'v1.2', descriptionTurkish: 'ISO 9141/KWP başlatma adresi'),

      // === v1.3 (18 komut — ATAL/ATCRA/ATS0 kritik, J1850/FE/JS önemsiz) ===
      const AdapterProbeCommand(command: 'ATS0', versionGroup: 'v1.3', descriptionTurkish: 'Boşluksuz hızlı mod', isCriticalGate: true),
      const AdapterProbeCommand(command: 'ATS1', versionGroup: 'v1.3', descriptionTurkish: 'Boşluklu mod'),
      const AdapterProbeCommand(command: 'ATS0', versionGroup: 'v1.3', descriptionTurkish: 'Boşluksuz mod geri yükle'),
      const AdapterProbeCommand(command: 'ATAL', versionGroup: 'v1.3', descriptionTurkish: 'Uzun çerçeve (>7B) izni', isCriticalGate: true),
      const AdapterProbeCommand(command: 'ATNL', versionGroup: 'v1.3', descriptionTurkish: 'Normal çerçeve uzunluğu'),
      const AdapterProbeCommand(command: 'ATAL', versionGroup: 'v1.3', descriptionTurkish: 'Uzun çerçeve izni açık'),
      const AdapterProbeCommand(command: 'ATCRA7E8', versionGroup: 'v1.3', descriptionTurkish: 'CAN RX adresi filtreleme', isCriticalGate: true),
      const AdapterProbeCommand(command: 'ATCRA', versionGroup: 'v1.3', descriptionTurkish: 'CAN RX filtresi sıfırla', isCriticalGate: true),
      const AdapterProbeCommand(command: 'ATD0', versionGroup: 'v1.3', descriptionTurkish: 'DLC gösterimi kapalı'),
      const AdapterProbeCommand(command: 'ATD1', versionGroup: 'v1.3', descriptionTurkish: 'DLC gösterimi açık'),
      const AdapterProbeCommand(command: 'ATD0', versionGroup: 'v1.3', descriptionTurkish: 'DLC kapalı geri yükle'),
      const AdapterProbeCommand(command: 'AT@1', versionGroup: 'v1.3', descriptionTurkish: 'Cihaz açıklaması'),
      const AdapterProbeCommand(command: 'ATFE', versionGroup: 'v1.3', descriptionTurkish: 'Protokol olaylarını unut (önemsiz)'),
      const AdapterProbeCommand(command: 'ATJS', versionGroup: 'v1.3', descriptionTurkish: 'J1939 standart veri (önemsiz)'),
      const AdapterProbeCommand(command: 'ATJE', versionGroup: 'v1.3', descriptionTurkish: 'J1939 ELM veri (önemsiz)'),
      const AdapterProbeCommand(command: 'ATIFR0', versionGroup: 'v1.3', descriptionTurkish: 'J1850 IFR kapalı (önemsiz)'),
      const AdapterProbeCommand(command: 'ATIFR1', versionGroup: 'v1.3', descriptionTurkish: 'J1850 IFR oto (önemsiz)'),
      const AdapterProbeCommand(command: 'ATIFR2', versionGroup: 'v1.3', descriptionTurkish: 'J1850 IFR açık (önemsiz)'),

      // === v1.4 KRİTİK KAPI ÇEKİRDEĞİ (14 komut) ===
      const AdapterProbeCommand(command: 'ATCEA', versionGroup: 'v1.4', descriptionTurkish: 'CAN genişletilmiş adres kapalı', isCriticalGate: true, isV14Gate: true),
      const AdapterProbeCommand(command: 'ATCEA01', versionGroup: 'v1.4', descriptionTurkish: 'CAN genişletilmiş adres testi', isV14Gate: true),
      const AdapterProbeCommand(command: 'ATCEA', versionGroup: 'v1.4', descriptionTurkish: 'CAN genişletilmiş adres temizle', isCriticalGate: true, isV14Gate: true),
      const AdapterProbeCommand(command: 'ATCP18', versionGroup: 'v1.4', descriptionTurkish: '29-bit CAN öncelik baytı', isCriticalGate: true, isV14Gate: true),
      const AdapterProbeCommand(command: 'ATFC SH 752', versionGroup: 'v1.4', descriptionTurkish: 'PSA BSI manuel FC TX başlığı', isCriticalGate: true, isV14Gate: true),
      const AdapterProbeCommand(command: 'ATFC SD 30 00 00', versionGroup: 'v1.4', descriptionTurkish: 'Manuel FC 30 00 00 verisi', isCriticalGate: true, isV14Gate: true),
      const AdapterProbeCommand(command: 'ATFC SM 1', versionGroup: 'v1.4', descriptionTurkish: 'Manuel akış kontrol modu (RX != TX+8)', isCriticalGate: true, isV14Gate: true),
      const AdapterProbeCommand(command: 'ATFC SM 0', versionGroup: 'v1.4', descriptionTurkish: 'Akış kontrol otomatiğe dönüş', isCriticalGate: true, isV14Gate: true),
      const AdapterProbeCommand(command: 'ATPB C0 01', versionGroup: 'v1.4', descriptionTurkish: 'Kullanıcı protokol B ayarı (RAM)'),
      const AdapterProbeCommand(command: 'ATSS', versionGroup: 'v1.4', descriptionTurkish: 'Standart arama sırası'),
      const AdapterProbeCommand(command: 'ATTA F1', versionGroup: 'v1.4', descriptionTurkish: 'Tester adresi F1'),
      const AdapterProbeCommand(command: 'ATIGN', versionGroup: 'v1.4', descriptionTurkish: 'Kontak giriş seviyesi okuma (salt-okunur)'),
      const AdapterProbeCommand(command: 'ATSH752', versionGroup: 'v1.4', descriptionTurkish: 'PSA BSI TX başlığı (RAM)'),
      const AdapterProbeCommand(command: 'ATCRA652', versionGroup: 'v1.4', descriptionTurkish: 'PSA BSI RX filtresi (RAM)'),

      // === v1.4b KRİTİK KAPI ÇEKİRDEĞİ (10 komut — PSA/OEM alt modüller) ===
      const AdapterProbeCommand(command: 'ATCSM0', versionGroup: 'v1.4b', descriptionTurkish: 'CAN sessiz dinleme kapalı', isV14bGate: true),
      const AdapterProbeCommand(command: 'ATCSM1', versionGroup: 'v1.4b', descriptionTurkish: 'CAN sessiz dinleme açık', isV14bGate: true),
      const AdapterProbeCommand(command: 'ATCSM0', versionGroup: 'v1.4b', descriptionTurkish: 'CAN sessiz dinleme sıfırla', isV14bGate: true),
      const AdapterProbeCommand(command: 'ATSH6A8', versionGroup: 'v1.4b', descriptionTurkish: 'PSA Motor CAN2004 TX başlığı', isCriticalGate: true, isV14bGate: true),
      const AdapterProbeCommand(command: 'ATCRA688', versionGroup: 'v1.4b', descriptionTurkish: 'PSA Motor CAN2004 RX filtresi', isCriticalGate: true, isV14bGate: true),
      const AdapterProbeCommand(command: 'ATFC SH 6A8', versionGroup: 'v1.4b', descriptionTurkish: 'PSA Motor manuel FC başlığı', isCriticalGate: true, isV14bGate: true),
      const AdapterProbeCommand(command: 'ATFC SD 30 00 00', versionGroup: 'v1.4b', descriptionTurkish: 'PSA Motor manuel FC verisi', isCriticalGate: true, isV14bGate: true),
      const AdapterProbeCommand(command: 'ATFC SM 1', versionGroup: 'v1.4b', descriptionTurkish: 'PSA Motor manuel FC aktif', isCriticalGate: true, isV14bGate: true),
      const AdapterProbeCommand(command: 'ATFC SM 0', versionGroup: 'v1.4b', descriptionTurkish: 'PSA Motor manuel FC kapat', isCriticalGate: true, isV14bGate: true),
      const AdapterProbeCommand(command: 'ATCRA', versionGroup: 'v1.4b', descriptionTurkish: 'RX filtresini temizle', isCriticalGate: true, isV14bGate: true),

      // === v2.0 (6 komut — bilgi amaçlı, RAM-only ATTP) ===
      const AdapterProbeCommand(command: 'ATAMC', versionGroup: 'v2.0', descriptionTurkish: 'Etkinlik izleme sayacı'),
      const AdapterProbeCommand(command: 'ATAMT20', versionGroup: 'v2.0', descriptionTurkish: 'Etkinlik izleme zaman aşımı'),
      const AdapterProbeCommand(command: 'ATAMT00', versionGroup: 'v2.0', descriptionTurkish: 'Etkinlik izleme kapat'),
      const AdapterProbeCommand(command: 'ATTP7', versionGroup: 'v2.0', descriptionTurkish: 'CAN 29-bit 500k doğrulama (RAM)'),
      const AdapterProbeCommand(command: 'ATTP8', versionGroup: 'v2.0', descriptionTurkish: 'CAN 11-bit 250k doğrulama (RAM)'),
      const AdapterProbeCommand(command: 'ATTP9', versionGroup: 'v2.0', descriptionTurkish: 'CAN 29-bit 250k doğrulama (RAM)'),

      // === v2.1 (6 komut — bilgi amaçlı, RAM-only ATTP) ===
      const AdapterProbeCommand(command: 'ATCTM1', versionGroup: 'v2.1', descriptionTurkish: 'CAN zaman aşımı çarpanı 1x'),
      const AdapterProbeCommand(command: 'ATCTM5', versionGroup: 'v2.1', descriptionTurkish: 'CAN zaman aşımı çarpanı 5x'),
      const AdapterProbeCommand(command: 'ATCTM1', versionGroup: 'v2.1', descriptionTurkish: 'CAN çarpanı 1x geri yükle'),
      const AdapterProbeCommand(command: 'ATTP3', versionGroup: 'v2.1', descriptionTurkish: 'ISO 9141-2 protokol desteği (RAM)'),
      const AdapterProbeCommand(command: 'ATTP4', versionGroup: 'v2.1', descriptionTurkish: 'KWP2000 5-baud protokol desteği (RAM)'),
      const AdapterProbeCommand(command: 'ATTP5', versionGroup: 'v2.1', descriptionTurkish: 'KWP2000 hızlı protokol desteği (RAM)'),

      // === v2.2 (8 komut — bilgi amaçlı, RAM-only) ===
      const AdapterProbeCommand(command: 'ATCS', versionGroup: 'v2.2', descriptionTurkish: 'CAN durum sayacı'),
      const AdapterProbeCommand(command: 'ATTP6', versionGroup: 'v2.2', descriptionTurkish: 'CAN 11-bit 500k doğrulama (RAM)'),
      const AdapterProbeCommand(command: 'ATSH7E1', versionGroup: 'v2.2', descriptionTurkish: 'Şanzıman ECU TX başlığı'),
      const AdapterProbeCommand(command: 'ATCRA7E9', versionGroup: 'v2.2', descriptionTurkish: 'Şanzıman ECU RX filtresi'),
      const AdapterProbeCommand(command: 'ATSH6AD', versionGroup: 'v2.2', descriptionTurkish: 'PSA ABS/ESP TX başlığı'),
      const AdapterProbeCommand(command: 'ATCRA68D', versionGroup: 'v2.2', descriptionTurkish: 'PSA ABS/ESP RX filtresi'),
      const AdapterProbeCommand(command: 'ATCRA', versionGroup: 'v2.2', descriptionTurkish: 'CAN RX filtresi sıfırla'),
      const AdapterProbeCommand(command: 'ATSH7DF', versionGroup: 'v2.2', descriptionTurkish: 'Fonksiyonel başlık geri yükle'),

      // === v2.3 (7 komut — bilgi amaçlı) ===
      const AdapterProbeCommand(command: 'ATFT', versionGroup: 'v2.3', descriptionTurkish: 'CAN akış kontrol uzantısı (v2.3)'),
      const AdapterProbeCommand(command: 'AT@2', versionGroup: 'v2.3', descriptionTurkish: 'Cihaz tanımlayıcı sorgu'),
      const AdapterProbeCommand(command: 'ATTP0', versionGroup: 'v2.3', descriptionTurkish: 'Otomatik protokol sıfırla (RAM)'),
      const AdapterProbeCommand(command: 'ATCF7E0', versionGroup: 'v2.3', descriptionTurkish: '7E0 filtre doğrulama'),
      const AdapterProbeCommand(command: 'ATCM7F0', versionGroup: 'v2.3', descriptionTurkish: '7F0 maske doğrulama'),
      const AdapterProbeCommand(command: 'ATCM000', versionGroup: 'v2.3', descriptionTurkish: 'Maske temizleme'),
      const AdapterProbeCommand(command: 'ATDPN', versionGroup: 'v2.3', descriptionTurkish: 'Son protokol numarası doğrulama'),

      // === STN / OBDLink (4 komut) ===
      const AdapterProbeCommand(command: 'STI', versionGroup: 'STN', descriptionTurkish: 'STN çip kimliği', isStnProbe: true),
      const AdapterProbeCommand(command: 'STDI', versionGroup: 'STN', descriptionTurkish: 'STN cihaz kimliği', isStnProbe: true),
      const AdapterProbeCommand(command: 'STVR', versionGroup: 'STN', descriptionTurkish: 'STN yazılım sürümü', isStnProbe: true),
      const AdapterProbeCommand(command: 'STPX', versionGroup: 'STN', descriptionTurkish: 'STN uzun mesaj/geniş tampon desteği', isStnProbe: true),
    ];
    return List.unmodifiable(list);
  }

  /// Hızlı bağlantı yolu: adaptör MAC/SSID önbellekte varsa 114 komutu tekrar koşmaz,
  /// yalnızca hızlı parmak izi doğrulamasıyla (ATI) önbellekten profili döner.
  Future<AdapterCapabilityProfile> profileOrLoadCached({
    required String adapterKey,
    required AdapterCommandSender sendCommand,
    bool forceFullTest = false,
    ScanCancellationToken? cancellationToken,
    void Function(int completed, int total, String currentCommand)? onProgress,
  }) async {
    if (!forceFullTest && cache != null) {
      final cached = await cache!.get(adapterKey);
      if (cached != null) {
        final ati = await _safeSend(sendCommand, 'ATI');
        final currentBanner =
            ati.lines.isNotEmpty ? ati.lines.first.trim() : cached.atiBanner;
        if (currentBanner.toUpperCase() == cached.atiBanner.toUpperCase() ||
            cached.atiBanner.isEmpty) {
          return AdapterCapabilityProfile(
            adapterKey: cached.adapterKey,
            atiBanner: currentBanner,
            stnBanner: cached.stnBanner,
            hardwareClass: cached.hardwareClass,
            tuning: cached.tuning,
            results: cached.results,
            passedCount: cached.passedCount,
            totalCount: cached.totalCount,
            averageLatencyMs: cached.averageLatencyMs,
            v14CriticalGatesPassed: cached.v14CriticalGatesPassed,
            v14bCriticalGatesPassed: cached.v14bCriticalGatesPassed,
            nonCriticalFailureCount: cached.nonCriticalFailureCount,
            summaryTurkish: cached.summaryTurkish,
            explanationTurkish: cached.explanationTurkish,
            testedAt: cached.testedAt,
            loadedFromCache: true,
          );
        }
      }
    }

    final profile = await runFullCapabilityTest(
      adapterKey: adapterKey,
      sendCommand: sendCommand,
      cancellationToken: cancellationToken,
      onProgress: onProgress,
    );
    await cache?.put(adapterKey, profile);
    return profile;
  }

  /// 114+ komutluk salt-okunur sürüm matrisini çalıştırır, ağırlıklı analiz yapar
  /// ve bitişte (veya iptalde) adaptörü temiz başlatma durumuna geri yükler.
  Future<AdapterCapabilityProfile> runFullCapabilityTest({
    required String adapterKey,
    required AdapterCommandSender sendCommand,
    ScanCancellationToken? cancellationToken,
    void Function(int completed, int total, String currentCommand)? onProgress,
  }) async {
    final matrix = buildReadOnlyMatrix();
    final results = <AdapterProbeResult>[];
    var atiBanner = 'ELM327';
    String? stnBanner;
    var timeoutCount = 0;

    // İlk temiz reset
    final resetFrame = await _safeSend(sendCommand, 'ATZ');
    if (resetFrame.lines.isNotEmpty) {
      atiBanner = resetFrame.lines.last.trim();
    }
    if (postResetDelay > Duration.zero) {
      await Future<void>.delayed(postResetDelay);
    }

    try {
      for (var i = 0; i < matrix.length; i++) {
        cancellationToken?.throwIfCancelled();
        final probe = matrix[i];
        DiagnosticSecurityGuard.assertAllowedCommand(probe.command);
        onProgress?.call(i + 1, matrix.length, probe.command);

        final watch = Stopwatch()..start();
        var timedOut = false;
        ElmFrame frame;
        try {
          frame = await sendCommand(probe.command);
        } on TimeoutException {
          timedOut = true;
          timeoutCount++;
          frame = const ElmFrame(
            rawText: 'TIMEOUT',
            lines: [],
            status: ElmFrameStatus.unableToConnect,
          );
        }
        watch.stop();

        final rawResp = frame.lines.isNotEmpty
            ? frame.lines.join(' | ')
            : (frame.rawText.isNotEmpty ? frame.rawText : frame.status.name);
        final passed = !timedOut &&
            frame.status != ElmFrameStatus.unknownCommand &&
            frame.status != ElmFrameStatus.unableToConnect &&
            !rawResp.trim().startsWith('?');

        if (probe.command == 'ATI' && passed && frame.lines.isNotEmpty) {
          atiBanner = frame.lines.first.trim();
        }
        if (probe.command == 'STI' && passed && frame.lines.isNotEmpty) {
          stnBanner = frame.lines.first.trim();
        }

        results.add(
          AdapterProbeResult(
            probe: probe,
            passed: passed,
            rawResponse: rawResp,
            latencyMs: watch.elapsedMilliseconds,
            timedOut: timedOut,
          ),
        );
      }
    } finally {
      // Adaptörü her koşulda temiz başlatma durumuna döndür
      await _restoreCleanAdapterState(sendCommand);
    }

    final evaluated = _classifyProfile(
      adapterKey: adapterKey,
      atiBanner: atiBanner,
      stnBanner: stnBanner,
      results: results,
      timeoutCount: timeoutCount,
    );
    await cache?.put(adapterKey, evaluated);
    return evaluated;
  }

  Future<ElmFrame> _safeSend(AdapterCommandSender sendCommand, String cmd) async {
    DiagnosticSecurityGuard.assertAllowedCommand(cmd);
    try {
      return await sendCommand(cmd);
    } catch (_) {
      return const ElmFrame(
        rawText: 'ERROR',
        lines: [],
        status: ElmFrameStatus.unableToConnect,
      );
    }
  }

  Future<void> _restoreCleanAdapterState(AdapterCommandSender sendCommand) async {
    await _safeSend(sendCommand, 'ATFC SM 0');
    await _safeSend(sendCommand, 'ATCRA');
    await _safeSend(sendCommand, 'ATAR');
    await _safeSend(sendCommand, 'ATSH 7DF');
    await _safeSend(sendCommand, 'ATZ');
    if (postResetDelay > Duration.zero) {
      await Future<void>.delayed(postResetDelay);
    }
    // ATZ tüm RAM ayarlarını sıfırladığı için tüm başlangıç ve protokol ayarları ATZ SONRASINDA uygulanır.
    await _safeSend(sendCommand, 'ATE0');
    await _safeSend(sendCommand, 'ATL0');
    await _safeSend(sendCommand, 'ATS0');
    final ath1 = await _safeSend(sendCommand, 'ATH1');
    if (ath1.status == ElmFrameStatus.unknownCommand) {
      await _safeSend(sendCommand, 'ATH0');
    }
    await _safeSend(sendCommand, 'ATAL');
    await _safeSend(sendCommand, 'ATCFC1');
    await _safeSend(sendCommand, 'ATCAF1');
    final atat1 = await _safeSend(sendCommand, 'ATAT1');
    if (atat1.status == ElmFrameStatus.unknownCommand) {
      await _safeSend(sendCommand, 'ATST64');
    }
    await _safeSend(sendCommand, 'ATAR');
    await _safeSend(sendCommand, 'ATCM 000');
    await _safeSend(sendCommand, 'ATCF 000');
    await _safeSend(sendCommand, 'ATSH 7DF');
    await _safeSend(sendCommand, 'ATSP0');
  }

  AdapterCapabilityProfile _classifyProfile({
    required String adapterKey,
    required String atiBanner,
    required String? stnBanner,
    required List<AdapterProbeResult> results,
    required int timeoutCount,
  }) {
    final total = results.length;
    final passed = results.where((r) => r.passed).length;
    final avgLatency = total == 0
        ? 0
        : (results.fold<int>(0, (s, r) => s + r.latencyMs) / total).round();

    bool groupCriticalOk(bool Function(AdapterProbeCommand p) predicate) {
      final filtered = results.where((r) => predicate(r.probe)).toList();
      return filtered.isNotEmpty && filtered.every((r) => r.passed);
    }

    final coreCriticalOk = groupCriticalOk(
      (p) => p.isCriticalGate && !p.isV14Gate && !p.isV14bGate,
    );
    final v14CriticalOk =
        groupCriticalOk((p) => p.isCriticalGate && p.isV14Gate);
    final v14bCriticalOk =
        groupCriticalOk((p) => p.isCriticalGate && p.isV14bGate);

    final stnHits = results.where((r) => r.probe.isStnProbe && r.passed).length;
    final isStnChip = (stnBanner != null &&
            (stnBanner.toUpperCase().contains('STN') ||
                stnBanner.toUpperCase().contains('OBDLINK') ||
                stnBanner.toUpperCase().contains('VLINKER'))) ||
        stnHits >= 3;

    final nonCriticalFailures =
        results.where((r) => !r.passed && !r.probe.isCriticalGate && !r.probe.isStnProbe).toList();
    final hasPpsKo = nonCriticalFailures.any((r) => r.probe.command == 'ATPPS');

    final AdapterHardwareClass hwClass;
    if (timeoutCount >= 5 || !results.any((r) => r.probe.command == 'ATE0' && r.passed)) {
      hwClass = AdapterHardwareClass.unstableOrIncompatible;
    } else if (isStnChip && coreCriticalOk && v14CriticalOk && v14bCriticalOk) {
      hwClass = AdapterHardwareClass.stnGenuine;
    } else if (coreCriticalOk && v14CriticalOk && v14bCriticalOk) {
      hwClass = AdapterHardwareClass.pic18FullCommandSet;
    } else {
      hwClass = AdapterHardwareClass.restrictedClone;
    }

    final tuning = AdapterTransportTuning.forClass(hwClass);
    final (summary, explanation) = _buildTurkishNarrative(
      hwClass: hwClass,
      passed: passed,
      total: total,
      hasPpsKo: hasPpsKo,
      nonCriticalFailCount: nonCriticalFailures.length,
      stnBanner: stnBanner,
    );

    return AdapterCapabilityProfile(
      adapterKey: adapterKey,
      atiBanner: atiBanner,
      stnBanner: stnBanner,
      hardwareClass: hwClass,
      tuning: tuning,
      results: List.unmodifiable(results),
      passedCount: passed,
      totalCount: total,
      averageLatencyMs: avgLatency,
      v14CriticalGatesPassed: v14CriticalOk,
      v14bCriticalGatesPassed: v14bCriticalOk,
      nonCriticalFailureCount: nonCriticalFailures.length,
      summaryTurkish: summary,
      explanationTurkish: explanation,
      testedAt: DateTime.now(),
    );
  }

  (String, String) _buildTurkishNarrative({
    required AdapterHardwareClass hwClass,
    required int passed,
    required int total,
    required bool hasPpsKo,
    required int nonCriticalFailCount,
    required String? stnBanner,
  }) {
    switch (hwClass) {
      case AdapterHardwareClass.stnGenuine:
        return (
          'STN / OBDLink Profesyonel (${stnBanner ?? "STN"}) — $passed/$total',
          'Geniş 2K–4K tampon, STPX uzun çerçeve ve tam v1.4/v1.4b manuel akış kontrolü doğrulandı. '
              'PSA (Citroën/Peugeot), VAG, Fiat, Renault ve tüm çoklu alt modül servis teşhisleri için üst düzey donanım yeterliliğine sahip.',
        );
      case AdapterHardwareClass.pic18FullCommandSet:
        final ppsNote = hasPpsKo
            ? ' v1.1 ATPPS (PPS KO) ve $nonCriticalFailCount adet bilgi amaçlı yardımcı satırın kırmızı görünmesi teşhisi kesinlikle etkilemez; adaptörünüz sahte klon değildir.'
            : (nonCriticalFailCount > 0
                ? ' $nonCriticalFailCount adet kritik olmayan yardımcı komut desteklenmiyor; bu durum servis teşhisini etkilemez.'
                : '');
        return (
          'Gerçek PIC18F25K80 / Tam v1.4b–v2.2 Uyumlu — $passed/$total',
          'v1.4 ve v1.4b kritik akış kontrolü kapıları (ATFC SH/SD/SM, ATCRA, ATAL, ATCF) %100 yeşil. '
              'PSA (Citroën/Peugeot) Motor, Şanzıman, DPF ve ABS alt modülleri dahil tüm servis teşhis protokolleri için donanımınız yeterlidir.$ppsNote',
        );
      case AdapterHardwareClass.restrictedClone:
        return (
          'Kısıtlı / Sahte ELM327 Klonu — $passed/$total',
          'Adaptör ATI çıktısında yüksek sürüm bildirse de v1.4/v1.4b kritik kapılarını (ATFC SM 1, ATAL, ATCF) desteklemiyor. '
              'Yalnızca temel OBD-II motor arızaları güvenli okunabilir; PSA/OEM alt modülleri için 75 ms emniyet gecikmesi ve Adaptör Sınırı uyarısı etkinleştirildi.',
        );
      case AdapterHardwareClass.unstableOrIncompatible:
        return (
          'Kararsız veya Uyumsuz Adaptör — $passed/$total',
          'Temel başlatma komutlarında sık zaman aşımı veya yanıt hatası gözlendi. '
              'Kararlı teşhis için gerçek PIC18F25K80 (v1.4b+) veya STN çipli (OBDLink/vLinker) adaptör önerilir.',
        );
    }
  }
}
