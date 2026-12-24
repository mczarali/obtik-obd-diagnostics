import 'package:flutter/material.dart';

import '../../../app/app_theme.dart';
import '../../../app/obtik_controller.dart';
import '../models/odx_import_models.dart';

/// Mevcut Obtik arayüzü içinden çevrimdışı `.odx` / `.pdx` teşhis tanım
/// paketlerini güvenli `Isolate` ayrıştırıcısıyla içe aktarma ve yönetme penceresi.
class OdxImportSheet extends StatefulWidget {
  const OdxImportSheet({
    super.key,
    required this.controller,
  });

  final ObtikController controller;

  static Future<void> show(
    BuildContext context, {
    required ObtikController controller,
  }) async {
    await showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      backgroundColor: ObtikTheme.surfaceCard,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
      ),
      builder: (_) => FractionallySizedBox(
        heightFactor: 0.82,
        child: OdxImportSheet(controller: controller),
      ),
    );
  }

  @override
  State<OdxImportSheet> createState() => _OdxImportSheetState();
}

class _OdxImportSheetState extends State<OdxImportSheet> {
  final TextEditingController _pathController = TextEditingController();
  bool _busy = false;
  String? _statusMessage;
  bool _isError = false;

  @override
  void dispose() {
    _pathController.dispose();
    super.dispose();
  }

  Future<void> _pickFromDevice() async {
    if (_busy) return;
    setState(() {
      _busy = true;
      _statusMessage = null;
      _isError = false;
    });
    try {
      final bundle = await widget.controller.pickAndImportOdxPdxFile();
      if (!mounted) return;
      if (bundle == null) {
        setState(() => _statusMessage = 'Dosya seçimi iptal edildi.');
      } else {
        setState(() {
          _statusMessage =
              '${bundle.sourceFileName} içe aktarıldı (${bundle.dtcs.length} DTC, ${bundle.dids.length} DID).';
        });
      }
    } on OdxSecurityException catch (e) {
      if (!mounted) return;
      setState(() {
        _isError = true;
        _statusMessage = 'Güvenlik engeli: ${e.messageTurkish}';
      });
    } catch (e) {
      if (!mounted) return;
      setState(() {
        _isError = true;
        _statusMessage = 'ODX/PDX içe aktarılamadı: $e';
      });
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  Future<void> _importFromPath() async {
    if (_busy) return;
    final path = _pathController.text.trim();
    if (path.isEmpty) {
      setState(() {
        _isError = true;
        _statusMessage = 'Lütfen geçerli bir .odx veya .pdx dosya yolu girin.';
      });
      return;
    }
    setState(() {
      _busy = true;
      _statusMessage = null;
      _isError = false;
    });
    try {
      final bundle = await widget.controller.importOdxPdxFile(path);
      if (!mounted) return;
      _pathController.clear();
      setState(() {
        _statusMessage =
            '${bundle.sourceFileName} başarıyla yüklendi (${bundle.dtcs.length} DTC, ${bundle.dids.length} DID).';
      });
    } on OdxSecurityException catch (e) {
      if (!mounted) return;
      setState(() {
        _isError = true;
        _statusMessage = 'Güvenlik engeli: ${e.messageTurkish}';
      });
    } catch (e) {
      if (!mounted) return;
      setState(() {
        _isError = true;
        _statusMessage = 'ODX/PDX yüklenemedi: $e';
      });
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    return AnimatedBuilder(
      animation: widget.controller,
      builder: (context, _) {
        final bundles = widget.controller.odxOverlay.bundles;
        return SafeArea(
          child: Column(
            children: [
              Padding(
                padding: const EdgeInsets.fromLTRB(20, 16, 12, 8),
                child: Row(
                  children: [
                    const Icon(
                      Icons.folder_zip_outlined,
                      color: ObtikTheme.electricCyan,
                    ),
                    const SizedBox(width: 10),
                    const Expanded(
                      child: Text(
                        'ODX / PDX Teşhis Tanım İçe Aktarma',
                        style: TextStyle(
                          fontSize: 16,
                          fontWeight: FontWeight.w800,
                        ),
                      ),
                    ),
                    IconButton(
                      onPressed: () => Navigator.of(context).pop(),
                      icon: const Icon(Icons.close_rounded),
                    ),
                  ],
                ),
              ),
              const Divider(height: 1),
              Expanded(
                child: ListView(
                  padding: const EdgeInsets.all(16),
                  children: [
                    const Text(
                      'Öncelik sırası: İçe Aktarılan ODX/PDX → Çevrimdışı SQLite Katalog → Şeffaf Ham Hex. '
                      'Dosyalar arka plan Isolate üzerinde ZIP-bomb, path-traversal ve XXE korumasıyla ayrıştırılır.',
                      style: TextStyle(
                        fontSize: 12,
                        color: ObtikTheme.textMuted,
                        height: 1.4,
                      ),
                    ),
                    const SizedBox(height: 12),
                    FilledButton.icon(
                      key: const Key('odx_pick_device_file_btn'),
                      onPressed: _busy ? null : _pickFromDevice,
                      icon: const Icon(Icons.upload_file_rounded, size: 18),
                      label: Text(
                        _busy
                            ? 'Isolate İçinde Ayrıştırılıyor...'
                            : 'Cihazdan .odx / .pdx Dosyası Seç',
                      ),
                    ),
                    const SizedBox(height: 12),
                    Row(
                      children: [
                        Expanded(
                          child: TextField(
                            key: const Key('odx_path_input'),
                            controller: _pathController,
                            enabled: !_busy,
                            decoration: const InputDecoration(
                              labelText: 'veya Yerel Dosya Yolu (.odx / .pdx)',
                              border: OutlineInputBorder(),
                              isDense: true,
                            ),
                          ),
                        ),
                        const SizedBox(width: 8),
                        OutlinedButton(
                          key: const Key('odx_import_path_btn'),
                          onPressed: _busy ? null : _importFromPath,
                          child: const Text('Yükle'),
                        ),
                      ],
                    ),
                    if (_busy) ...[
                      const SizedBox(height: 10),
                      const LinearProgressIndicator(
                        color: ObtikTheme.electricCyan,
                      ),
                    ],
                    if (_statusMessage != null) ...[
                      const SizedBox(height: 10),
                      Container(
                        key: const Key('odx_import_status_banner'),
                        padding: const EdgeInsets.all(10),
                        decoration: BoxDecoration(
                          color: (_isError
                                  ? ObtikTheme.criticalRed
                                  : ObtikTheme.emeraldMint)
                              .withValues(alpha: 0.14),
                          borderRadius: BorderRadius.circular(10),
                        ),
                        child: Text(
                          _statusMessage!,
                          style: TextStyle(
                            fontSize: 12.2,
                            color: _isError
                                ? ObtikTheme.criticalText
                                : ObtikTheme.emeraldMint,
                            fontWeight: FontWeight.w600,
                          ),
                        ),
                      ),
                    ],
                    const SizedBox(height: 16),
                    Text(
                      'Yüklü ODX/PDX Paketleri (${bundles.length})',
                      style: const TextStyle(
                        fontSize: 13.5,
                        fontWeight: FontWeight.w800,
                      ),
                    ),
                    const SizedBox(height: 8),
                    if (bundles.isEmpty)
                      const Card(
                        child: Padding(
                          padding: EdgeInsets.all(14),
                          child: Text(
                            'Henüz içe aktarılan ODX/PDX paketi yok. Varsayılan çevrimdışı SQLite DTC/FTB kataloğu etkin.',
                            style: TextStyle(
                              fontSize: 12.2,
                              color: ObtikTheme.textMuted,
                            ),
                          ),
                        ),
                      )
                    else
                      ...bundles.map(
                        (b) => Card(
                          key: Key('odx_bundle_${b.sourceFileName}'),
                          margin: const EdgeInsets.only(bottom: 8),
                          child: ListTile(
                            leading: const Icon(
                              Icons.description_outlined,
                              color: ObtikTheme.electricCyan,
                            ),
                            title: Text(
                              b.sourceFileName,
                              style: const TextStyle(
                                fontSize: 13,
                                fontWeight: FontWeight.w700,
                              ),
                            ),
                            subtitle: Text(
                              'ECU: ${b.ecuNames.join(", ")} • ${b.dtcs.length} DTC • ${b.dids.length} DID',
                              style: const TextStyle(fontSize: 11.5),
                            ),
                            trailing: IconButton(
                              tooltip: 'Kaldır',
                              icon: const Icon(Icons.delete_outline_rounded),
                              onPressed: () => widget.controller
                                  .removeOdxBundle(b.sourceFileName),
                            ),
                          ),
                        ),
                      ),
                  ],
                ),
              ),
            ],
          ),
        );
      },
    );
  }
}
