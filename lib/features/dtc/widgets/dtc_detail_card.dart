import 'package:flutter/material.dart';

import '../../../app/app_theme.dart';
import '../../../obd/models/dtc_code.dart';
import '../../../obd/models/uds_dtc_models.dart';
import '../../../obd/protocol/ecu_directory_service.dart';
import '../../vehicles/vehicle_profile.dart';
import '../models/dtc_detail.dart';
import '../services/odx_overlay_catalog.dart';

/// Tek bir arıza kodunu sade Türkçe özeti, aciliyet derecesi,
/// sürüş güvenliği tavsiyesi ve açılır servis düzeyi UDS/KWP detaylarıyla sunan kart.
class DtcDetailCard extends StatefulWidget {
  const DtcDetailCard({
    super.key,
    required this.entry,
    this.status,
    this.ecuAddress,
    this.vehicle,
    this.udsRecord,
    this.odxOverlay,
    this.initiallyExpanded = false,
  });

  final DtcKnowledgeEntry entry;
  final DtcStatus? status;
  final String? ecuAddress;
  final VehicleProfile? vehicle;
  final UdsDtcRecord? udsRecord;
  final OdxOverlayCatalog? odxOverlay;
  final bool initiallyExpanded;

  @override
  State<DtcDetailCard> createState() => _DtcDetailCardState();
}

class _DtcDetailCardState extends State<DtcDetailCard> {
  late bool _expanded = widget.initiallyExpanded;

  Color _severityColor(DtcSeverity sev) {
    switch (sev) {
      case DtcSeverity.critical:
        return ObtikTheme.criticalText;
      case DtcSeverity.moderate:
        return ObtikTheme.warningAmber;
      case DtcSeverity.advisory:
        return ObtikTheme.electricCyan;
    }
  }

  Color _statusColor(DtcStatus status) {
    switch (status) {
      case DtcStatus.active:
        return ObtikTheme.criticalText;
      case DtcStatus.pending:
        return ObtikTheme.warningAmber;
      case DtcStatus.permanent:
        return const Color(0xFFA78BFA);
    }
  }

  @override
  Widget build(BuildContext context) {
    final entry = widget.entry;
    final sevColor = _severityColor(entry.severity);
    final vehicleNote = entry.resolveVehicleNote(
      widget.vehicle,
      ecuAddress: widget.ecuAddress,
    );

    return Card(
      key: Key('dtc_card_${entry.code}_${widget.status?.name ?? "dict"}'),
      margin: const EdgeInsets.only(bottom: 10),
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(18),
        side: BorderSide(color: sevColor.withValues(alpha: 0.42)),
      ),
      child: InkWell(
        borderRadius: BorderRadius.circular(18),
        onTap: () => setState(() => _expanded = !_expanded),
        child: Padding(
          padding: const EdgeInsets.all(14),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Container(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 10,
                      vertical: 6,
                    ),
                    decoration: BoxDecoration(
                      color: sevColor.withValues(alpha: 0.16),
                      borderRadius: BorderRadius.circular(10),
                      border: Border.all(
                        color: sevColor.withValues(alpha: 0.55),
                      ),
                    ),
                    child: Text(
                      entry.code,
                      style: TextStyle(
                        color: sevColor,
                        fontWeight: FontWeight.w900,
                        fontSize: 15,
                        letterSpacing: 0.6,
                      ),
                    ),
                  ),
                  const SizedBox(width: 10),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          entry.titleTurkish,
                          style: const TextStyle(
                            fontSize: 14.5,
                            fontWeight: FontWeight.w800,
                            height: 1.25,
                          ),
                        ),
                        const SizedBox(height: 2),
                        Text(
                          entry.systemTurkish,
                          style: const TextStyle(
                            fontSize: 11.5,
                            color: ObtikTheme.textMuted,
                            fontWeight: FontWeight.w600,
                          ),
                        ),
                      ],
                    ),
                  ),
                  Icon(
                    _expanded
                        ? Icons.keyboard_arrow_up_rounded
                        : Icons.keyboard_arrow_down_rounded,
                    color: ObtikTheme.textMuted,
                  ),
                ],
              ),
              const SizedBox(height: 10),
              Wrap(
                spacing: 6,
                runSpacing: 6,
                children: [
                  if (widget.status != null)
                    _chip(
                      widget.status!.labelTurkish,
                      _statusColor(widget.status!),
                    ),
                  _chip(entry.severity.labelTurkish, sevColor),
                  if (widget.ecuAddress != null)
                    _chip(
                      EcuDirectoryService.formatReadableEcuLabel(
                        widget.ecuAddress!,
                      ),
                      ObtikTheme.electricCyan,
                    ),
                  if (widget.udsRecord != null)
                    _chip(
                      widget.udsRecord!.protocolSource.badgeLabel,
                      const Color(0xFF38BDF8),
                    ),
                  if (widget.odxOverlay?.lookupDtc(
                        entry.code,
                        ftbHex: widget.udsRecord?.ftbHex,
                      ) !=
                      null)
                    _chip('ODX/PDX', ObtikTheme.emeraldMint),
                  if (!entry.isExactDatabaseMatch)
                    _chip('SAE J2012 Yapısal Analiz', ObtikTheme.textMuted),
                ],
              ),
              const SizedBox(height: 10),
              Text(
                entry.plainSummaryTurkish,
                style: const TextStyle(
                  fontSize: 13,
                  height: 1.42,
                ),
              ),
              const SizedBox(height: 10),
              Container(
                width: double.infinity,
                padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 8),
                decoration: BoxDecoration(
                  color: (entry.canDriveSafely
                          ? ObtikTheme.emeraldMint
                          : ObtikTheme.criticalRed)
                      .withValues(alpha: 0.11),
                  borderRadius: BorderRadius.circular(11),
                ),
                child: Row(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Icon(
                      entry.canDriveSafely
                          ? Icons.directions_car_filled_rounded
                          : Icons.warning_amber_rounded,
                      size: 17,
                      color: entry.canDriveSafely
                          ? ObtikTheme.emeraldMint
                          : ObtikTheme.criticalRed,
                    ),
                    const SizedBox(width: 8),
                    Expanded(
                      child: Text(
                        entry.drivingAdviceTurkish,
                        style: const TextStyle(fontSize: 12, height: 1.35),
                      ),
                    ),
                  ],
                ),
              ),
              if (_expanded) ...[
                if (widget.udsRecord != null) ...[
                  const SizedBox(height: 12),
                  const Divider(height: 1),
                  const SizedBox(height: 10),
                  _buildServiceLevelDetails(widget.udsRecord!),
                ],
                const SizedBox(height: 12),
                const Divider(height: 1),
                const SizedBox(height: 10),
                _bulletSection(
                  title: 'En Sık Karşılaşılan Nedenler',
                  icon: Icons.search_rounded,
                  accent: ObtikTheme.warningAmber,
                  items: entry.commonCausesTurkish,
                ),
                const SizedBox(height: 10),
                _bulletSection(
                  title: 'Adım Adım Kontrol Önerileri',
                  icon: Icons.checklist_rtl_rounded,
                  accent: ObtikTheme.electricCyan,
                  items: entry.recommendedChecksTurkish,
                ),
                if (vehicleNote != null) ...[
                  const SizedBox(height: 10),
                  Container(
                    width: double.infinity,
                    padding: const EdgeInsets.all(10),
                    decoration: BoxDecoration(
                      color: ObtikTheme.electricCyan.withValues(alpha: 0.1),
                      borderRadius: BorderRadius.circular(11),
                      border: Border.all(
                        color: ObtikTheme.electricCyan.withValues(alpha: 0.35),
                      ),
                    ),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          widget.vehicle != null
                              ? 'Aracınıza Özel Not (${widget.vehicle!.displayTitle})'
                              : 'Türkiye Pratik Notu',
                          style: const TextStyle(
                            fontSize: 12,
                            fontWeight: FontWeight.w800,
                            color: ObtikTheme.electricCyan,
                          ),
                        ),
                        const SizedBox(height: 4),
                        Text(
                          vehicleNote,
                          style: const TextStyle(fontSize: 12.2, height: 1.38),
                        ),
                      ],
                    ),
                  ),
                ],
              ],
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildServiceLevelDetails(UdsDtcRecord rec) {
    final activeBits = rec.statusFlags.activeLabelsTurkish();
    return Container(
      key: Key('uds_details_${rec.code}'),
      width: double.infinity,
      padding: const EdgeInsets.all(8),
      decoration: BoxDecoration(
        color: ObtikTheme.surfaceElevated,
        borderRadius: BorderRadius.circular(10),
        border: Border.all(
          color: ObtikTheme.electricCyan.withValues(alpha: 0.35),
        ),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            'Servis Düzeyi (${rec.protocolSource.badgeLabel}) • ${rec.fullCode} [${rec.rawDtcHex}] • Durum ${rec.statusFlags.hexString}',
            style: const TextStyle(
              fontSize: 11.2,
              fontWeight: FontWeight.w800,
              color: ObtikTheme.electricCyan,
            ),
          ),
          if (rec.ftbHex != null) ...[
            const SizedBox(height: 3),
            Text(
              '${rec.isGmSymptomTable ? "GM/GMLAN Semptom" : "SAE J2012-DA FTB"} (0x${rec.ftbHex}): '
              '${rec.ftbDescriptionTurkish ?? "Katalogda tanımlı alt açıklama yok (ham bayt)"}',
              style: const TextStyle(fontSize: 11.3, fontWeight: FontWeight.w600),
            ),
          ],
          if (activeBits.isNotEmpty) ...[
            const SizedBox(height: 4),
            Wrap(
              spacing: 4,
              runSpacing: 4,
              children: activeBits
                  .map((b) => _chip(b, ObtikTheme.warningAmber))
                  .toList(growable: false),
            ),
          ],
          if (rec.snapshots.isNotEmpty) ...[
            const SizedBox(height: 5),
            Text(
              '19 04 Snapshot: ${rec.snapshots.expand((s) => s.dids.map((did) => _formatSnapshotDid(s.recordNumber, did))).join(" | ")}',
              style: const TextStyle(fontSize: 11, height: 1.25),
            ),
          ],
          if (rec.extendedData.isNotEmpty) ...[
            const SizedBox(height: 4),
            Text(
              '19 06 Ext: ${rec.extendedData.map((ext) => "#${ext.recordNumber}=${ext.rawHex}").join(" | ")}',
              style: const TextStyle(
                fontSize: 11,
                fontFamily: 'monospace',
                height: 1.25,
              ),
            ),
          ],
        ],
      ),
    );
  }

  String _formatSnapshotDid(int recordNumber, UdsDidReading did) {
    final odxDid = widget.odxOverlay?.lookupDid(did.didHex);
    if (odxDid != null) {
      final val = odxDid.formatRawBytes(did.rawBytes);
      if (val != null) {
        return '#$recordNumber[0x${did.didHex}] ${odxDid.displayLabel}=$val (ODX)';
      }
    }
    if (did.isVerifiedKnown) {
      return '#$recordNumber[0x${did.didHex}] ${did.labelTurkish}=${did.formattedValue}';
    }
    return '#$recordNumber[0x${did.didHex}] Ham Hex=${did.rawHex}';
  }

  Widget _chip(String text, Color color) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
      decoration: BoxDecoration(
        color: color.withValues(alpha: 0.14),
        borderRadius: BorderRadius.circular(8),
      ),
      child: Text(
        text,
        style: TextStyle(
          color: color,
          fontSize: 11,
          fontWeight: FontWeight.w700,
        ),
      ),
    );
  }

  Widget _bulletSection({
    required String title,
    required IconData icon,
    required Color accent,
    required List<String> items,
  }) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Row(
          children: [
            Icon(icon, size: 16, color: accent),
            const SizedBox(width: 6),
            Expanded(
              child: Text(
                title,
                style: TextStyle(
                  color: accent,
                  fontWeight: FontWeight.w800,
                  fontSize: 12.5,
                ),
              ),
            ),
          ],
        ),
        const SizedBox(height: 6),
        ...items.map(
          (item) => Padding(
            padding: const EdgeInsets.only(bottom: 4),
            child: Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  '• ',
                  style: TextStyle(color: accent, fontWeight: FontWeight.w900),
                ),
                Expanded(
                  child: Text(
                    item,
                    style: const TextStyle(fontSize: 12.3, height: 1.36),
                  ),
                ),
              ],
            ),
          ),
        ),
      ],
    );
  }
}
