/// Arızanın oluştuğu ana ait ECU Dondurulmuş Kare (Mod 02 / Freeze Frame) verisi.
class FreezeFrameSnapshot {
  const FreezeFrameSnapshot({
    this.triggerDtcCode,
    this.engineLoadPct,
    this.coolantTempC,
    this.stftPct,
    this.ltftPct,
    this.mapKpa,
    this.rpm,
    this.speedKmh,
    this.railPressureBar,
  });

  final String? triggerDtcCode;
  final double? engineLoadPct;
  final double? coolantTempC;
  final double? stftPct;
  final double? ltftPct;
  final double? mapKpa;
  final double? rpm;
  final double? speedKmh;
  final double? railPressureBar;

  bool get hasAnyMetric =>
      engineLoadPct != null ||
      coolantTempC != null ||
      stftPct != null ||
      ltftPct != null ||
      mapKpa != null ||
      rpm != null ||
      speedKmh != null ||
      railPressureBar != null;

  List<({String label, String value})> toDisplayRows() {
    final rows = <({String label, String value})>[];
    if (rpm != null) {
      rows.add((label: 'Motor Devri', value: '${rpm!.round()} RPM'));
    }
    if (speedKmh != null) {
      rows.add((label: 'Araç Hızı', value: '${speedKmh!.round()} km/saat'));
    }
    if (coolantTempC != null) {
      rows.add((label: 'Motor Suyu', value: '${coolantTempC!.round()} °C'));
    }
    if (engineLoadPct != null) {
      rows.add((label: 'Motor Yükü', value: '%${engineLoadPct!.round()}'));
    }
    if (mapKpa != null) {
      rows.add((label: 'Emme Basıncı (MAP)', value: '${mapKpa!.round()} kPa'));
    }
    if (railPressureBar != null) {
      rows.add((label: 'Yakıt Rayı Basıncı', value: '${railPressureBar!.round()} bar'));
    }
    if (stftPct != null) {
      final sign = stftPct! >= 0 ? '+' : '';
      rows.add((label: 'Kısa Yakıt Düz. (STFT)', value: '$sign${stftPct!.toStringAsFixed(1)}%'));
    }
    if (ltftPct != null) {
      final sign = ltftPct! >= 0 ? '+' : '';
      rows.add((label: 'Uzun Yakıt Düz. (LTFT)', value: '$sign${ltftPct!.toStringAsFixed(1)}%'));
    }
    return rows;
  }

  Map<String, Object?> toJsonMap() => {
        if (triggerDtcCode != null) 'triggerDtcCode': triggerDtcCode,
        if (engineLoadPct != null) 'engineLoadPct': engineLoadPct,
        if (coolantTempC != null) 'coolantTempC': coolantTempC,
        if (stftPct != null) 'stftPct': stftPct,
        if (ltftPct != null) 'ltftPct': ltftPct,
        if (mapKpa != null) 'mapKpa': mapKpa,
        if (rpm != null) 'rpm': rpm,
        if (speedKmh != null) 'speedKmh': speedKmh,
        if (railPressureBar != null) 'railPressureBar': railPressureBar,
      };
}
