import 'package:flutter/material.dart';

import '../../../app/app_theme.dart';
import '../../fuel/fuel_price_service.dart';
import '../models/vehicle_catalog_models.dart';
import '../services/vehicle_catalog_service.dart';
import '../vehicle_profile.dart';

enum _WizardStep {
  make,
  model,
  year,
  engine,
  lpgQuestion,
  ecuSelection,
}

/// Türkiye vasıta hiyerarşisine göre hızlı arama, koşullu LPG sorusu (sadece Benzinli)
/// ve "Bilmiyorum" otomatik Türkiye ECU çözümlemesi sunan araç ekleme sihirbazı.
class VehicleWizardSheet extends StatefulWidget {
  const VehicleWizardSheet({
    super.key,
    this.catalogService = const VehicleCatalogService(),
    this.autoResolveDelay = const Duration(milliseconds: 350),
  });

  final VehicleCatalogService catalogService;
  final Duration autoResolveDelay;

  static Future<VehicleProfile?> show(
    BuildContext context, {
    VehicleCatalogService catalogService = const VehicleCatalogService(),
  }) {
    return showModalBottomSheet<VehicleProfile>(
      context: context,
      isScrollControlled: true,
      backgroundColor: ObtikTheme.surfaceCard,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
      ),
      builder: (_) => VehicleWizardSheet(catalogService: catalogService),
    );
  }

  @override
  State<VehicleWizardSheet> createState() => _VehicleWizardSheetState();
}

class _VehicleWizardSheetState extends State<VehicleWizardSheet> {
  final TextEditingController _searchCtrl = TextEditingController();
  String _searchQuery = '';

  _WizardStep _step = _WizardStep.make;
  String? _selectedMake;
  CatalogModelEntry? _selectedModel;
  int? _selectedYear;
  CatalogEngineVariant? _selectedVariant;
  bool _hasLpg = false;
  bool _resolvingAutoEcu = false;

  @override
  void dispose() {
    _searchCtrl.dispose();
    super.dispose();
  }

  void _goBack() {
    _clearSearch();
    setState(() {
      switch (_step) {
        case _WizardStep.make:
          Navigator.of(context).pop();
        case _WizardStep.model:
          _selectedMake = null;
          _step = _WizardStep.make;
        case _WizardStep.year:
          _selectedModel = null;
          _step = _WizardStep.model;
        case _WizardStep.engine:
          _selectedYear = null;
          _step = _WizardStep.year;
        case _WizardStep.lpgQuestion:
          _selectedVariant = null;
          _step = _WizardStep.engine;
        case _WizardStep.ecuSelection:
          if (_selectedVariant?.fuelType == FuelType.benzin) {
            _step = _WizardStep.lpgQuestion;
          } else {
            _step = _WizardStep.engine;
          }
      }
    });
  }

  void _selectEngine(CatalogEngineVariant variant) {
    setState(() {
      _selectedVariant = variant;
      _hasLpg = false;
      // Koşullu LPG kuralı: SADECE Benzinli araçlarda LPG sorusu sorulur!
      if (variant.fuelType == FuelType.benzin) {
        _step = _WizardStep.lpgQuestion;
      } else {
        _step = _WizardStep.ecuSelection;
      }
    });
  }

  void _completeWithEcu(EcuOption ecu) {
    final model = _selectedModel!;
    final year = _selectedYear!;
    final variant = _selectedVariant!;

    final profile = VehicleProfile(
      id: 'veh-${model.id}-${variant.id}-$year-${DateTime.now().millisecondsSinceEpoch}',
      make: model.make,
      model: model.model,
      year: year,
      engineCode: variant.engineCode,
      engineName: variant.engineName,
      fuelType: variant.fuelType,
      hasLpg: variant.fuelType == FuelType.benzin && _hasLpg,
      selectedEcu: ecu.name,
      detectedEcu: null,
      ecuOptimized: true,
      isActive: true,
    );
    Navigator.of(context).pop(profile);
  }

  Future<void> _selectUnknownEcu() async {
    final variant = _selectedVariant;
    if (variant == null) return;
    setState(() => _resolvingAutoEcu = true);
    final chosen = await widget.catalogService.resolveMostProbableTurkishEcu(
      variant,
      simulatedDecisionDelay: widget.autoResolveDelay,
    );
    if (!mounted) return;
    setState(() => _resolvingAutoEcu = false);
    _completeWithEcu(chosen);
  }

  @override
  Widget build(BuildContext context) {
    return SafeArea(
      child: SizedBox(
        height: MediaQuery.of(context).size.height * 0.82,
        child: Column(
          children: [
            Padding(
              padding: const EdgeInsets.fromLTRB(16, 14, 16, 8),
              child: Row(
                children: [
                  IconButton(
                    key: const Key('wizard_back_button'),
                    onPressed: _resolvingAutoEcu ? null : _goBack,
                    icon: const Icon(Icons.arrow_back_rounded),
                  ),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          _stepTitle(),
                          style: const TextStyle(
                            fontSize: 17,
                            fontWeight: FontWeight.w800,
                          ),
                        ),
                        if (_breadcrumb().isNotEmpty)
                          Text(
                            _breadcrumb(),
                            overflow: TextOverflow.ellipsis,
                            style: const TextStyle(
                              fontSize: 11.5,
                              color: ObtikTheme.electricCyan,
                            ),
                          ),
                      ],
                    ),
                  ),
                  IconButton(
                    onPressed:
                        _resolvingAutoEcu ? null : () => Navigator.of(context).pop(),
                    icon: const Icon(Icons.close_rounded),
                  ),
                ],
              ),
            ),
            if (_step == _WizardStep.make ||
                _step == _WizardStep.model ||
                _step == _WizardStep.year ||
                _step == _WizardStep.engine)
              Padding(
                padding: const EdgeInsets.fromLTRB(16, 0, 16, 10),
                child: TextField(
                  key: const Key('vehicle_catalog_search_field'),
                  controller: _searchCtrl,
                  decoration: InputDecoration(
                    hintText: _searchHint(),
                    prefixIcon: const Icon(Icons.search_rounded),
                    suffixIcon: _searchQuery.isNotEmpty
                        ? IconButton(
                            onPressed: () {
                              _searchCtrl.clear();
                              setState(() => _searchQuery = '');
                            },
                            icon: const Icon(Icons.clear_rounded),
                          )
                        : null,
                    filled: true,
                    fillColor: ObtikTheme.surfaceElevated,
                    border: OutlineInputBorder(
                      borderRadius: BorderRadius.circular(14),
                      borderSide: BorderSide.none,
                    ),
                  ),
                  onChanged: (val) => setState(() => _searchQuery = val),
                ),
              ),
            Expanded(
              child: _buildStepContent(),
            ),
          ],
        ),
      ),
    );
  }

  String _searchHint() {
    switch (_step) {
      case _WizardStep.make:
        return 'Marka veya model ara (Örn: Fiat, Renault, Corolla, Tofaş)...';
      case _WizardStep.model:
        return '$_selectedMake içinde model ara...';
      case _WizardStep.year:
        return 'Yıl ara (Örn: 2018, 2023)...';
      case _WizardStep.engine:
        return 'Motor veya yakıt ara (Örn: 1.6, TDI, Benzin, Hibrit)...';
      case _WizardStep.lpgQuestion:
      case _WizardStep.ecuSelection:
        return '';
    }
  }

  void _clearSearch() {
    _searchCtrl.clear();
    _searchQuery = '';
  }

  String _stepTitle() {
    switch (_step) {
      case _WizardStep.make:
        return 'Marka Seçin';
      case _WizardStep.model:
        return 'Model Seçin';
      case _WizardStep.year:
        return 'Model Yılı Seçin';
      case _WizardStep.engine:
        return 'Motor Seçeneği';
      case _WizardStep.lpgQuestion:
        return 'Yakıt Sistemi Doğrulaması';
      case _WizardStep.ecuSelection:
        return 'Aracınızdaki ECU\'yu seçin';
    }
  }

  String _breadcrumb() {
    final parts = <String>[
      ?_selectedMake,
      ?_selectedModel?.model,
      if (_selectedYear != null) '$_selectedYear',
      ?_selectedVariant?.engineName,
    ];
    return parts.join(' › ');
  }

  Widget _buildStepContent() {
    switch (_step) {
      case _WizardStep.make:
        final makes = widget.catalogService.listAllMakes(query: _searchQuery);
        final directModels = _searchQuery.trim().length >= 2
            ? widget.catalogService.listModels(query: _searchQuery).take(12).toList()
            : const <CatalogModelEntry>[];
        if (makes.isEmpty && directModels.isEmpty) {
          return const Center(
            child: Text(
              'Aramanızla eşleşen marka veya model bulunamadı.',
              style: TextStyle(color: ObtikTheme.textMuted),
            ),
          );
        }
        return ListView(
          key: const Key('wizard_list_make'),
          padding: const EdgeInsets.fromLTRB(16, 4, 16, 20),
          children: [
            Padding(
              padding: const EdgeInsets.only(bottom: 8, left: 4),
              child: Text(
                '${makes.length} Marka Listeleniyor (Alfabetik)',
                style: const TextStyle(
                  fontSize: 12,
                  fontWeight: FontWeight.w700,
                  color: ObtikTheme.textMuted,
                ),
              ),
            ),
            ...makes.map((make) {
              final modelCount = widget.catalogService
                  .listModels(make: make, query: _searchQuery)
                  .length;
              return Card(
                margin: const EdgeInsets.only(bottom: 8),
                child: ListTile(
                  key: Key('catalog_make_$make'),
                  title: Text(
                    make,
                    style: const TextStyle(fontWeight: FontWeight.w700),
                  ),
                  subtitle: Text('$modelCount model seçeneği'),
                  trailing: const Icon(Icons.chevron_right_rounded),
                  onTap: () {
                    setState(() {
                      _selectedMake = make;
                      _clearSearch();
                      _step = _WizardStep.model;
                    });
                  },
                ),
              );
            }),
            if (directModels.isNotEmpty) ...[
              const Padding(
                padding: EdgeInsets.fromLTRB(4, 10, 4, 8),
                child: Text(
                  'Doğrudan Eşleşen Modeller',
                  style: TextStyle(
                    fontSize: 12,
                    fontWeight: FontWeight.w700,
                    color: ObtikTheme.electricCyan,
                  ),
                ),
              ),
              ...directModels.map(
                (entry) => Card(
                  margin: const EdgeInsets.only(bottom: 8),
                  child: ListTile(
                    key: Key('catalog_quick_model_${entry.id}'),
                    title: Text(
                      '${entry.make} ${entry.model}',
                      style: const TextStyle(fontWeight: FontWeight.w700),
                    ),
                    subtitle: Text(
                      '${entry.vehicleClassTurkish} • ${entry.variants.length} motor seçeneği',
                    ),
                    trailing: const Icon(Icons.chevron_right_rounded),
                    onTap: () {
                      setState(() {
                        _selectedMake = entry.make;
                        _selectedModel = entry;
                        _clearSearch();
                        _step = _WizardStep.year;
                      });
                    },
                  ),
                ),
              ),
            ],
          ],
        );

      case _WizardStep.model:
        final models = widget.catalogService.listModels(
          make: _selectedMake,
          query: _searchQuery,
        );
        if (models.isEmpty) {
          return const Center(
            child: Text(
              'Bu markada eşleşen model bulunamadı.',
              style: TextStyle(color: ObtikTheme.textMuted),
            ),
          );
        }
        return ListView.separated(
          key: Key('wizard_list_model_${_selectedMake ?? ""}'),
          padding: const EdgeInsets.fromLTRB(16, 4, 16, 20),
          itemCount: models.length,
          separatorBuilder: (_, _) => const SizedBox(height: 8),
          itemBuilder: (_, idx) {
            final entry = models[idx];
            final years = entry.availableYears;
            final yearRange = years.isNotEmpty
                ? '${years.last}–${years.first}'
                : '';
            return Card(
              child: ListTile(
                key: Key('catalog_model_${entry.id}'),
                title: Text(
                  entry.model,
                  style: const TextStyle(fontWeight: FontWeight.w700),
                ),
                subtitle: Text(
                  '${entry.vehicleClassTurkish} • $yearRange • ${entry.variants.length} motor',
                ),
                trailing: const Icon(Icons.chevron_right_rounded),
                onTap: () {
                  setState(() {
                    _selectedModel = entry;
                    _clearSearch();
                    _step = _WizardStep.year;
                  });
                },
              ),
            );
          },
        );

      case _WizardStep.year:
        final qYear = _searchQuery.trim();
        final years = _selectedModel!.availableYears
            .where((y) => qYear.isEmpty || '$y'.contains(qYear))
            .toList();
        if (years.isEmpty) {
          return const Center(
            child: Text(
              'Aranan yıl için kayıt bulunamadı.',
              style: TextStyle(color: ObtikTheme.textMuted),
            ),
          );
        }
        return ListView.separated(
          key: Key('wizard_list_year_${_selectedModel!.id}'),
          padding: const EdgeInsets.fromLTRB(16, 4, 16, 20),
          itemCount: years.length,
          separatorBuilder: (_, _) => const SizedBox(height: 8),
          itemBuilder: (_, idx) {
            final year = years[idx];
            final yearVariants = _selectedModel!.variantsForYear(year);
            final preview = yearVariants
                .take(2)
                .map((v) => v.engineName)
                .join(', ');
            return Card(
              child: ListTile(
                key: Key('catalog_year_$year'),
                leading: const Icon(
                  Icons.calendar_today_rounded,
                  color: ObtikTheme.electricCyan,
                  size: 20,
                ),
                title: Text(
                  '$year',
                  style: const TextStyle(fontWeight: FontWeight.w800),
                ),
                subtitle: Text(
                  '${yearVariants.length} motor seçeneği${preview.isNotEmpty ? ' ($preview)' : ''}',
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                ),
                trailing: const Icon(Icons.chevron_right_rounded),
                onTap: () {
                  setState(() {
                    _selectedYear = year;
                    _clearSearch();
                    _step = _WizardStep.engine;
                  });
                },
              ),
            );
          },
        );

      case _WizardStep.engine:
        final normEngQ = VehicleCatalogService.normalizeTurkish(_searchQuery);
        final variants = _selectedModel!.variantsForYear(_selectedYear!).where((v) {
          if (normEngQ.isEmpty) return true;
          final hay = VehicleCatalogService.normalizeTurkish(
            '${v.engineName} ${v.engineCode} ${v.fuelType.labelTurkish}',
          );
          return hay.contains(normEngQ);
        }).toList();
        if (variants.isEmpty) {
          return const Center(
            child: Text(
              'Bu yıl için aranan motor seçeneği bulunamadı.',
              style: TextStyle(color: ObtikTheme.textMuted),
            ),
          );
        }
        return ListView.separated(
          key: Key('wizard_list_engine_${_selectedModel!.id}_$_selectedYear'),
          padding: const EdgeInsets.fromLTRB(16, 4, 16, 20),
          itemCount: variants.length,
          separatorBuilder: (_, _) => const SizedBox(height: 8),
          itemBuilder: (_, idx) {
            final v = variants[idx];
            return Card(
              child: ListTile(
                key: Key('catalog_engine_${v.id}'),
                title: Text(
                  v.engineName,
                  style: const TextStyle(fontWeight: FontWeight.w700),
                ),
                subtitle: Text(
                  '${v.fuelType.labelTurkish}${v.specs.displacementCc > 0 ? ' • ${v.specs.displacementCc} cc' : ''} • ${v.specs.horsepowerHp} BG • ${v.specs.torkNm} Nm • Kod: ${v.engineCode}',
                ),
                trailing: const Icon(Icons.chevron_right_rounded),
                onTap: () {
                  _clearSearch();
                  _selectEngine(v);
                },
              ),
            );
          },
        );

      case _WizardStep.lpgQuestion:
        return Padding(
          padding: const EdgeInsets.all(20),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Container(
                width: double.infinity,
                padding: const EdgeInsets.all(16),
                decoration: BoxDecoration(
                  color: ObtikTheme.surfaceElevated,
                  borderRadius: BorderRadius.circular(16),
                  border: Border.all(
                    color: ObtikTheme.emeraldMint.withValues(alpha: 0.4),
                  ),
                ),
                child: const Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      'Aracınızda LPG var mı?',
                      style: TextStyle(
                        fontSize: 18,
                        fontWeight: FontWeight.w800,
                      ),
                    ),
                    SizedBox(height: 8),
                    Text(
                      'Evet seçerseniz yakıt düzeltme (STFT/LTFT) ideal aralıkları, egzoz/katalizör ısı toleransları, yapay zekâ sürüş yorumları ve TL maliyet sayacı LPG kullanımına göre otomatik uyarlanır.',
                      style: TextStyle(
                        fontSize: 13,
                        color: ObtikTheme.textMuted,
                        height: 1.45,
                      ),
                    ),
                  ],
                ),
              ),
              const SizedBox(height: 20),
              Row(
                children: [
                  Expanded(
                    child: OutlinedButton(
                      key: const Key('lpg_no_button'),
                      onPressed: () {
                        setState(() {
                          _hasLpg = false;
                          _step = _WizardStep.ecuSelection;
                        });
                      },
                      style: OutlinedButton.styleFrom(
                        padding: const EdgeInsets.symmetric(vertical: 14),
                      ),
                      child: const Text(
                        'Hayır',
                        style: TextStyle(fontWeight: FontWeight.w700),
                      ),
                    ),
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    child: FilledButton(
                      key: const Key('lpg_yes_button'),
                      onPressed: () {
                        setState(() {
                          _hasLpg = true;
                          _step = _WizardStep.ecuSelection;
                        });
                      },
                      style: FilledButton.styleFrom(
                        backgroundColor: ObtikTheme.emeraldMint,
                        foregroundColor: ObtikTheme.obsidianBg,
                        padding: const EdgeInsets.symmetric(vertical: 14),
                      ),
                      child: const Text(
                        'Evet',
                        style: TextStyle(fontWeight: FontWeight.w800),
                      ),
                    ),
                  ),
                ],
              ),
            ],
          ),
        );

      case _WizardStep.ecuSelection:
        final ecus = _selectedVariant!.compatibleEcus;
        if (_resolvingAutoEcu) {
          return const Center(
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                CircularProgressIndicator(),
                SizedBox(height: 14),
                Text(
                  'Türkiye pazarı için en olası ECU otomatik seçiliyor...',
                  style: TextStyle(color: ObtikTheme.electricCyan),
                ),
              ],
            ),
          );
        }

        return ListView(
          key: const Key('wizard_list_ecu'),
          padding: const EdgeInsets.fromLTRB(16, 4, 16, 20),
          children: [
            const Padding(
              padding: EdgeInsets.only(bottom: 10),
              child: Text(
                'Aynı model araçlarda üretim serisine göre farklı ECU donanımları bulunabilir. Emin değilseniz alttaki "Bilmiyorum" seçeneğini kullanın.',
                style: TextStyle(
                  fontSize: 12.5,
                  color: ObtikTheme.textMuted,
                ),
              ),
            ),
            ...ecus.map(
              (ecu) => Card(
                margin: const EdgeInsets.only(bottom: 8),
                child: ListTile(
                  key: Key('ecu_option_${ecu.id}'),
                  leading: const Icon(
                    Icons.memory_rounded,
                    color: ObtikTheme.electricCyan,
                  ),
                  title: Text(
                    ecu.name,
                    style: const TextStyle(fontWeight: FontWeight.w700),
                  ),
                  subtitle: Text(
                    '${ecu.protocol.labelTurkish}${ecu.notesTurkish.isNotEmpty ? "\n${ecu.notesTurkish}" : ""}',
                  ),
                  trailing: const Icon(Icons.check_circle_outline_rounded),
                  onTap: () => _completeWithEcu(ecu),
                ),
              ),
            ),
            const SizedBox(height: 8),
            SizedBox(
              width: double.infinity,
              child: FilledButton.icon(
                key: const Key('ecu_unknown_button'),
                onPressed: _selectUnknownEcu,
                style: FilledButton.styleFrom(
                  backgroundColor: ObtikTheme.surfaceElevated,
                  foregroundColor: ObtikTheme.electricCyan,
                  side: const BorderSide(color: ObtikTheme.electricCyan),
                  padding: const EdgeInsets.symmetric(vertical: 15),
                ),
                icon: const Icon(Icons.auto_fix_high_rounded),
                label: const Text(
                  'Bilmiyorum',
                  style: TextStyle(fontWeight: FontWeight.w800, fontSize: 15),
                ),
              ),
            ),
          ],
        );
    }
  }
}
