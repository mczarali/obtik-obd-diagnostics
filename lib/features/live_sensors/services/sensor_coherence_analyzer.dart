import '../models/live_sensor_models.dart';

/// Tekil sensör devre arızaları, çapraz fiziksel tutarlılık kontrolleri,
/// donmuş okuma ve OBD-LPG veri yolu çakışma algılayıcısı (sıfır API maliyeti).
class SensorCoherenceAnalyzer {
  SensorCoherenceAnalyzer({this.historyWindow = 8});

  final int historyWindow;

  final Map<String, List<double>> _history = <String, List<double>>{};
  final List<double> _rpmHistory = <double>[];
  final List<double> _speedHistory = <double>[];
  final List<bool> _recentTransportOutcomes = <bool>[]; // true = error/mismatch
  int _consecutiveTransportErrors = 0;

  bool _lpgBusBackoffActive = false;
  int _recommendedInterPidDelayMs = 20;

  bool get lpgBusBackoffActive => _lpgBusBackoffActive;
  int get recommendedInterPidDelayMs => _recommendedInterPidDelayMs;

  void reset() {
    _history.clear();
    _rpmHistory.clear();
    _speedHistory.clear();
    _recentTransportOutcomes.clear();
    _consecutiveTransportErrors = 0;
    _lpgBusBackoffActive = false;
    _recommendedInterPidDelayMs = 20;
  }

  /// Son 20 komutluk pencerede OBD veri yolu sağlığını ve LPG çakışmasını izler.
  void recordCommandOutcome({
    required bool hasErrorOrMismatch,
    required bool hasLpg,
  }) {
    _recentTransportOutcomes.add(hasErrorOrMismatch);
    if (_recentTransportOutcomes.length > 20) {
      _recentTransportOutcomes.removeAt(0);
    }
    if (hasErrorOrMismatch) {
      _consecutiveTransportErrors++;
    } else {
      _consecutiveTransportErrors = 0;
    }

    if (!hasLpg) {
      _lpgBusBackoffActive = false;
      _recommendedInterPidDelayMs = 20;
      return;
    }

    final errorCount = _recentTransportOutcomes.where((e) => e).length;
    if (_consecutiveTransportErrors >= 3 ||
        (_recentTransportOutcomes.length >= 10 && errorCount >= 5)) {
      _lpgBusBackoffActive = true;
      _recommendedInterPidDelayMs =
          _recommendedInterPidDelayMs >= 150 ? 250 : 150;
    } else if (_recentTransportOutcomes.length >= 20 && errorCount <= 1) {
      _lpgBusBackoffActive = false;
      _recommendedInterPidDelayMs = 20;
    }
  }

  /// Anlık tur ölçümlerini değerlendirip donanım/fiziksel tutarlılık uyarılarını döner.
  List<CoherenceAlert> analyzeTick({
    required Map<String, double> values,
    required PowertrainCalibrationClass powertrain,
    required bool isTurbo,
    required bool hasLpg,
  }) {
    final alerts = <CoherenceAlert>[];

    // Geçmiş halkalarını güncelle
    values.forEach((pid, val) {
      final list = _history.putIfAbsent(pid, () => <double>[]);
      list.add(val);
      if (list.length > historyWindow) {
        list.removeAt(0);
      }
    });

    final rpm = values['010C'];
    final speed = values['010D'];
    if (rpm != null) {
      _rpmHistory.add(rpm);
      if (_rpmHistory.length > historyWindow) _rpmHistory.removeAt(0);
    }
    if (speed != null) {
      _speedHistory.add(speed);
      if (_speedHistory.length > historyWindow) _speedHistory.removeAt(0);
    }

    // 1. Elektrik / Açık-Kısa Devre Kontrolleri
    final coolant = values['0105'];
    if (coolant != null && (coolant <= -38 || coolant >= 140)) {
      alerts.add(
        const CoherenceAlert(
          code: 'coolantSensorCircuit',
          pidHex: '0105',
          isCritical: true,
          titleTurkish: 'Motor Suyu Sensörü Devre Hatası',
          detailTurkish:
              'Motor suyu sıcaklığı uç değer (${'-40 °C / 215 °C'}) okuyor; sensör fişi çıkık veya kablo kopuk olabilir.',
        ),
      );
    }

    final iat = values['010F'];
    if (iat != null && (iat <= -38 || iat >= 115)) {
      alerts.add(
        const CoherenceAlert(
          code: 'iatSensorCircuit',
          pidHex: '010F',
          isCritical: false,
          titleTurkish: 'Emme Havası Sensörü (IAT) Hatası',
          detailTurkish:
              'Emme havası sıcaklık sensörü açık veya kısa devre aralığında okuma bildiriyor.',
        ),
      );
    }

    final maf = values['0110'];
    if (maf != null && rpm != null && rpm > 500 && (maf <= 0.0 || maf >= 650)) {
      alerts.add(
        const CoherenceAlert(
          code: 'mafSensorFault',
          pidHex: '0110',
          isCritical: true,
          titleTurkish: 'MAF Sensörü Okuma Anomalisi',
          detailTurkish:
              'Motor çalışırken MAF hava akışı sıfır veya aşırı uç değer okuyor; soket ve sensörü kontrol edin.',
        ),
      );
    }

    final rail = values['0123'];
    if (rail != null && rpm != null && rpm > 500 && (rail <= 5 || rail >= 2800)) {
      alerts.add(
        const CoherenceAlert(
          code: 'railPressureCircuit',
          pidHex: '0123',
          isCritical: true,
          titleTurkish: 'Yakıt Rayı Basınç Sensörü Anomalisi',
          detailTurkish:
              'Motor çalışırken yakıt rayı basıncı fiziksel sınır dışında okunuyor.',
        ),
      );
    }

    // 2. Akü ve Şarj Tutarlılığı
    final volt = values['0142'];
    if (volt != null) {
      if (volt < 11.8) {
        alerts.add(
          const CoherenceAlert(
            code: 'lowBatteryCritical',
            pidHex: '0142',
            isCritical: true,
            titleTurkish: 'Kritik Düşük Akü / Şarj Gerilimi (<11.8 V)',
            detailTurkish:
                'Önce alternatör şarj çıkışı ölçülmelidir. Bu şekilde sürüş elektrik kesintisine ve yolda kalmaya yol açabilir.',
          ),
        );
      } else if (rpm != null && rpm > 500 && volt < 13.0) {
        alerts.add(
          const CoherenceAlert(
            code: 'alternatorLowCharge',
            pidHex: '0142',
            isCritical: false,
            titleTurkish: 'Alternatör Şarj Voltajı Düşük (<13.0 V)',
            detailTurkish:
                'Motor çalışırken şarj voltajı yetersiz; akü değiştirmeden önce alternatör ve kayış gerginliğini kontrol ettirin.',
          ),
        );
      } else if (volt > 15.0) {
        alerts.add(
          const CoherenceAlert(
            code: 'overvoltageCritical',
            pidHex: '0142',
            isCritical: true,
            titleTurkish: 'Kritik Aşırı Şarj Voltajı (>15.0 V)',
            detailTurkish:
                'Alternatör konjektörü arızalı olabilir; aşırı voltaj araç elektronik beyinlerine zarar verebilir.',
          ),
        );
      }
    }

    // 3. Çapraz Fiziksel Tutarlılık Kontrolleri
    final ambient = values['0146'];
    if (iat != null && ambient != null && iat < ambient - 8) {
      alerts.add(
        const CoherenceAlert(
          code: 'iatAmbientMismatch',
          pidHex: '010F',
          isCritical: false,
          titleTurkish: 'Emme ve Ortam Sıcaklığı Uyuşmazlığı',
          detailTurkish:
              'Emme havası sıcaklığı dış ortamdan belirgin biçimde düşük okunuyor; IAT kalibrasyon kayması olabilir.',
        ),
      );
    }

    final map = values['010B'];
    final baro = values['0133'];
    if (map != null && baro != null) {
      if (rpm != null && rpm == 0 && (map - baro).abs() > 8) {
        alerts.add(
          const CoherenceAlert(
            code: 'mapBaroOffsetFault',
            pidHex: '010B',
            isCritical: false,
            titleTurkish: 'MAP Sensörü Ofset Sapması',
            detailTurkish:
                'Motor durgunken emme basıncı atmosfer basıncıyla örtüşmüyor; MAP sensörü veya hortumu kontrol edilmeli.',
          ),
        );
      } else if (!isTurbo && map > baro + 6) {
        alerts.add(
          const CoherenceAlert(
            code: 'naBoostAnomaly',
            pidHex: '010B',
            isCritical: false,
            titleTurkish: 'Atmosferik Motorda Aşırı Basınç Okuması',
            detailTurkish:
                'MAP değeri atmosfer basıncını aşıyor; MAP sensörü sapması veya yanlış motor profili seçimi olabilir.',
          ),
        );
      }
    }

    final runtimeSec = values['011F'];
    if (runtimeSec != null &&
        runtimeSec >= 600 &&
        speed != null &&
        speed >= 40 &&
        coolant != null &&
        coolant < 72 &&
        powertrain != PowertrainCalibrationClass.electric) {
      alerts.add(
        const CoherenceAlert(
          code: 'thermostatStuckOpen',
          pidHex: '0105',
          isCritical: false,
          titleTurkish: 'Termostat Açık Kalmış Olabilir',
          detailTurkish:
              '10 dakikanın üzerinde yol alımına rağmen motor suyu sıcaklığı 72 °C altında kalıyor.',
        ),
      );
    }

    // 4. Donmuş Sensör ve OBD-LPG Veri Yolu Çakışması
    if (_rpmHistory.length >= 6) {
      final rpmSpan =
          _rpmHistory.reduce((a, b) => a > b ? a : b) -
          _rpmHistory.reduce((a, b) => a < b ? a : b);
      if (rpmSpan >= 250) {
        for (final pid in const ['0104', '0106', '010B', '0110', '0114']) {
          final series = _history[pid];
          if (series != null && series.length >= 6) {
            final minV = series.reduce((a, b) => a < b ? a : b);
            final maxV = series.reduce((a, b) => a > b ? a : b);
            if ((maxV - minV).abs() < 0.0001) {
              alerts.add(
                CoherenceAlert(
                  code: 'frozenPid_$pid',
                  pidHex: pid,
                  isCritical: false,
                  isLpgBusCollision: hasLpg,
                  titleTurkish: 'Donmuş Sensör Okuması ($pid)',
                  detailTurkish: hasLpg
                      ? 'Motor devri değiştiği halde bu sensör sabit değer veriyor. OBD bağlantılı LPG kitiniz veri yolunu meşgul ediyor olabilir.'
                      : 'Motor devri değiştiği halde bu sensör sabit değerde takılı görünüyor.',
                ),
              );
              break;
            }
          }
        }
      }
    }

    if (_lpgBusBackoffActive && hasLpg) {
      alerts.add(
        const CoherenceAlert(
          code: 'lpgObdBusCollision',
          pidHex: 'OBD',
          isCritical: false,
          isLpgBusCollision: true,
          titleTurkish: 'OBD-LPG Veri Yolu Çakışması Algılandı',
          detailTurkish:
              'LPG sisteminizin OBD bağlantısı ile tarayıcı arasında veri yolu çakışması algılandı. Stabilite için okuma hızı otomatik yavaşlatıldı; donma sürerse LPG OBD bağlantısının geçici ayrılması önerilir.',
        ),
      );
    }

    return alerts;
  }
}
