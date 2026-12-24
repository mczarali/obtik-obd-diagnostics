import 'package:flutter/material.dart';

import '../../../app/app_theme.dart';
import '../../../app/obtik_controller.dart';
import '../../../core/widgets/obtik_brand_logo.dart';
import '../../app_update/models/app_update_models.dart';
import '../../app_update/widgets/app_update_sheet.dart';
import 'fuel_price_tile.dart';
import '../fuel_price_service.dart';

/// Sol üstteki Ayarlar ve Türkiye akaryakıt fiyatları yönetim penceresi.
class FuelSettingsSheet extends StatefulWidget {
  const FuelSettingsSheet({
    super.key,
    required this.controller,
  });

  final ObtikController controller;

  static Future<void> show(
    BuildContext context, {
    required ObtikController controller,
  }) {
    return showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      backgroundColor: ObtikTheme.surfaceCard,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
      ),
      builder: (_) => FuelSettingsSheet(controller: controller),
    );
  }

  @override
  State<FuelSettingsSheet> createState() => _FuelSettingsSheetState();
}

class _FuelSettingsSheetState extends State<FuelSettingsSheet> {
  String? _statusNote;

  Future<void> _onRefreshPressed() async {
    final msg = await widget.controller.refreshFuelPricesFromInternet();
    if (!mounted) return;
    setState(() => _statusNote = msg);
  }

  Future<void> _promptManualPrice(FuelType type, double currentValue) async {
    final textController = TextEditingController(
      text: currentValue.toStringAsFixed(2),
    );
    try {
      String? errorText;

      final saved = await showDialog<double>(
        context: context,
        builder: (ctx) => StatefulBuilder(
          builder: (ctx, setDialogState) => AlertDialog(
            backgroundColor: ObtikTheme.surfaceElevated,
            title: Text('${type.labelTurkish} Pompa Fiyatı (TL/L)'),
            content: TextField(
              key: Key('manual_price_input_${type.name}'),
              controller: textController,
              autofocus: true,
              keyboardType:
                  const TextInputType.numberWithOptions(decimal: true),
              decoration: InputDecoration(
                labelText: 'Birim Fiyat (TL)',
                hintText: 'Örn: 45,30',
                errorText: errorText,
                border: const OutlineInputBorder(),
              ),
            ),
            actions: [
              TextButton(
                onPressed: () => Navigator.of(ctx).pop(),
                child: const Text('Vazgeç'),
              ),
              FilledButton(
                key: const Key('manual_price_save_button'),
                onPressed: () {
                  final normalized =
                      textController.text.replaceAll(',', '.').trim();
                  final parsed = double.tryParse(normalized);
                  if (parsed == null || parsed <= 0 || parsed > 500) {
                    setDialogState(() {
                      errorText = 'Geçerli bir litre fiyatı girin (0–500 TL).';
                    });
                    return;
                  }
                  Navigator.of(ctx).pop(parsed);
                },
                child: const Text('Kaydet'),
              ),
            ],
          ),
        ),
      );

      if (saved != null) {
        await widget.controller.updateManualFuelPrice(
          fuelType: type,
          priceTl: saved,
        );
        if (!mounted) return;
        setState(() {
          _statusNote =
              '${type.labelTurkish} fiyatı elle ${saved.toStringAsFixed(2)} TL olarak ayarlandı.';
        });
      }
    } finally {
      WidgetsBinding.instance.addPostFrameCallback((_) {
        textController.dispose();
      });
    }
  }

  Future<void> _promptApiKey() async {
    final keyController = TextEditingController();
    try {
      String? err;
      final entered = await showDialog<String>(
        context: context,
        builder: (ctx) => StatefulBuilder(
          builder: (ctx, setDialogState) => AlertDialog(
            backgroundColor: ObtikTheme.surfaceElevated,
            title: const Text('Yapay Zekâ API Anahtarı'),
            content: TextField(
              key: const Key('ai_api_key_input'),
              controller: keyController,
              obscureText: true,
              decoration: InputDecoration(
                labelText: 'API Anahtarı',
                hintText: 'Şifreli depoda güvenle saklanır',
                errorText: err,
              ),
            ),
            actions: [
              TextButton(
                onPressed: () => Navigator.of(ctx).pop(),
                child: const Text('Vazgeç'),
              ),
              FilledButton(
                key: const Key('ai_api_key_save_button'),
                onPressed: () {
                  final val = keyController.text.trim();
                  if (val.isEmpty) {
                    setDialogState(() => err = 'API anahtarı boş bırakılamaz.');
                    return;
                  }
                  Navigator.of(ctx).pop(val);
                },
                child: const Text('Şifreli Kaydet'),
              ),
            ],
          ),
        ),
      );
      if (entered != null) {
        await widget.controller.saveAiApiKey(entered);
        if (!mounted) return;
        setState(() {
          _statusNote = 'Yapay zekâ API anahtarı şifreli depoya kaydedildi.';
        });
      }
    } finally {
      WidgetsBinding.instance.addPostFrameCallback((_) {
        keyController.dispose();
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    return AnimatedBuilder(
      animation: widget.controller,
      builder: (context, _) {
        final prices = widget.controller.fuelPrices;
        final refreshing = widget.controller.isFuelRefreshing;
        final aiCfg = widget.controller.aiConfig;

        return SafeArea(
          child: Padding(
            padding: EdgeInsets.fromLTRB(
              20,
              16,
              20,
              MediaQuery.of(context).viewInsets.bottom + 20,
            ),
            child: SingleChildScrollView(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                mainAxisSize: MainAxisSize.min,
                children: [
                  Center(
                    child: Container(
                      width: 42,
                      height: 4,
                      decoration: BoxDecoration(
                        color: ObtikTheme.textMuted.withValues(alpha: 0.4),
                        borderRadius: BorderRadius.circular(2),
                      ),
                    ),
                  ),
                  const SizedBox(height: 14),
                  Row(
                    children: [
                      const Expanded(
                        child: Text(
                          'Ayarlar ve Yakıt Fiyatları',
                          style: TextStyle(
                            fontSize: 18,
                            fontWeight: FontWeight.w800,
                          ),
                        ),
                      ),
                      FilledButton.icon(
                        key: const Key('fuel_refresh_button'),
                        onPressed: refreshing ? null : _onRefreshPressed,
                        icon: refreshing
                            ? const SizedBox(
                                width: 14,
                                height: 14,
                                child: CircularProgressIndicator(strokeWidth: 2),
                              )
                            : const Icon(Icons.refresh_rounded, size: 18),
                        label: const Text('Güncelle'),
                      ),
                      const SizedBox(width: 4),
                      IconButton(
                        key: const Key('close_fuel_settings_button'),
                        tooltip: 'Kapat',
                        onPressed: () => Navigator.of(context).pop(),
                        icon: const Icon(Icons.close_rounded),
                      ),
                    ],
                  ),
                  const SizedBox(height: 6),
                  const Text(
                    'İstasyon pompanıza göre değiştirmek istediğiniz yakıt kartına dokunarak elle fiyat girebilirsiniz.',
                    style: TextStyle(
                      fontSize: 12.5,
                      color: ObtikTheme.textMuted,
                    ),
                  ),
                  const SizedBox(height: 14),
                  FuelPriceTile(
                    key: const Key('fuel_tile_benzin'),
                    fuelType: FuelType.benzin,
                    priceTl: prices.benzinTl,
                    isManual: prices.isManualBenzin,
                    accentColor: ObtikTheme.warningAmber,
                    onTap: () =>
                        _promptManualPrice(FuelType.benzin, prices.benzinTl),
                  ),
                  const SizedBox(height: 8),
                  FuelPriceTile(
                    key: const Key('fuel_tile_motorin'),
                    fuelType: FuelType.motorin,
                    priceTl: prices.motorinTl,
                    isManual: prices.isManualMotorin,
                    accentColor: ObtikTheme.electricCyan,
                    onTap: () =>
                        _promptManualPrice(FuelType.motorin, prices.motorinTl),
                  ),
                  const SizedBox(height: 8),
                  FuelPriceTile(
                    key: const Key('fuel_tile_lpg'),
                    fuelType: FuelType.lpg,
                    priceTl: prices.lpgTl,
                    isManual: prices.isManualLpg,
                    accentColor: ObtikTheme.emeraldMint,
                    onTap: () => _promptManualPrice(FuelType.lpg, prices.lpgTl),
                  ),
                  if (_statusNote != null) ...[
                    const SizedBox(height: 10),
                    Container(
                      width: double.infinity,
                      padding: const EdgeInsets.all(10),
                      decoration: BoxDecoration(
                        color: ObtikTheme.obsidianBg,
                        borderRadius: BorderRadius.circular(10),
                        border: Border.all(
                          color: ObtikTheme.electricCyan.withValues(alpha: 0.4),
                        ),
                      ),
                      child: Text(
                        _statusNote!,
                        style: const TextStyle(
                          fontSize: 12,
                          color: ObtikTheme.electricCyan,
                        ),
                      ),
                    ),
                  ],
                  const SizedBox(height: 16),
                  const Divider(color: Color(0xFF23324D)),
                  const SizedBox(height: 10),
                  const Text(
                    'Sistem ve Yapay Zekâ Güvenliği',
                    style: TextStyle(
                      fontSize: 14,
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                  const SizedBox(height: 6),
                  Text(
                    'API Anahtarı: ${aiCfg?.hasApiKey == true ? "Şifreli Depoda (${aiCfg!.maskedApiKey})" : "Tanımlı Değil"}',
                    style: const TextStyle(
                      fontSize: 12,
                      color: ObtikTheme.textMuted,
                    ),
                  ),
                  Text(
                    'Aynalı Görünüm (HUD): ${widget.controller.hudMirrorEnabled ? "Açık" : "Kapalı"}',
                    style: const TextStyle(
                      fontSize: 12,
                      color: ObtikTheme.textMuted,
                    ),
                  ),
                  const SizedBox(height: 10),
                  Wrap(
                    spacing: 8,
                    runSpacing: 8,
                    children: [
                      OutlinedButton.icon(
                        key: const Key('fuel_settings_set_api_key_button'),
                        onPressed: _promptApiKey,
                        icon: const Icon(Icons.key_rounded, size: 17),
                        label: Text(
                          aiCfg?.hasApiKey == true
                              ? 'API Anahtarını Değiştir'
                              : 'API Anahtarı Gir',
                        ),
                      ),
                      if (aiCfg?.hasApiKey == true)
                        OutlinedButton.icon(
                          key: const Key('fuel_settings_clear_api_key_button'),
                          style: OutlinedButton.styleFrom(
                            foregroundColor: ObtikTheme.criticalText,
                            side: const BorderSide(
                              color: ObtikTheme.criticalText,
                            ),
                          ),
                          onPressed: () async {
                            await widget.controller.clearAiApiKey();
                            if (!mounted) return;
                            setState(() {
                              _statusNote =
                                  'Yapay zekâ API anahtarı güvenli depodan silindi.';
                            });
                          },
                          icon: const Icon(Icons.delete_outline_rounded,
                              size: 17),
                          label: const Text('Anahtarı Sil'),
                        ),
                    ],
                  ),
                  const SizedBox(height: 16),
                  const Divider(color: Color(0xFF23324D)),
                  const SizedBox(height: 10),
                  Container(
                    key: const Key('settings_about_obtik_card'),
                    padding: const EdgeInsets.all(12),
                    decoration: BoxDecoration(
                      color: ObtikTheme.surfaceElevated,
                      borderRadius: BorderRadius.circular(14),
                      border: Border.all(color: ObtikTheme.borderSubtle),
                    ),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Row(
                          children: [
                            const ObtikBrandLogo(size: 38, showGlow: false),
                            const SizedBox(width: 12),
                            Expanded(
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  const Text(
                                    ObtikBrand.fullAppName,
                                    style: TextStyle(
                                      fontSize: 13,
                                      fontWeight: FontWeight.w800,
                                    ),
                                  ),
                                  const SizedBox(height: 2),
                                  Text(
                                    '${ObtikBrand.signature} • Sürüm ${widget.controller.installedAppVersion.displayLabel}',
                                    key: const Key('settings_installed_version_text'),
                                    style: const TextStyle(
                                      fontSize: 11,
                                      color: ObtikTheme.textMuted,
                                    ),
                                  ),
                                ],
                              ),
                            ),
                          ],
                        ),
                        const SizedBox(height: 10),
                        Wrap(
                          spacing: 8,
                          runSpacing: 8,
                          children: [
                            OutlinedButton.icon(
                              key: const Key('settings_check_updates_button'),
                              onPressed: widget.controller.updateState.phase ==
                                      AppUpdatePhase.checking
                                  ? null
                                  : () async {
                                      final res = await widget.controller
                                          .checkForUpdates(silent: false);
                                      if (!mounted) return;
                                      setState(() {
                                        _statusNote = res.statusMessageTurkish;
                                      });
                                    },
                              icon: widget.controller.updateState.phase ==
                                      AppUpdatePhase.checking
                                  ? const SizedBox(
                                      width: 14,
                                      height: 14,
                                      child: CircularProgressIndicator(
                                        strokeWidth: 2,
                                      ),
                                    )
                                  : const Icon(
                                      Icons.system_update_alt_rounded,
                                      size: 16,
                                    ),
                              label: const Text('Güncellemeleri Denetle'),
                            ),
                            if (widget.controller.hasAvailableUpdate)
                              FilledButton.icon(
                                key: const Key(
                                  'settings_open_update_sheet_button',
                                ),
                                style: FilledButton.styleFrom(
                                  backgroundColor: ObtikTheme.emeraldMint,
                                  foregroundColor: ObtikTheme.obsidianBg,
                                ),
                                onPressed: () => AppUpdateSheet.show(
                                  context,
                                  controller: widget.controller,
                                  autoStartDownload: true,
                                ),
                                icon: const Icon(
                                  Icons.download_rounded,
                                  size: 16,
                                ),
                                label: Text(
                                  'Güncelle (${widget.controller.availableUpdate!.displayVersion})',
                                ),
                              ),
                          ],
                        ),
                      ],
                    ),
                  ),
                ],
              ),
            ),
          ),
        );
      },
    );
  }
}
