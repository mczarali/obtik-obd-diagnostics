import 'package:flutter/material.dart';

import '../../../app/app_theme.dart';
import '../models/dashboard_models.dart';

/// Sağdan kayarak açılan %100 Türkçe sensör/gösterge atama çekmecesi (`endDrawer`).
/// Kullanıcı istediği göstergeleri işaretler ve alttaki "Ekle" butonuna basar.
class SensorAssignDrawer extends StatefulWidget {
  const SensorAssignDrawer({
    super.key,
    required this.options,
    required this.alreadyAddedMetrics,
    required this.onAddSelected,
  });

  final List<AssignableGaugeOption> options;
  final Set<String> alreadyAddedMetrics;
  final void Function(List<GaugeConfig> selectedConfigs) onAddSelected;

  @override
  State<SensorAssignDrawer> createState() => _SensorAssignDrawerState();
}

class _SensorAssignDrawerState extends State<SensorAssignDrawer> {
  final Set<String> _selectedKeys = <String>{};
  String _query = '';

  @override
  Widget build(BuildContext context) {
    final q = _query.trim().toLowerCase();
    final filtered = widget.options.where((opt) {
      if (q.isEmpty) return true;
      final hay =
          '${opt.titleTurkish} ${opt.categoryTurkish} ${opt.unit} ${opt.metricKey}'
              .toLowerCase();
      return hay.contains(q);
    }).toList(growable: false);

    return Drawer(
      key: const Key('sensor_assign_end_drawer'),
      backgroundColor: ObtikTheme.surfaceCard,
      width: MediaQuery.of(context).size.width.clamp(280.0, 340.0),
      child: SafeArea(
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Padding(
              padding: const EdgeInsets.fromLTRB(16, 14, 10, 8),
              child: Row(
                children: [
                  const Icon(
                    Icons.add_chart_rounded,
                    color: ObtikTheme.electricCyan,
                  ),
                  const SizedBox(width: 8),
                  const Expanded(
                    child: Text(
                      'Gösterge Ata',
                      style: TextStyle(
                        fontSize: 17,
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
            const Padding(
              padding: EdgeInsets.symmetric(horizontal: 16),
              child: Text(
                'Aracınızın desteklediği sensörleri işaretleyip alttaki Ekle butonuna dokunun.',
                style: TextStyle(
                  fontSize: 12,
                  color: ObtikTheme.textMuted,
                ),
              ),
            ),
            Padding(
              padding: const EdgeInsets.fromLTRB(16, 10, 16, 8),
              child: TextField(
                key: const Key('drawer_sensor_search'),
                decoration: const InputDecoration(
                  prefixIcon: Icon(Icons.search_rounded, size: 19),
                  hintText: 'Sensör ara (Örn: Sıcaklık, Turbo, TL)...',
                  isDense: true,
                ),
                onChanged: (v) => setState(() => _query = v),
              ),
            ),
            Expanded(
              child: filtered.isEmpty
                  ? const Center(
                      child: Text(
                        'Eşleşen sensör bulunamadı.',
                        style: TextStyle(color: ObtikTheme.textMuted),
                      ),
                    )
                  : ListView.builder(
                      padding: const EdgeInsets.symmetric(horizontal: 8),
                      itemCount: filtered.length,
                      itemBuilder: (_, idx) {
                        final opt = filtered[idx];
                        final exists =
                            widget.alreadyAddedMetrics.contains(opt.metricKey);
                        final checked =
                            exists || _selectedKeys.contains(opt.metricKey);
                        return CheckboxListTile(
                          key: Key('drawer_sensor_${opt.metricKey}'),
                          dense: true,
                          value: checked,
                          onChanged: exists
                              ? null
                              : (val) => setState(() {
                                    if (val == true) {
                                      _selectedKeys.add(opt.metricKey);
                                    } else {
                                      _selectedKeys.remove(opt.metricKey);
                                    }
                                  }),
                          title: Text(
                            opt.titleTurkish,
                            style: const TextStyle(
                              fontSize: 13,
                              fontWeight: FontWeight.w600,
                            ),
                          ),
                          subtitle: Text(
                            exists
                                ? '${opt.categoryTurkish} • Panelde mevcut'
                                : '${opt.categoryTurkish}${opt.unit.isEmpty ? "" : " • ${opt.unit}"}',
                            style: const TextStyle(
                              fontSize: 11,
                              color: ObtikTheme.textMuted,
                            ),
                          ),
                        );
                      },
                    ),
            ),
            Container(
              padding: const EdgeInsets.all(14),
              decoration: const BoxDecoration(
                border: Border(top: BorderSide(color: Color(0xFF23324D))),
              ),
              child: FilledButton.icon(
                key: const Key('drawer_add_gauges_button'),
                onPressed: _selectedKeys.isEmpty
                    ? null
                    : () {
                        final configs = widget.options
                            .where((o) => _selectedKeys.contains(o.metricKey))
                            .map((o) => o.defaultConfig)
                            .toList(growable: false);
                        widget.onAddSelected(configs);
                        Navigator.of(context).pop();
                      },
                icon: const Icon(Icons.add_rounded),
                label: Text(
                  _selectedKeys.isEmpty
                      ? 'Ekle'
                      : 'Ekle (${_selectedKeys.length})',
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}
