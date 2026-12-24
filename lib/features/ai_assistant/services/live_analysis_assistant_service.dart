import 'dart:async';
import 'dart:convert';

import 'package:http/http.dart' as http;

import '../../../core/config/secure_config_service.dart';
import '../../../core/logging/diagnostic_logger.dart';
import '../../../obd/models/dtc_scan_report.dart';
import '../../../obd/models/uds_dtc_models.dart';
import '../../dashboard/models/dashboard_models.dart';
import '../../live_sensors/models/live_sensor_models.dart';
import '../../vehicles/vehicle_profile.dart';
import '../models/driving_assistant_models.dart';

/// Canlı Analiz Asistanı:
/// - Canlı telemetri, aktif DTC/UDS kayıtları ve sürüş testi özetinden sıkıştırılmış
///   bağlam üretir (sıfır israf `SecureConfigService.evaluateRemoteAiAccess` kapılı).
/// - Geçerli API anahtarı + internet varsa Gemini REST API üzerinden Türkçe teşhis sentezi yapar
///   (anahtar yalnızca `x-goog-api-key` başlığında gönderilir, asla loglanmaz).
/// - Çevrimdışı modda, ağ hatasında veya API anahtarı eksik/geçersizse asla sessiz kalmaz
///   veya çökmez; açık Türkçe durum mesajıyla deterministik yerel kural tabanlı teşhis üretir.
/// - %100 salt-okunur analitik katmandır; hiçbir ECU yazma/reset komutu üretmez.
class LiveAnalysisAssistantService {
  LiveAnalysisAssistantService({
    required this.secureConfig,
    required this.logger,
    http.Client? httpClient,
    this.requestTimeout = const Duration(seconds: 12),
  }) : _httpClient = httpClient ?? http.Client();

  final SecureConfigService secureConfig;
  final DiagnosticLogger logger;
  final http.Client _httpClient;
  final Duration requestTimeout;

  /// Canlı araç verilerinden sıkıştırılmış bağlam sözlüğü oluşturur.
  ({Map<String, Object?> payload, String jsonText, int sampleCount})
      buildCompressedContext({
    required VehicleProfile? vehicle,
    required LiveTelemetrySnapshot telemetry,
    required DrivingTestMetrics drivingMetrics,
    DtcScanReport? dtcReport,
    List<UdsDtcRecord> serviceDtcs = const <UdsDtcRecord>[],
    EcoScoreEvaluation? ecoEvaluation,
    double? batteryVoltageFallback,
    bool isObdConnected = false,
  }) {
    final sensors = <String, Object?>{};
    final warnings = <Map<String, Object?>>[];
    for (final item in telemetry.items) {
      if (item.value != null) {
        sensors[item.definition.commandHex] = <String, Object?>{
          'ad': item.definition.nameTurkish,
          'deger': double.parse(item.value!.toStringAsFixed(item.definition.decimals)),
          'birim': item.definition.unit,
          'durum': item.state.labelTurkish,
        };
      }
      if (item.isOutOfRange) {
        warnings.add(<String, Object?>{
          'pid': item.definition.commandHex,
          'ad': item.definition.nameTurkish,
          'deger': item.formattedValue,
          'aralik': item.idealRangeLabel,
          'mesaj': item.statusMessageTurkish,
        });
      }
    }

    final dtcSummary = <String>[
      if (dtcReport != null)
        ...dtcReport.allDtcs.map((d) => '${d.code} (${d.status.name})'),
      for (final u in serviceDtcs)
        if (dtcReport == null || !dtcReport.allDtcs.any((d) => d.code == u.code))
          '${u.fullCode} (${u.protocolSource.badgeLabel})',
    ];

    final effectiveSampleCount = drivingMetrics.sampleCount > 0
        ? drivingMetrics.sampleCount
        : (telemetry.pollCount > 0 ? telemetry.pollCount + sensors.length : sensors.length);

    final payload = <String, Object?>{
      'obdBagli': isObdConnected,
      'arac': vehicle == null
          ? 'Seçilmedi'
          : <String, Object?>{
              'baslik': vehicle.displayTitle,
              'motorKodu': vehicle.engineCode,
              'yakit': vehicle.effectiveCostFuelType.labelTurkish,
              'lpg': vehicle.hasLpg,
              'ecu': vehicle.selectedEcu,
            },
      'canliSensörler': sensors,
      'uyarilar': warnings,
      'tutarlilikAlarmlari': telemetry.alerts
          .map((a) => '${a.titleTurkish}: ${a.detailTurkish}')
          .toList(growable: false),
      'anlikYakitLsaat':
          double.parse(telemetry.instantFuelFlowLph.toStringAsFixed(2)),
      'akuVoltajYedek': batteryVoltageFallback,
      'surusTesti': drivingMetrics.toCompressedSummaryMap(),
      'ekoPuan': ecoEvaluation?.score ?? drivingMetrics.ecoScore,
      'arizaKodlari': dtcSummary,
    };

    return (
      payload: payload,
      jsonText: jsonEncode(payload),
      sampleCount: effectiveSampleCount,
    );
  }

  /// Anlık sensör + DTC verilerine göre canlı teşhis ve öneri analizi üretir.
  Future<AssistantAnalysisResult> analyzeLiveTelemetry({
    required VehicleProfile? vehicle,
    required LiveTelemetrySnapshot telemetry,
    required DrivingTestMetrics drivingMetrics,
    DtcScanReport? dtcReport,
    List<UdsDtcRecord> serviceDtcs = const <UdsDtcRecord>[],
    EcoScoreEvaluation? ecoEvaluation,
    double? batteryVoltageFallback,
    required bool isObdConnected,
    DateTime? nowOverride,
  }) {
    return _runAnalysis(
      category: AiRequestCategory.multiSensorCorrelation,
      taskPrompt:
          'Araçtan gelen sıkıştırılmış canlı sensör ve arıza verilerini incele. '
          'Gereksiz parça değişimini önleyecek şekilde sade Türkçe ile kök neden olasılıklarını '
          've öncelikli 3 kontrol adımını yaz.',
      userQuestion: null,
      titleFallback: 'Canlı Telemetri Teşhis Analizi',
      vehicle: vehicle,
      telemetry: telemetry,
      drivingMetrics: drivingMetrics,
      dtcReport: dtcReport,
      serviceDtcs: serviceDtcs,
      ecoEvaluation: ecoEvaluation,
      batteryVoltageFallback: batteryVoltageFallback,
      isObdConnected: isObdConnected,
      nowOverride: nowOverride,
    );
  }

  /// Sürüş Esnasında Test sonuçlarını sentezleyip sürüş özeti çıkarır.
  Future<AssistantAnalysisResult> generateDriveSummary({
    required VehicleProfile? vehicle,
    required LiveTelemetrySnapshot telemetry,
    required DrivingTestMetrics drivingMetrics,
    DtcScanReport? dtcReport,
    List<UdsDtcRecord> serviceDtcs = const <UdsDtcRecord>[],
    EcoScoreEvaluation? ecoEvaluation,
    double? batteryVoltageFallback,
    required bool isObdConnected,
    DateTime? nowOverride,
  }) {
    return _runAnalysis(
      category: AiRequestCategory.postDriveSynthesis,
      taskPrompt:
          'Tamamlanan veya devam eden sürüş testi metriklerini (süre, mesafe, hız, devir, '
          'hararet, yük, akü şarjı, ivmelenme, uyarılar ve varsa arıza kodları) değerlendirerek '
          'sade Türkçe bir sürüş özet raporu ve bakım önerileri oluştur.',
      userQuestion: null,
      titleFallback: 'Sürüş Testi Özet Raporu',
      vehicle: vehicle,
      telemetry: telemetry,
      drivingMetrics: drivingMetrics,
      dtcReport: dtcReport,
      serviceDtcs: serviceDtcs,
      ecoEvaluation: ecoEvaluation,
      batteryVoltageFallback: batteryVoltageFallback,
      isObdConnected: isObdConnected,
      nowOverride: nowOverride,
    );
  }

  /// Kullanıcının serbest Türkçe teşhis sorusunu canlı bağlamla yanıtlar.
  Future<AssistantAnalysisResult> askQuestion({
    required String question,
    required VehicleProfile? vehicle,
    required LiveTelemetrySnapshot telemetry,
    required DrivingTestMetrics drivingMetrics,
    DtcScanReport? dtcReport,
    List<UdsDtcRecord> serviceDtcs = const <UdsDtcRecord>[],
    EcoScoreEvaluation? ecoEvaluation,
    double? batteryVoltageFallback,
    required bool isObdConnected,
    DateTime? nowOverride,
  }) {
    final trimmed = question.trim();
    return _runAnalysis(
      category: AiRequestCategory.multiSensorCorrelation,
      taskPrompt:
          'Kullanıcı araç verilerine bakarak şu soruyu sordu: "$trimmed". '
          'Sıkıştırılmış araç bağlamını kullanarak net, güvenli, parça değişimi tuzağından '
          'kaçınan Türkçe bir yanıt ver.',
      userQuestion: trimmed,
      titleFallback: 'Canlı Analiz Asistanı Yanıtı',
      vehicle: vehicle,
      telemetry: telemetry,
      drivingMetrics: drivingMetrics,
      dtcReport: dtcReport,
      serviceDtcs: serviceDtcs,
      ecoEvaluation: ecoEvaluation,
      batteryVoltageFallback: batteryVoltageFallback,
      isObdConnected: isObdConnected,
      nowOverride: nowOverride,
    );
  }

  Future<AssistantAnalysisResult> _runAnalysis({
    required AiRequestCategory category,
    required String taskPrompt,
    required String? userQuestion,
    required String titleFallback,
    required VehicleProfile? vehicle,
    required LiveTelemetrySnapshot telemetry,
    required DrivingTestMetrics drivingMetrics,
    required DtcScanReport? dtcReport,
    required List<UdsDtcRecord> serviceDtcs,
    required EcoScoreEvaluation? ecoEvaluation,
    required double? batteryVoltageFallback,
    required bool isObdConnected,
    DateTime? nowOverride,
  }) async {
    final now = nowOverride ?? DateTime.now();
    final ctx = buildCompressedContext(
      vehicle: vehicle,
      telemetry: telemetry,
      drivingMetrics: drivingMetrics,
      dtcReport: dtcReport,
      serviceDtcs: serviceDtcs,
      ecoEvaluation: ecoEvaluation,
      batteryVoltageFallback: batteryVoltageFallback,
      isObdConnected: isObdConnected,
    );

    final gate = await secureConfig.evaluateRemoteAiAccess(
      category: category,
      compressedSampleCount: ctx.sampleCount,
      isCompressedPayload: true,
      now: now,
    );

    if (!gate.allowed) {
      return _buildLocalFallback(
        reasonBannerTurkish:
            '${gate.reasonTurkish} Yerel kural tabanlı çevrimdışı analiz motoru devrede.',
        titleTurkish: titleFallback,
        userQuestion: userQuestion,
        vehicle: vehicle,
        telemetry: telemetry,
        drivingMetrics: drivingMetrics,
        dtcReport: dtcReport,
        serviceDtcs: serviceDtcs,
        ecoEvaluation: ecoEvaluation,
        batteryVoltageFallback: batteryVoltageFallback,
        isObdConnected: isObdConnected,
        compressedContextJson: ctx.jsonText,
        now: now,
      );
    }

    final apiKey = await secureConfig.getApiKey();
    final cfg = await secureConfig.getProjectConfig();
    if (apiKey == null || apiKey.trim().isEmpty) {
      return _buildLocalFallback(
        reasonBannerTurkish:
            'Kayıtlı yapay zekâ API anahtarı bulunamadı; yerel kural tabanlı çevrimdışı analiz üretildi.',
        titleTurkish: titleFallback,
        userQuestion: userQuestion,
        vehicle: vehicle,
        telemetry: telemetry,
        drivingMetrics: drivingMetrics,
        dtcReport: dtcReport,
        serviceDtcs: serviceDtcs,
        ecoEvaluation: ecoEvaluation,
        batteryVoltageFallback: batteryVoltageFallback,
        isObdConnected: isObdConnected,
        compressedContextJson: ctx.jsonText,
        now: now,
      );
    }

    try {
      final model = cfg.model.trim().isEmpty ? 'gemini-2.5-flash' : cfg.model.trim();
      final uri = Uri.parse(
        'https://generativelanguage.googleapis.com/v1beta/models/$model:generateContent',
      );
      final body = jsonEncode(<String, Object?>{
        'contents': <Object?>[
          <String, Object?>{
            'role': 'user',
            'parts': <Object?>[
              <String, Object?>{
                'text':
                    'Sen Obtik salt-okunur otomotiv teşhis asistanısın. Asla ECU yazma/kodlama/sıfırlama komutu önerme. '
                        '$taskPrompt\n\nSıkıştırılmış Araç Bağlamı (JSON):\n${ctx.jsonText}',
              },
            ],
          },
        ],
        'generationConfig': const <String, Object?>{
          'temperature': 0.2,
          'maxOutputTokens': 550,
        },
      });

      final response = await _httpClient
          .post(
            uri,
            headers: <String, String>{
              'Content-Type': 'application/json',
              'x-goog-api-key': apiKey,
            },
            body: body,
          )
          .timeout(requestTimeout);

      if (response.statusCode == 200) {
        final decoded = jsonDecode(response.body);
        final text = _extractGeminiText(decoded);
        if (text != null && text.trim().isNotEmpty) {
          secureConfig.markRemoteCallCompleted(now);
          final recs = _extractRecommendations(text);
          return AssistantAnalysisResult(
            source: AssistantAnalysisSource.remoteGemini,
            statusBannerTurkish:
                'Çevrimiçi yapay zekâ analizi tamamlandı ($model • sıkıştırılmış bağlam).',
            summaryTitleTurkish: titleFallback,
            bodyTurkish: text.trim(),
            recommendationsTurkish: recs,
            generatedAt: now,
            compressedContextJson: ctx.jsonText,
          );
        }
        return _buildLocalFallback(
          reasonBannerTurkish:
              'Yapay zekâ servisinden boş yanıt döndü; yerel kural tabanlı analiz üretildi.',
          titleTurkish: titleFallback,
          userQuestion: userQuestion,
          vehicle: vehicle,
          telemetry: telemetry,
          drivingMetrics: drivingMetrics,
          dtcReport: dtcReport,
          serviceDtcs: serviceDtcs,
          ecoEvaluation: ecoEvaluation,
          batteryVoltageFallback: batteryVoltageFallback,
          isObdConnected: isObdConnected,
          compressedContextJson: ctx.jsonText,
          now: now,
        );
      }

      final httpReason = switch (response.statusCode) {
        400 => 'API isteği geçersiz (HTTP 400)',
        401 || 403 => 'API anahtarı geçersiz veya yetkisiz (HTTP ${response.statusCode})',
        429 => 'Yapay zekâ API kotası doldu (HTTP 429)',
        _ => 'Yapay zekâ servisi şu an yanıt vermiyor (HTTP ${response.statusCode})',
      };
      logger.warn('AI-ASSIST', '$httpReason — yerel yedeğe düşüldü.');
      return _buildLocalFallback(
        reasonBannerTurkish:
            '$httpReason — yerel kural tabanlı çevrimdışı analiz motoru devrede.',
        titleTurkish: titleFallback,
        userQuestion: userQuestion,
        vehicle: vehicle,
        telemetry: telemetry,
        drivingMetrics: drivingMetrics,
        dtcReport: dtcReport,
        serviceDtcs: serviceDtcs,
        ecoEvaluation: ecoEvaluation,
        batteryVoltageFallback: batteryVoltageFallback,
        isObdConnected: isObdConnected,
        compressedContextJson: ctx.jsonText,
        now: now,
      );
    } on TimeoutException {
      logger.warn('AI-ASSIST', 'API zaman aşımı — yerel yedeğe düşüldü.');
      return _buildLocalFallback(
        reasonBannerTurkish:
            'Yapay zekâ sunucusu zaman aşımına uğradı — çevrimdışı yerel analiz üretildi.',
        titleTurkish: titleFallback,
        userQuestion: userQuestion,
        vehicle: vehicle,
        telemetry: telemetry,
        drivingMetrics: drivingMetrics,
        dtcReport: dtcReport,
        serviceDtcs: serviceDtcs,
        ecoEvaluation: ecoEvaluation,
        batteryVoltageFallback: batteryVoltageFallback,
        isObdConnected: isObdConnected,
        compressedContextJson: ctx.jsonText,
        now: now,
      );
    } catch (e) {
      logger.warn('AI-ASSIST', 'Ağ hatası — yerel yedeğe düşüldü: $e');
      return _buildLocalFallback(
        reasonBannerTurkish:
            'İnternet/ağ bağlantısı kurulamadı — yerel kural tabanlı çevrimdışı analiz üretildi.',
        titleTurkish: titleFallback,
        userQuestion: userQuestion,
        vehicle: vehicle,
        telemetry: telemetry,
        drivingMetrics: drivingMetrics,
        dtcReport: dtcReport,
        serviceDtcs: serviceDtcs,
        ecoEvaluation: ecoEvaluation,
        batteryVoltageFallback: batteryVoltageFallback,
        isObdConnected: isObdConnected,
        compressedContextJson: ctx.jsonText,
        now: now,
      );
    }
  }

  String? _extractGeminiText(Object? decoded) {
    if (decoded is! Map) return null;
    final candidates = decoded['candidates'];
    if (candidates is! List || candidates.isEmpty) return null;
    final first = candidates.first;
    if (first is! Map) return null;
    final content = first['content'];
    if (content is! Map) return null;
    final parts = content['parts'];
    if (parts is! List || parts.isEmpty) return null;
    final buf = StringBuffer();
    for (final p in parts) {
      if (p is Map && p['text'] is String) {
        buf.writeln(p['text'] as String);
      }
    }
    return buf.toString().trim();
  }

  List<String> _extractRecommendations(String text) {
    final recs = <String>[];
    for (final line in text.split('\n')) {
      final t = line.trim();
      if (t.startsWith('- ') ||
          t.startsWith('* ') ||
          RegExp(r'^[1-5]\.\s+').hasMatch(t)) {
        recs.add(t.replaceFirst(RegExp(r'^([-*]|\d+\.)\s+'), '').trim());
      }
    }
    return recs.take(5).toList(growable: false);
  }

  /// %100 deterministik, halüsinasyonsuz yerel kural tabanlı Türkçe teşhis motoru.
  AssistantAnalysisResult _buildLocalFallback({
    required String reasonBannerTurkish,
    required String titleTurkish,
    required String? userQuestion,
    required VehicleProfile? vehicle,
    required LiveTelemetrySnapshot telemetry,
    required DrivingTestMetrics drivingMetrics,
    required DtcScanReport? dtcReport,
    required List<UdsDtcRecord> serviceDtcs,
    required EcoScoreEvaluation? ecoEvaluation,
    required double? batteryVoltageFallback,
    required bool isObdConnected,
    required String compressedContextJson,
    required DateTime now,
  }) {
    final vals = <String, double>{};
    for (final item in telemetry.items) {
      if (item.value != null) {
        vals[item.definition.commandHex] = item.value!;
      }
    }
    final rpm = vals['010C'] ?? drivingMetrics.latestRpm;
    final speed = vals['010D'] ?? drivingMetrics.latestSpeedKmh;
    final coolant = vals['0105'] ?? drivingMetrics.latestCoolantTempC;
    final load = vals['0104'] ?? drivingMetrics.latestLoadPct;
    final voltage =
        vals['0142'] ?? drivingMetrics.latestBatteryVoltage ?? batteryVoltageFallback;
    final stft = vals['0106'] ?? drivingMetrics.latestStftPct;
    final ltft = vals['0107'] ?? drivingMetrics.latestLtftPct;
    final maf = vals['0110'] ?? drivingMetrics.latestMafGs;

    final findings = <String>[];
    final recommendations = <String>[];

    final vehicleLabel = vehicle?.displayTitle ?? 'Aktif Araç';
    final hasLpg = vehicle?.hasLpg ?? false;

    if (!isObdConnected && vals.isEmpty && drivingMetrics.sampleCount == 0) {
      findings.add(
        '$vehicleLabel için şu anda canlı OBD akışı yok; değerlendirme çevrimdışı modda hazırlandı.',
      );
      recommendations.add(
        'Canlı sensör ve sürüş analizi için OBD-II adaptörünü bağlayıp "Sürüş Analizini Başlat" seçeneğini çalıştırın.',
      );
    }

    // 1. Arıza kodları özeti
    final dtcCodes = <String>{
      if (dtcReport != null) ...dtcReport.allDtcs.map((d) => d.code),
      ...serviceDtcs.map((u) => u.fullCode),
    }.toList(growable: false);
    if (dtcCodes.isNotEmpty) {
      findings.add(
        'ECU hafızasında ${dtcCodes.length} adet arıza kaydı tespit edildi: ${dtcCodes.take(5).join(", ")}.',
      );
      recommendations.add(
        'Parça değiştirmeden önce kayıtlı arıza kodunun sensör soketini, vakum hortumlarını ve canlı değer tepkisini kontrol edin.',
      );
    } else if (dtcReport != null) {
      findings.add('Son arıza taramasında aktif OBD-II arıza kodu bulunmadı.');
    }

    // 2. Motor suyu sıcaklığı analizi
    if (coolant != null) {
      final peakCoolant = drivingMetrics.maxCoolantTempC ?? coolant;
      if (coolant <= -35 || coolant >= 135) {
        findings.add(
          'Motor suyu sıcaklığı sensörü uç değer (${coolant.toStringAsFixed(0)} °C) bildiriyor — açık/kısa devre şüphesi.',
        );
        recommendations.add(
          'Termostat veya motor parçası değiştirmeden önce soğutma suyu sıcaklık sensörü soketini ve tesisatını ölçtürün.',
        );
      } else if (peakCoolant >= 108) {
        findings.add(
          'Yüksek hararet uyarısı: Motor suyu ${peakCoolant.toStringAsFixed(0)} °C seviyesine ulaştı.',
        );
        recommendations.add(
          'Aracı zorlamayın; soğutma suyu seviyesini, radyatör fanının devreye girişini ve termostat açılışını kontrol ettirin.',
        );
      } else if (coolant >= 75 && coolant <= 102) {
        findings.add(
          'Motor suyu sıcaklığı (${coolant.toStringAsFixed(0)} °C) sağlıklı çalışma bandında.',
        );
      } else {
        findings.add(
          'Motor suyu sıcaklığı şu an ${coolant.toStringAsFixed(0)} °C (ısınma evresinde veya serin çalışma).',
        );
      }
    }

    // 3. Akü / Alternatör voltajı
    if (voltage != null) {
      if (voltage < 11.8) {
        findings.add(
          'Kritik düşük gerilim (${voltage.toStringAsFixed(2)} V) — yolda kalma riski.',
        );
        recommendations.add(
          'Yeni akü almadan önce alternatör şarj çıkışını ve akü kutup başı bağlantılarını avometreyle ölçtürün.',
        );
      } else if (rpm != null && rpm > 450 && voltage < 13.0) {
        findings.add(
          'Motor çalışırken şarj voltajı düşük (${voltage.toStringAsFixed(2)} V).',
        );
        recommendations.add(
          'Alternatör konjektörü ve V-kayışı gerginliği kontrol edilmelidir.',
        );
      } else if (voltage > 15.0) {
        findings.add(
          'Aşırı şarj voltajı (${voltage.toStringAsFixed(2)} V) — elektronik modül riski!',
        );
        recommendations.add(
          'Alternatör regülatörünü (konjektör) gecikmeden kontrol ettirin.',
        );
      } else {
        findings.add(
          'Elektrik/şarj gerilimi (${voltage.toStringAsFixed(2)} V) normal aralıkta.',
        );
      }
    }

    // 4. Yakıt trimi (STFT/LTFT) & LPG analizi
    final trimThreshold = hasLpg ? 12.0 : 10.0;
    if (stft != null || ltft != null) {
      final s = stft ?? 0.0;
      final l = ltft ?? 0.0;
      if (s.abs() > trimThreshold || l.abs() > trimThreshold) {
        final leanOrRich = (s + l) > 0 ? 'fakir karışım (+)' : 'zengin karışım (-)';
        findings.add(
          'Yakıt düzeltmesi sınır dışında (STFT: ${s.toStringAsFixed(1)}%, LTFT: ${l.toStringAsFixed(1)}%) — $leanOrRich eğilimi.',
        );
        recommendations.add(
          hasLpg
              ? 'LPG dönüşümlü araçta O2 sensörü değiştirmeden önce LPG enjektör nozul ayarı, gaz basıncı ve vakum kaçağı kontrol edilmelidir.'
              : 'Oksijen sensörü veya enjektör değiştirmeden önce emme vakum kaçağı, PCV valfi ve MAF temizliği kontrol edilmelidir.',
        );
      } else {
        findings.add(
          'Yakıt karışım düzeltmeleri (STFT ${s.toStringAsFixed(1)}% / LTFT ${l.toStringAsFixed(1)}%) dengeli.',
        );
      }
    }

    // 5. Sürüş testi metrik özeti
    if (drivingMetrics.sampleCount > 0 || drivingMetrics.elapsed.inSeconds > 0) {
      final accelParts = <String>[
        if (drivingMetrics.zeroTo60Seconds != null)
          '0–60: ${drivingMetrics.zeroTo60Seconds!.toStringAsFixed(1)} sn',
        if (drivingMetrics.zeroTo100Seconds != null)
          '0–100: ${drivingMetrics.zeroTo100Seconds!.toStringAsFixed(1)} sn',
      ];
      findings.add(
        'Sürüş Testi Özeti: Süre ${drivingMetrics.formattedElapsed}, '
        'Mesafe ${drivingMetrics.distanceKm.toStringAsFixed(2)} km, '
        'Maks Hız ${drivingMetrics.maxSpeedKmh.toStringAsFixed(0)} km/saat, '
        'Maks Devir ${drivingMetrics.maxRpm.toStringAsFixed(0)} RPM'
        '${accelParts.isNotEmpty ? " (${accelParts.join(', ')})" : ""}.',
      );
      if (drivingMetrics.warningCount > 0) {
        recommendations.add(
          'Sürüş boyunca ${drivingMetrics.warningCount} adet aralık dışı sensör uyarısı kaydedildi; Canlı Sensörler ekranından Uyarılar filtresini inceleyin.',
        );
      }
    }

    // 6. Tutarlılık alarmları
    for (final alert in telemetry.alerts.take(2)) {
      findings.add('Uyarı — ${alert.titleTurkish}: ${alert.detailTurkish}');
    }

    // 7. Kullanıcının spesifik sorusuna hedefli ek yanıt
    final questionLead = _buildQuestionSpecificLead(
      userQuestion: userQuestion,
      rpm: rpm,
      speed: speed,
      coolant: coolant,
      load: load,
      voltage: voltage,
      maf: maf,
      stft: stft,
      ltft: ltft,
      dtcCodes: dtcCodes,
      ecoEvaluation: ecoEvaluation,
      hasLpg: hasLpg,
    );

    if (recommendations.isEmpty) {
      recommendations.add(
        'Mevcut sensör verileri dengeli görünüyor; gereksiz parça değişimine gerek yok. 5–10 dakikalık normal sürüş sonrası testi tekrar özetleyebilirsiniz.',
      );
    }

    final bodyBuf = StringBuffer();
    if (questionLead != null) {
      bodyBuf
        ..writeln(questionLead)
        ..writeln();
    }
    bodyBuf.writeln('$vehicleLabel — Yerel Kural Tabanlı Teşhis Özeti:');
    for (final f in findings) {
      bodyBuf.writeln('• $f');
    }

    return AssistantAnalysisResult(
      source: AssistantAnalysisSource.localRuleEngineFallback,
      statusBannerTurkish: reasonBannerTurkish,
      summaryTitleTurkish: titleTurkish,
      bodyTurkish: bodyBuf.toString().trim(),
      recommendationsTurkish: List.unmodifiable(recommendations),
      generatedAt: now,
      compressedContextJson: compressedContextJson,
    );
  }

  String? _buildQuestionSpecificLead({
    required String? userQuestion,
    required double? rpm,
    required double? speed,
    required double? coolant,
    required double? load,
    required double? voltage,
    required double? maf,
    required double? stft,
    required double? ltft,
    required List<String> dtcCodes,
    required EcoScoreEvaluation? ecoEvaluation,
    required bool hasLpg,
  }) {
    if (userQuestion == null || userQuestion.trim().isEmpty) return null;
    final q = userQuestion.toLowerCase();
    if (q.contains('hararet') || q.contains('sıcak') || q.contains('ısı') || q.contains('su')) {
      return coolant == null
          ? 'Soru yanıtı: Motor suyu sıcaklığı (PID 0105) henüz okunmadı; OBD bağlıyken birkaç saniye canlı akış toplayın.'
          : 'Soru yanıtı: Motor suyu sıcaklığı şu an ${coolant.toStringAsFixed(0)} °C '
              '(${coolant >= 108 ? "yüksek hararet riski!" : (coolant >= 75 ? "normal işletme aralığında" : "henüz ısınma evresinde")}).';
    }
    if (q.contains('akü') || q.contains('volt') || q.contains('şarj') || q.contains('alternat')) {
      return voltage == null
          ? 'Soru yanıtı: Akü/şarj voltajı henüz okunmadı.'
          : 'Soru yanıtı: Akü/sistem voltajı ${voltage.toStringAsFixed(2)} V '
              '(${voltage < 12.2 ? "düşük — şarj sistemi kontrol edilmeli" : (voltage > 15.0 ? "aşırı yüksek — konjektör kontrolü şart" : "sağlıklı aralıkta")}).';
    }
    if (q.contains('yakıt') || q.contains('lpg') || q.contains('karışım') || q.contains('tüket')) {
      final trimText = (stft != null || ltft != null)
          ? 'STFT ${stft?.toStringAsFixed(1) ?? "-"}% / LTFT ${ltft?.toStringAsFixed(1) ?? "-"}%'
          : 'yakıt trim PIDleri bu ECU tarafından yayınlanmadı';
      return 'Soru yanıtı: $trimText${hasLpg ? " (LPG toleransı ±%10)" : ""}'
          '${ecoEvaluation != null ? ", Eko Puan: ${ecoEvaluation.score}/10" : ""}.';
    }
    if (q.contains('arıza') || q.contains('parça') || q.contains('dtc') || q.contains('değiş')) {
      return dtcCodes.isEmpty
          ? 'Soru yanıtı: Kayıtlı arıza kodu bulunmuyor; yalnızca belirtiye göre kör parça değişimi yapmayın, önce sürüş esnasında sensör sapması olup olmadığını doğrulayın.'
          : 'Soru yanıtı: Kayıtlı kodlar (${dtcCodes.take(4).join(", ")}) doğrudan parça arızası değil tesisat/hava kaçağı kaynaklı olabilir; önce canlı sensör verisini ve soketleri doğrulayın.';
    }
    if (q.contains('devir') || q.contains('hız') || q.contains('yük') || q.contains('maf')) {
      return 'Soru yanıtı: Anlık Devir ${rpm?.toStringAsFixed(0) ?? "-"} RPM, '
          'Hız ${speed?.toStringAsFixed(0) ?? "-"} km/saat, '
          'Motor Yükü ${load?.toStringAsFixed(0) ?? "-"}%'
          '${maf != null ? ", MAF ${maf.toStringAsFixed(2)} g/s" : ""}.';
    }
    return 'Soru yanıtı ("$userQuestion"): Mevcut canlı telemetri verilerine göre yerel kural tabanlı değerlendirme aşağıda özetlenmiştir.';
  }
}
