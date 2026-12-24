import 'package:flutter/material.dart';

import '../../app/app_theme.dart';
import '../../app/obtik_controller.dart';
import '../../core/logging/turkish_error_formatter.dart';
import '../../core/widgets/obtik_brand_logo.dart';
import '../../obd/models/obd_connection_type.dart';
import '../../obd/models/obd_device.dart';
import '../dtc/widgets/odx_import_sheet.dart';
import '../legal/legal_disclaimer_dialog.dart';
import 'adapter_capability_report_sheet.dart';
import 'diagnostic_console_sheet.dart';

/// Gerçek OBD-II / DoIP donanım adaptörü bağlantı kurulum penceresi.
/// Varsayılan bağlantı modeli Bluetooth Classic (SPP)'dir.
/// Bağlantı başlatılmadan önce her zaman Sorumluluk Reddi kapısından geçer.
class ObdConnectionSheet extends StatefulWidget {
  const ObdConnectionSheet({
    super.key,
    required this.controller,
  });

  final ObtikController controller;

  /// Önce zorunlu Sorumluluk Reddi kapısını gösterir; Kabul Et denirse
  /// bağlantı seçim ekranını açar, Reddet denirse bağlantıyı iptal edip Ana Ekrana döner.
  static Future<void> openWithLegalGate(
    BuildContext context, {
    required ObtikController controller,
  }) async {
    final accepted = await LegalDisclaimerDialog.show(
      context,
      isConnectionGate: true,
    );
    if (!context.mounted) return;
    if (!accepted) {
      Navigator.of(context).popUntil((route) => route.isFirst);
      return;
    }

    await showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      backgroundColor: ObtikTheme.surfaceCard,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
      ),
      builder: (_) => ObdConnectionSheet(controller: controller),
    );
  }

  @override
  State<ObdConnectionSheet> createState() => _ObdConnectionSheetState();
}

class _ObdConnectionSheetState extends State<ObdConnectionSheet> {
  ObdConnectionType _channelType = ObdConnectionType.bluetoothClassic;
  List<ObdDevice> _devices = const [];
  bool _busy = false;
  bool _hasScanned = false;
  String? _errorMessage;
  ObdDevice? _lastAttemptedDevice;

  final TextEditingController _wifiIpController =
      TextEditingController(text: '192.168.0.10');
  final TextEditingController _wifiPortController =
      TextEditingController(text: '35000');

  @override
  void dispose() {
    _wifiIpController.dispose();
    _wifiPortController.dispose();
    super.dispose();
  }

  Future<void> _scanDevices() async {
    if (_busy) return;
    setState(() {
      _busy = true;
      _hasScanned = true;
      _errorMessage = null;
    });
    try {
      final found = await widget.controller.scanPhysicalDevices(
        _channelType,
        customWifiHost: _wifiIpController.text,
        customWifiPort: int.tryParse(_wifiPortController.text.trim()),
      );
      if (!mounted) return;
      setState(() => _devices = found);
    } catch (e) {
      if (!mounted) return;
      setState(() => _errorMessage = TurkishErrorFormatter.format(e));
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  Future<void> _connectDevice(ObdDevice device) async {
    if (_busy) return;
    setState(() {
      _busy = true;
      _errorMessage = null;
      _lastAttemptedDevice = device;
    });
    try {
      await widget.controller.connectPhysicalDevice(device);
      if (mounted) Navigator.of(context).pop();
    } catch (e) {
      if (!mounted) return;
      if (widget.controller.isConnected) {
        Navigator.of(context).pop();
        return;
      }
      setState(() => _errorMessage = TurkishErrorFormatter.format(e));
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  IconData _channelIcon(ObdConnectionType type) => switch (type) {
        ObdConnectionType.bluetoothClassic => Icons.bluetooth_rounded,
        ObdConnectionType.ble => Icons.bluetooth_searching_rounded,
        ObdConnectionType.wifi => Icons.wifi_rounded,
        ObdConnectionType.doipEthernet => Icons.settings_ethernet_rounded,
      };

  String _channelGuidanceText(ObdConnectionType type) => switch (type) {
        ObdConnectionType.bluetoothClassic =>
          'Varsayılan bağlantı: Önce telefonunuzun Bluetooth ayarlarından ELM327 / STN adaptörünü eşleştirin, ardından tarayın.',
        ObdConnectionType.ble =>
          'BLE (Bluetooth 4.0/5.0) adaptörleri doğrudan uygulama içinden taranır; sistem Bluetooth ayarlarından klasik eşleştirme gerekmez.',
        ObdConnectionType.wifi =>
          'Telefonu adaptörün Wi-Fi ağına bağlayın (varsayılan adres: 192.168.0.10:35000).',
        ObdConnectionType.doipEthernet =>
          'ENET / DoIP Ethernet kablosunu bağlayıp kontağı açın (ISO 13400 UDP/TCP 13400).',
      };

  @override
  Widget build(BuildContext context) {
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
              Row(
                children: [
                  const ObtikBrandLogo(size: 32, showGlow: false),
                  const SizedBox(width: 10),
                  const Expanded(
                    child: Text(
                      'OBD-II Adaptör Bağlantısı',
                      style: TextStyle(fontSize: 18, fontWeight: FontWeight.w800),
                    ),
                  ),
                  IconButton(
                    key: const Key('close_connection_sheet_button'),
                    tooltip: 'Kapat',
                    onPressed: () => Navigator.of(context).pop(),
                    icon: const Icon(Icons.close_rounded),
                  ),
                ],
              ),
              if (widget.controller.isConnected) ...[
                const SizedBox(height: 8),
                Container(
                  width: double.infinity,
                  padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
                  decoration: BoxDecoration(
                    color: ObtikTheme.emeraldMint.withValues(alpha: 0.12),
                    borderRadius: BorderRadius.circular(12),
                    border: Border.all(
                      color: ObtikTheme.emeraldMint.withValues(alpha: 0.45),
                    ),
                  ),
                  child: Row(
                    children: [
                      const Icon(
                        Icons.link_rounded,
                        size: 18,
                        color: ObtikTheme.emeraldMint,
                      ),
                      const SizedBox(width: 8),
                      Expanded(
                        child: Text(
                          'Aktif: ${widget.controller.connectionSourceBadgeLabel}',
                          style: const TextStyle(
                            fontSize: 12,
                            fontWeight: FontWeight.w700,
                            color: ObtikTheme.emeraldMint,
                          ),
                        ),
                      ),
                      TextButton.icon(
                        key: const Key('connection_sheet_disconnect_btn'),
                        style: TextButton.styleFrom(
                          foregroundColor: ObtikTheme.criticalText,
                          visualDensity: VisualDensity.compact,
                        ),
                        onPressed: _busy
                            ? null
                            : () async {
                                await widget.controller.disconnectObd();
                                if (mounted) setState(() {});
                              },
                        icon: const Icon(Icons.link_off_rounded, size: 16),
                        label: const Text('Bağlantıyı Kes'),
                      ),
                    ],
                  ),
                ),
              ],
              const SizedBox(height: 12),
              DropdownButtonFormField<ObdConnectionType>(
                key: const Key('connection_type_dropdown'),
                initialValue: _channelType,
                isExpanded: true,
                decoration: const InputDecoration(
                  labelText: 'Bağlantı Yöntemi',
                  border: OutlineInputBorder(),
                ),
                items: ObdConnectionType.values
                    .map(
                      (c) => DropdownMenuItem(
                        value: c,
                        child: Text(
                          c.labelTurkish,
                          overflow: TextOverflow.ellipsis,
                        ),
                      ),
                    )
                    .toList(),
                onChanged: _busy
                    ? null
                    : (val) {
                        if (val != null) {
                          setState(() {
                            _channelType = val;
                            if (val == ObdConnectionType.doipEthernet) {
                              _wifiIpController.text = '169.254.0.1';
                              _wifiPortController.text = '13400';
                            } else if (val == ObdConnectionType.wifi) {
                              _wifiIpController.text = '192.168.0.10';
                              _wifiPortController.text = '35000';
                            }
                            _devices = const [];
                            _hasScanned = false;
                            _errorMessage = null;
                          });
                        }
                      },
              ),
              const SizedBox(height: 10),
              Container(
                width: double.infinity,
                padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 9),
                decoration: BoxDecoration(
                  color: ObtikTheme.surfaceElevated,
                  borderRadius: BorderRadius.circular(12),
                  border: Border.all(color: ObtikTheme.borderSubtle),
                ),
                child: Row(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Icon(
                      _channelIcon(_channelType),
                      size: 18,
                      color: ObtikTheme.electricCyan,
                    ),
                    const SizedBox(width: 8),
                    Expanded(
                      child: Text(
                        _channelGuidanceText(_channelType),
                        style: const TextStyle(
                          fontSize: 11.5,
                          color: ObtikTheme.textMuted,
                          height: 1.35,
                        ),
                      ),
                    ),
                  ],
                ),
              ),
              const SizedBox(height: 12),
              if (_channelType == ObdConnectionType.wifi ||
                  _channelType == ObdConnectionType.doipEthernet) ...[
                Row(
                  children: [
                    Expanded(
                      flex: 3,
                      child: TextField(
                        key: const Key('wifi_ip_input'),
                        controller: _wifiIpController,
                        enabled: !_busy,
                        decoration: InputDecoration(
                          labelText: _channelType == ObdConnectionType.doipEthernet
                              ? 'DoIP Geçit IP Adresi'
                              : 'Wi-Fi IP Adresi',
                          hintText: _channelType == ObdConnectionType.doipEthernet
                              ? '169.254.0.1'
                              : '192.168.0.10',
                        ),
                      ),
                    ),
                    const SizedBox(width: 8),
                    Expanded(
                      flex: 2,
                      child: TextField(
                        key: const Key('wifi_port_input'),
                        controller: _wifiPortController,
                        enabled: !_busy,
                        keyboardType: TextInputType.number,
                        decoration: InputDecoration(
                          labelText: 'Port',
                          hintText: _channelType == ObdConnectionType.doipEthernet
                              ? '13400'
                              : '35000',
                        ),
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 10),
              ],
              SizedBox(
                width: double.infinity,
                child: FilledButton.icon(
                  key: const Key('scan_devices_button'),
                  onPressed: _busy ? null : _scanDevices,
                  icon: const Icon(Icons.search_rounded),
                  label: Text(
                    switch (_channelType) {
                      ObdConnectionType.bluetoothClassic =>
                        'Eşleşmiş Bluetooth Cihazlarını Tara',
                      ObdConnectionType.ble => 'BLE Adaptörlerini Tara',
                      ObdConnectionType.wifi => 'Wi-Fi Adaptörünü Hazırla',
                      ObdConnectionType.doipEthernet =>
                        'DoIP Araç Geçidi Ara (UDP 13400)',
                    },
                  ),
                ),
              ),
              const SizedBox(height: 8),
              if (_devices.isEmpty && _hasScanned && !_busy)
                Container(
                  width: double.infinity,
                  padding: const EdgeInsets.all(12),
                  decoration: BoxDecoration(
                    color: ObtikTheme.surfaceElevated,
                    borderRadius: BorderRadius.circular(12),
                    border: Border.all(color: ObtikTheme.borderSubtle),
                  ),
                  child: Text(
                    switch (_channelType) {
                      ObdConnectionType.bluetoothClassic =>
                        'Eşleşmiş cihaz bulunamadı. Lütfen önce telefonunuzun Bluetooth ayarlarından ELM327 adaptörünü eşleştirin.',
                      ObdConnectionType.ble =>
                        'Yakında BLE OBD-II adaptörü bulunamadı. Adaptörün takılı ve kontağın açık olduğundan emin olun; iOS ayarlarından klasik eşleştirme yapmayın.',
                      ObdConnectionType.wifi =>
                        'Wi-Fi OBD ağına bağlı olduğunuzdan emin olun (varsayılan 192.168.0.10:35000).',
                      ObdConnectionType.doipEthernet =>
                        'ENET / DoIP Ethernet adaptörünün bağlı ve aracın kontağının açık olduğundan emin olun (ISO 13400 UDP/TCP 13400).',
                    },
                    style: const TextStyle(
                      fontSize: 12,
                      color: ObtikTheme.textMuted,
                      height: 1.4,
                    ),
                  ),
                ),
              ..._devices.map(
                (d) => Card(
                  margin: const EdgeInsets.only(bottom: 8),
                  child: ListTile(
                    leading: Icon(
                      _channelIcon(d.connectionType),
                      color: ObtikTheme.electricCyan,
                    ),
                    title: Text(
                      d.name,
                      style: const TextStyle(fontWeight: FontWeight.w700),
                    ),
                    subtitle: Text(
                      d.isPaired ? '${d.address} • Eşleşmiş' : d.address,
                      style: const TextStyle(fontSize: 12),
                    ),
                    trailing: const Chip(
                      visualDensity: VisualDensity.compact,
                      label: Text(
                        'Bağlan',
                        style: TextStyle(
                          fontSize: 11.5,
                          fontWeight: FontWeight.w700,
                        ),
                      ),
                    ),
                    onTap: _busy ? null : () => _connectDevice(d),
                  ),
                ),
              ),
              if (_busy) ...[
                const SizedBox(height: 12),
                AnimatedBuilder(
                  animation: widget.controller,
                  builder: (context, _) {
                    final prog = widget.controller.adapterTestProgress;
                    final statusText = prog != null
                        ? 'İlk kez görülen adaptör komut yetenekleri ölçülüyor (${prog.$1}/${prog.$2} • ${prog.$3})...'
                        : widget.controller.obdStatus.messageTurkish;
                    return Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        LinearProgressIndicator(
                          value: prog != null && prog.$2 > 0
                              ? prog.$1 / prog.$2
                              : null,
                          color: ObtikTheme.electricCyan,
                        ),
                        const SizedBox(height: 6),
                        Text(
                          statusText.isNotEmpty
                              ? statusText
                              : 'Adaptör aranıyor / ECU el sıkışması yapılıyor...',
                          style: const TextStyle(
                            fontSize: 12,
                            color: ObtikTheme.textMuted,
                          ),
                        ),
                      ],
                    );
                  },
                ),
              ],
              if (widget.controller.activeAdapterQuality != null) ...[
                const SizedBox(height: 12),
                _buildAdapterHealthCard(
                  widget.controller.activeAdapterQuality!,
                ),
              ],
              const SizedBox(height: 10),
              Wrap(
                spacing: 8,
                runSpacing: 8,
                children: [
                  OutlinedButton.icon(
                    key: const Key('open_adapter_capability_report_btn'),
                    onPressed: () => AdapterCapabilityReportSheet.show(
                      context,
                      controller: widget.controller,
                    ),
                    icon: const Icon(Icons.verified_user_outlined, size: 17),
                    label: const Text('Adaptör Yetenek Testi'),
                  ),
                  OutlinedButton.icon(
                    key: const Key('open_diagnostic_console_btn'),
                    onPressed: () => DiagnosticConsoleSheet.show(
                      context,
                      controller: widget.controller,
                    ),
                    icon: const Icon(Icons.terminal_rounded, size: 17),
                    label: const Text('TX/RX Konsolu'),
                  ),
                  OutlinedButton.icon(
                    key: const Key('open_odx_import_from_connect_btn'),
                    onPressed: () => OdxImportSheet.show(
                      context,
                      controller: widget.controller,
                    ),
                    icon: const Icon(Icons.folder_zip_outlined, size: 17),
                    label: const Text('ODX / PDX İçe Aktar'),
                  ),
                ],
              ),
              if (_errorMessage != null && !widget.controller.isConnected) ...[
                const SizedBox(height: 10),
                Container(
                  width: double.infinity,
                  padding: const EdgeInsets.all(10),
                  decoration: BoxDecoration(
                    color: ObtikTheme.criticalRed.withValues(alpha: 0.12),
                    borderRadius: BorderRadius.circular(12),
                    border: Border.all(
                      color: ObtikTheme.criticalText.withValues(alpha: 0.45),
                    ),
                  ),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        _errorMessage!,
                        style: const TextStyle(
                          color: ObtikTheme.criticalText,
                          fontSize: 12.5,
                        ),
                      ),
                      if (_lastAttemptedDevice != null && !_busy) ...[
                        const SizedBox(height: 8),
                        OutlinedButton.icon(
                          key: const Key('retry_connect_device_button'),
                          onPressed: () =>
                              _connectDevice(_lastAttemptedDevice!),
                          icon: const Icon(Icons.refresh_rounded, size: 16),
                          label: const Text('Tekrar Bağlan'),
                        ),
                      ],
                    ],
                  ),
                ),
              ],
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildAdapterHealthCard(dynamic quality) {
    final bool healthy = quality.isHealthy as bool;
    final color =
        healthy ? ObtikTheme.emeraldMint : ObtikTheme.warningAmber;
    final recs = quality.recommendationsTurkish as List<String>;
    return Container(
      key: const Key('adapter_health_card'),
      width: double.infinity,
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(
        color: color.withValues(alpha: 0.1),
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: color.withValues(alpha: 0.5)),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            quality.summaryTurkish as String,
            style: TextStyle(
              color: color,
              fontWeight: FontWeight.w800,
              fontSize: 12.5,
            ),
          ),
          const SizedBox(height: 4),
          Text(
            'Yanıt Gecikmesi: ${quality.averageLatencyMs} ms',
            style: const TextStyle(
              fontSize: 11.5,
              color: ObtikTheme.textMuted,
            ),
          ),
          for (final rec in recs) ...[
            const SizedBox(height: 4),
            Text(
              '• $rec',
              style: const TextStyle(fontSize: 11.5, height: 1.35),
            ),
          ],
        ],
      ),
    );
  }
}
