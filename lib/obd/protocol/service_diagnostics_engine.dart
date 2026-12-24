import 'dart:async';

import '../models/adapter_capability_profile.dart';
import '../models/ecu_scan_outcome.dart';
import '../models/uds_dtc_models.dart';
import 'adapter_capability_profiler.dart';
import 'diagnostic_security_guard.dart';
import 'elm327_framer.dart';
import 'iso_tp_reassembler.dart';
import 'kwp2000_dtc_decoder.dart';
import 'oem_protocol_profile.dart';
import 'scan_cancellation_token.dart';
import 'uds_dtc_decoder.dart';

/// Çoklu ECU servis tarama ilerleme bildirimi.
class ServiceScanProgress {
  const ServiceScanProgress({
    required this.phase,
    required this.completedCount,
    required this.totalCount,
    required this.currentTargetName,
    this.statusMessageTurkish = '',
  });

  final DiagnosticScanPhase phase;
  final int completedCount;
  final int totalCount;
  final String currentTargetName;
  final String statusMessageTurkish;
}

/// Salt-okunur UDS 0x19 + PSA/OEM KWP2000-over-CAN 0x17/0x18 + manuel ATFC
/// fiziksel hedefleme, ATST senkronizasyonu, NRC 0x78 P2* beklemesi ve
/// güvenli fiziksel 0x14 silme motoru.
class ServiceDiagnosticsEngine {
  ServiceDiagnosticsEngine({
    this.p2StarWaitTimeout = const Duration(seconds: 5),
    this.maxResponsePendingRetries = 5,
  });

  final Duration p2StarWaitTimeout;
  final int maxResponsePendingRetries;

  /// Belirtilen ECU listesini sırayla (iptal edilebilir + ATST senkronlu + 11/29-bit) tarar.
  Future<List<EcuScanOutcome>> scanModules({
    required List<EcuTargetDefinition> targets,
    required AdapterCapabilityProfile adapterProfile,
    required AdapterCommandSender sendCommand,
    OemProtocolProfile? protocolProfile,
    bool isGmPlatform = false,
    bool readSnapshotsAndExtended = true,
    Map<String, VerifiedDidSpec>? extraVerifiedDids,
    ScanCancellationToken? cancellationToken,
    void Function(ServiceScanProgress progress)? onProgress,
  }) async {
    final effectiveGm = protocolProfile?.useGmSymptomFtb ?? isGmPlatform;
    final outcomes = <EcuScanOutcome>[];
    for (var i = 0; i < targets.length; i++) {
      cancellationToken?.throwIfCancelled();
      final target = targets[i];
      onProgress?.call(
        ServiceScanProgress(
          phase: DiagnosticScanPhase.discoveringEcus,
          completedCount: i,
          totalCount: targets.length,
          currentTargetName: target.nameTurkish,
          statusMessageTurkish:
              '${target.nameTurkish} (${target.txId}→${target.rxId}) sorgulanıyor...',
        ),
      );

      final outcome = await scanSingleEcu(
        target: target,
        adapterProfile: adapterProfile,
        sendCommand: sendCommand,
        protocolProfile: protocolProfile,
        isGmPlatform: effectiveGm,
        readSnapshotsAndExtended: readSnapshotsAndExtended,
        extraVerifiedDids: extraVerifiedDids,
        cancellationToken: cancellationToken,
        onDetailPhase: () {
          onProgress?.call(
            ServiceScanProgress(
              phase: DiagnosticScanPhase.readingDetails,
              completedCount: i,
              totalCount: targets.length,
              currentTargetName: target.nameTurkish,
              statusMessageTurkish:
                  '${target.nameTurkish} için arıza detayları (19 04 / 19 06) okunuyor...',
            ),
          );
        },
      );
      outcomes.add(outcome);
    }

    onProgress?.call(
      ServiceScanProgress(
        phase: DiagnosticScanPhase.idle,
        completedCount: targets.length,
        totalCount: targets.length,
        currentTargetName: '',
        statusMessageTurkish: 'Modül taraması tamamlandı.',
      ),
    );
    return List.unmodifiable(outcomes);
  }

  /// Tek bir fiziksel ECU modülünü zararsız salt-okunur biçimde (11-bit veya 29-bit) tarar.
  /// - 11-bit `RX != TX + 8` ise otomatik `ATFC SH/SD/SM 1` uygular.
  /// - 29-bit hedef (`18DA10F1`→`18DAF110`) ise `ATCP 18` + `ATSH DA10F1` + `ATCRA 18DAF110`
  ///   (+ destekli adaptörde 29-bit `ATFC`) uygular.
  /// - KWP2000 geri düşüşü katı marka yalıtımlı `protocolProfile.allowedKwpCommands` listesini izler;
  ///   PSA dışındaki hiçbir markada `17 FF 00` gönderilmez.
  /// - Bitişte/hatada/iptalde `try/finally` ile 11/29-bit başlık ve filtreler temizlenir.
  Future<EcuScanOutcome> scanSingleEcu({
    required EcuTargetDefinition target,
    required AdapterCapabilityProfile adapterProfile,
    required AdapterCommandSender sendCommand,
    OemProtocolProfile? protocolProfile,
    bool isGmPlatform = false,
    bool readSnapshotsAndExtended = true,
    Map<String, VerifiedDidSpec>? extraVerifiedDids,
    ScanCancellationToken? cancellationToken,
    void Function()? onDetailPhase,
  }) async {
    final watch = Stopwatch()..start();
    final tuning = adapterProfile.tuning;
    final effectiveGm = protocolProfile?.useGmSymptomFtb ?? isGmPlatform;
    final allowedKwp = _resolveAllowedKwpCommands(
      target: target,
      protocolProfile: protocolProfile,
    );

    // 1. Standart dışı CAN ID çiftinde (RX != TX + 8) adaptör ATFC yeterlilik kontrolü
    if (target.requiresManualFlowControl && !tuning.supportsManualAtfc) {
      return EcuScanOutcome(
        target: target,
        state: EcuScanOutcomeState.adapterLimitation,
        messageTurkish:
            'Bu modül (${target.txId}→${target.rxId}) için ELM327 v1.4 manuel akış kontrolü (ATFC SM 1) gerekli; bağlı adaptör desteklemiyor.',
        elapsedMs: watch.elapsedMilliseconds,
      );
    }

    var filterConfigured = false;
    try {
      cancellationToken?.throwIfCancelled();

      // 2. Keşif ATST senkronizasyonu ve 11-bit / 29-bit fiziksel başlık + akış kontrolü
      await _sendGuarded(sendCommand, 'ATST ${tuning.discoveryAtstHex}', tuning);
      if (target.is29Bit) {
        await _sendGuarded(sendCommand, 'ATCP ${target.can29PriorityHex}', tuning);
        await _sendGuarded(sendCommand, 'ATSH ${target.can29Header6Hex}', tuning);
        await _sendGuarded(sendCommand, 'ATCRA ${target.rxId}', tuning);
        filterConfigured = true;
        if (tuning.supportsManualAtfc && target.requiresManualFlowControl) {
          await _sendGuarded(sendCommand, 'ATFC SH ${target.txId}', tuning);
          await _sendGuarded(sendCommand, 'ATFC SD 30 00 00', tuning);
          await _sendGuarded(sendCommand, 'ATFC SM 1', tuning);
        }
      } else {
        await _sendGuarded(sendCommand, 'ATSH ${target.txId}', tuning);
        await _sendGuarded(sendCommand, 'ATCRA ${target.rxId}', tuning);
        filterConfigured = true;

        if (target.requiresManualFlowControl) {
          final fcSh = await _sendGuarded(sendCommand, 'ATFC SH ${target.txId}', tuning);
          final fcSd = await _sendGuarded(sendCommand, 'ATFC SD 30 00 00', tuning);
          final fcSm = await _sendGuarded(sendCommand, 'ATFC SM 1', tuning);
          if (fcSh.status == ElmFrameStatus.unknownCommand ||
              fcSd.status == ElmFrameStatus.unknownCommand ||
              fcSm.status == ElmFrameStatus.unknownCommand) {
            return EcuScanOutcome(
              target: target,
              state: EcuScanOutcomeState.adapterLimitation,
              messageTurkish:
                  'Adaptör manuel akış kontrolü (ATFC SM 1) komutunu reddetti; bu modül için ELM327 v1.4+ adaptör gerekli.',
              elapsedMs: watch.elapsedMilliseconds,
            );
          }
        }
      }

      cancellationToken?.throwIfCancelled();

      // 3. Salt-okunur UDS 0x19 keşif (19 01 FF -> varsa detay okumada ATST yükselt)
      final probeFrame = await _sendUdsWithNrc78Support(
        sendCommand,
        '1901FF',
        tuning: tuning,
        cancellationToken: cancellationToken,
      );

      if (probeFrame.status == ElmFrameStatus.bufferFull) {
        return EcuScanOutcome(
          target: target,
          state: EcuScanOutcomeState.adapterLimitation,
          messageTurkish:
              'Adaptör tamponu doldu (BUFFER FULL); daha geniş tamponlu PIC18 veya STN adaptör önerilir.',
          elapsedMs: watch.elapsedMilliseconds,
        );
      }

      if (probeFrame.status == ElmFrameStatus.noData ||
          probeFrame.status == ElmFrameStatus.unableToConnect ||
          probeFrame.status == ElmFrameStatus.canError) {
        // UDS 0x19'a NO DATA dönen (ör. 2009 PSA EDC16 veya eski OEM) modüllerde yalnızca
        // aktif markanın izin verdiği KWP2000 geri düşüşünü dene (sıfır çapraz marka sızıntısı).
        if (allowedKwp.isNotEmpty) {
          final kwpOutcome = await _tryKwp2000Fallback(
            target: target,
            allowedKwpCommands: allowedKwp,
            sendCommand: sendCommand,
            tuning: tuning,
            watch: watch,
            cancellationToken: cancellationToken,
          );
          if (kwpOutcome != null) return kwpOutcome;
        }
        if (target.requiresSecondaryBus) {
          return EcuScanOutcome(
            target: target,
            state: EcuScanOutcomeState.secondaryBusRequired,
            messageTurkish: target.effectiveSecondaryBusHint,
            elapsedMs: watch.elapsedMilliseconds,
          );
        }
        return EcuScanOutcome(
          target: target,
          state: EcuScanOutcomeState.noResponseTimeout,
          messageTurkish:
              'Yanıt Yok (Modül araçta bulunmuyor, kontak kapalı veya farklı CAN hattı gerektiriyor olabilir).',
          elapsedMs: watch.elapsedMilliseconds,
        );
      }

      final probePayloads = IsoTpReassembler.reassemble(probeFrame.lines);
      final firstPayload = _pickNonPendingPayload(probePayloads);

      // 4. Negatif yanıt değerlendirmesi (NRC 0x11 -> marka izinli KWP2000 fallback, SGW -> SecurityGatewayLocked)
      if (firstPayload != null) {
        final nrc = UdsDtcDecoder.tryDecodeNegativeResponse(firstPayload.bytes);
        if (nrc != null) {
          if (nrc.isSecurityGatewayLock) {
            return EcuScanOutcome(
              target: target,
              state: EcuScanOutcomeState.securityGatewayLocked,
              messageTurkish: nrc.messageTurkish,
              nrcInfo: nrc,
              elapsedMs: watch.elapsedMilliseconds,
            );
          }
          if (nrc.isServiceUnsupported) {
            if (allowedKwp.isNotEmpty) {
              final kwpOutcome = await _tryKwp2000Fallback(
                target: target,
                allowedKwpCommands: allowedKwp,
                sendCommand: sendCommand,
                tuning: tuning,
                watch: watch,
                cancellationToken: cancellationToken,
              );
              if (kwpOutcome != null) return kwpOutcome;
            }
            return EcuScanOutcome(
              target: target,
              state: EcuScanOutcomeState.unsupportedNrc,
              messageTurkish: nrc.messageTurkish,
              nrcInfo: nrc,
              elapsedMs: watch.elapsedMilliseconds,
            );
          }
          if (nrc.nrcCode == 0x7E || nrc.nrcCode == 0x7F) {
            // Zararsız keşif: ASLA otomatik 10 03 gönderme!
            return EcuScanOutcome(
              target: target,
              state: EcuScanOutcomeState.unsupportedNrc,
              messageTurkish: nrc.messageTurkish,
              nrcInfo: nrc,
              elapsedMs: watch.elapsedMilliseconds,
            );
          }
        }
      }

      // 5. Detay okuma fazına geç -> ATST güvenli seviyeye yükseltilir!
      onDetailPhase?.call();
      await _sendGuarded(sendCommand, 'ATST ${tuning.detailAtstHex}', tuning);

      final listFrame = await _sendUdsWithNrc78Support(
        sendCommand,
        '1902FF',
        tuning: tuning,
        cancellationToken: cancellationToken,
      );

      if (listFrame.status == ElmFrameStatus.bufferFull) {
        return EcuScanOutcome(
          target: target,
          state: EcuScanOutcomeState.adapterLimitation,
          messageTurkish:
              'Çoklu çerçeve DTC okumasında adaptör tamponu doldu (BUFFER FULL).',
          elapsedMs: watch.elapsedMilliseconds,
        );
      }
      if (!listFrame.isSuccess || listFrame.lines.isEmpty) {
        if (allowedKwp.isNotEmpty) {
          final kwpOutcome = await _tryKwp2000Fallback(
            target: target,
            allowedKwpCommands: allowedKwp,
            sendCommand: sendCommand,
            tuning: tuning,
            watch: watch,
            cancellationToken: cancellationToken,
          );
          if (kwpOutcome != null) return kwpOutcome;
        }
        return EcuScanOutcome(
          target: target,
          state: EcuScanOutcomeState.noResponseTimeout,
          messageTurkish: 'ECU 19 02 arıza listesi yanıtı zaman aşımına uğradı.',
          elapsedMs: watch.elapsedMilliseconds,
        );
      }

      final listPayloads = IsoTpReassembler.reassemble(listFrame.lines);
      final listPayload = _pickNonPendingPayload(listPayloads);
      if (listPayload == null) {
        return EcuScanOutcome(
          target: target,
          state: EcuScanOutcomeState.noResponseTimeout,
          messageTurkish: 'ECU yanıt çerçevesi çözümlenemedi.',
          elapsedMs: watch.elapsedMilliseconds,
        );
      }

      final listNrc = UdsDtcDecoder.tryDecodeNegativeResponse(listPayload.bytes);
      if (listNrc != null) {
        if (listNrc.isSecurityGatewayLock) {
          return EcuScanOutcome(
            target: target,
            state: EcuScanOutcomeState.securityGatewayLocked,
            messageTurkish: listNrc.messageTurkish,
            nrcInfo: listNrc,
            elapsedMs: watch.elapsedMilliseconds,
          );
        }
        if (listNrc.isServiceUnsupported && allowedKwp.isNotEmpty) {
          final kwpOutcome = await _tryKwp2000Fallback(
            target: target,
            allowedKwpCommands: allowedKwp,
            sendCommand: sendCommand,
            tuning: tuning,
            watch: watch,
            cancellationToken: cancellationToken,
          );
          if (kwpOutcome != null) return kwpOutcome;
        }
        return EcuScanOutcome(
          target: target,
          state: EcuScanOutcomeState.unsupportedNrc,
          messageTurkish: listNrc.messageTurkish,
          nrcInfo: listNrc,
          elapsedMs: watch.elapsedMilliseconds,
        );
      }

      final decodedList = UdsDtcDecoder.decodeReportDtcByStatusMask(
        listPayload.bytes,
        ecuAddress: target.rxId,
        requestedMask: 0xFF,
        isGmPlatform: effectiveGm,
      );

      if (!decodedList.isValidPositiveResponse) {
        final rawHex = listPayload.bytes
            .take(8)
            .map((b) => (b & 0xFF).toRadixString(16).padLeft(2, '0').toUpperCase())
            .join(' ');
        return EcuScanOutcome(
          target: target,
          state: EcuScanOutcomeState.unsupportedNrc,
          messageTurkish:
              'ECU geçerli UDS 59 02 pozitif yanıtı dönmedi (ham: $rawHex); temiz olarak varsayılmadı.',
          elapsedMs: watch.elapsedMilliseconds,
        );
      }

      if (decodedList.records.isEmpty) {
        return EcuScanOutcome(
          target: target,
          state: EcuScanOutcomeState.verifiedClean,
          protocolSource: DiagnosticProtocolSource.uds0x19,
          messageTurkish: 'Temiz Doğrulandı — Modülde kayıtlı arıza kodu yok (0 DTC).',
          elapsedMs: watch.elapsedMilliseconds,
        );
      }

      // 6. Her bulunan DTC için 19 04 Snapshot ve 19 06 Extended Data zenginleştirmesi
      final enriched = <UdsDtcRecord>[];
      for (final rec in decodedList.records) {
        cancellationToken?.throwIfCancelled();
        if (!readSnapshotsAndExtended || rec.rawDtcBytes.length < 3) {
          enriched.add(rec);
          continue;
        }
        final dtc3Hex = rec.rawDtcBytes
            .map((b) => (b & 0xFF).toRadixString(16).padLeft(2, '0').toUpperCase())
            .join();

        var snapshots = const <UdsSnapshotRecord>[];
        final snapFrame = await _sendUdsWithNrc78Support(
          sendCommand,
          '1904${dtc3Hex}FF',
          tuning: tuning,
          cancellationToken: cancellationToken,
        );
        if (snapFrame.isSuccess && snapFrame.lines.isNotEmpty) {
          final sp = _pickNonPendingPayload(IsoTpReassembler.reassemble(snapFrame.lines));
          if (sp != null) {
            snapshots = UdsDtcDecoder.decodeSnapshotByDtc(
              sp.bytes,
              extraVerifiedDids: extraVerifiedDids,
            );
          }
        }

        var extData = const <UdsExtendedDataRecord>[];
        final extFrame = await _sendUdsWithNrc78Support(
          sendCommand,
          '1906${dtc3Hex}FF',
          tuning: tuning,
          cancellationToken: cancellationToken,
        );
        if (extFrame.isSuccess && extFrame.lines.isNotEmpty) {
          final ep = _pickNonPendingPayload(IsoTpReassembler.reassemble(extFrame.lines));
          if (ep != null) {
            extData = UdsDtcDecoder.decodeExtendedDataByDtc(ep.bytes);
          }
        }

        enriched.add(rec.copyWith(snapshots: snapshots, extendedData: extData));
      }

      return EcuScanOutcome(
        target: target,
        state: EcuScanOutcomeState.faultsFound,
        protocolSource: DiagnosticProtocolSource.uds0x19,
        messageTurkish: '${enriched.length} adet servis düzeyinde arıza kaydı okundu.',
        dtcs: List.unmodifiable(enriched),
        elapsedMs: watch.elapsedMilliseconds,
      );
    } on ScanCancelledException {
      rethrow;
    } on DiagnosticSecurityException {
      rethrow;
    } on TimeoutException {
      if (allowedKwp.isNotEmpty) {
        try {
          final kwpOutcome = await _tryKwp2000Fallback(
            target: target,
            allowedKwpCommands: allowedKwp,
            sendCommand: sendCommand,
            tuning: tuning,
            watch: watch,
            cancellationToken: cancellationToken,
          );
          if (kwpOutcome != null) return kwpOutcome;
        } catch (_) {}
      }
      if (target.requiresSecondaryBus) {
        return EcuScanOutcome(
          target: target,
          state: EcuScanOutcomeState.secondaryBusRequired,
          messageTurkish: target.effectiveSecondaryBusHint,
          elapsedMs: watch.elapsedMilliseconds,
        );
      }
      return EcuScanOutcome(
        target: target,
        state: EcuScanOutcomeState.noResponseTimeout,
        messageTurkish:
            'Yanıt Yok / Zaman Aşımı (Modül araçta bulunmuyor veya kontak kapalı olabilir).',
        elapsedMs: watch.elapsedMilliseconds,
      );
    } catch (e) {
      return EcuScanOutcome(
        target: target,
        state: EcuScanOutcomeState.noResponseTimeout,
        messageTurkish:
            'Adaptör bağlantısı tarama sırasında kesildi (${target.txId}→${target.rxId}): $e',
        elapsedMs: watch.elapsedMilliseconds,
      );
    } finally {
      if (filterConfigured) {
        await _restoreDefaultFilters(
          sendCommand,
          tuning,
          is29BitBus: target.is29Bit,
        );
      }
    }
  }

  List<String> _resolveAllowedKwpCommands({
    required EcuTargetDefinition target,
    required OemProtocolProfile? protocolProfile,
  }) {
    if (protocolProfile != null) {
      return protocolProfile.allowedKwpCommands;
    }
    // Geriye uyumlu doğrudan çağrı (profil verilmemişse eski preferKwpFallback davranışı)
    if (target.preferKwpFallback) {
      return const <String>['1802FF00', '1800FF00', '17FF00'];
    }
    return const <String>['1802FF00', '1800FF00'];
  }

  /// Marka profilinin izin verdiği KWP2000-over-CAN salt-okunur yedeğini çalıştırır.
  Future<EcuScanOutcome?> _tryKwp2000Fallback({
    required EcuTargetDefinition target,
    required List<String> allowedKwpCommands,
    required AdapterCommandSender sendCommand,
    required AdapterTransportTuning tuning,
    required Stopwatch watch,
    ScanCancellationToken? cancellationToken,
  }) async {
    if (allowedKwpCommands.isEmpty) return null;
    await _sendGuarded(sendCommand, 'ATST ${tuning.detailAtstHex}', tuning);
    for (final kwpCmd in allowedKwpCommands) {
      cancellationToken?.throwIfCancelled();
      final frame = await _sendUdsWithNrc78Support(
        sendCommand,
        kwpCmd,
        tuning: tuning,
        cancellationToken: cancellationToken,
      );
      if (!frame.isSuccess || frame.lines.isEmpty) continue;
      final payload = _pickNonPendingPayload(IsoTpReassembler.reassemble(frame.lines));
      if (payload == null || payload.bytes.isEmpty) continue;
      if (payload.bytes[0] == 0x57 || payload.bytes[0] == 0x58) {
        final decoded = Kwp2000DtcDecoder.decodeResponse(
          payload.bytes,
          ecuAddress: target.rxId,
        );
        if (decoded.records.isEmpty) {
          return EcuScanOutcome(
            target: target,
            state: EcuScanOutcomeState.verifiedClean,
            protocolSource: decoded.protocolSource,
            messageTurkish:
                'Temiz Doğrulandı (${decoded.protocolSource.badgeLabel} — 0 DTC).',
            elapsedMs: watch.elapsedMilliseconds,
          );
        }
        return EcuScanOutcome(
          target: target,
          state: EcuScanOutcomeState.faultsFound,
          protocolSource: decoded.protocolSource,
          messageTurkish:
              '${decoded.records.length} adet arıza kaydı okundu (${decoded.protocolSource.badgeLabel}).',
          dtcs: decoded.records,
          elapsedMs: watch.elapsedMilliseconds,
        );
      }
    }
    return null;
  }

  /// Yalnızca yetkili ve kilitsiz/destekleyen hedef ECU'lara fiziksel adreslemeyle
  /// UDS `14 FF FF FF` gönderir; her ECU için gerçek sonucu ayrı raporlar.
  /// Reddedilen (SGW/NRC) hiçbir modül asla "temizlendi" gösterilmez.
  Future<List<EcuClearResult>> clearDtcsPhysically({
    required List<EcuTargetDefinition> targets,
    required ClearAuthorizationToken authorization,
    required AdapterCapabilityProfile adapterProfile,
    required AdapterCommandSender sendCommand,
  }) async {
    DiagnosticSecurityGuard.assertAllowedCommand(
      '14FFFFFF',
      clearAuthorization: authorization,
    );
    final tuning = adapterProfile.tuning;
    final results = <EcuClearResult>[];

    for (final target in targets) {
      if (target.requiresManualFlowControl && !tuning.supportsManualAtfc) {
        results.add(
          EcuClearResult(
            target: target,
            cleared: false,
            statusLabelTurkish: 'Adaptör Sınırı',
            detailTurkish:
                'Bu modüle erişmek için ELM327 v1.4 manuel akış kontrolü gerekli.',
          ),
        );
        continue;
      }

      try {
        await _sendGuarded(sendCommand, 'ATST ${tuning.detailAtstHex}', tuning);
        if (target.is29Bit) {
          await _sendGuarded(sendCommand, 'ATCP ${target.can29PriorityHex}', tuning);
          await _sendGuarded(sendCommand, 'ATSH ${target.can29Header6Hex}', tuning);
          await _sendGuarded(sendCommand, 'ATCRA ${target.rxId}', tuning);
          if (target.requiresManualFlowControl) {
            await _sendGuarded(sendCommand, 'ATFC SH ${target.txId}', tuning);
            await _sendGuarded(sendCommand, 'ATFC SD 30 00 00', tuning);
            await _sendGuarded(sendCommand, 'ATFC SM 1', tuning);
          }
        } else {
          await _sendGuarded(sendCommand, 'ATSH ${target.txId}', tuning);
          await _sendGuarded(sendCommand, 'ATCRA ${target.rxId}', tuning);
          if (target.requiresManualFlowControl) {
            await _sendGuarded(sendCommand, 'ATFC SH ${target.txId}', tuning);
            await _sendGuarded(sendCommand, 'ATFC SD 30 00 00', tuning);
            await _sendGuarded(sendCommand, 'ATFC SM 1', tuning);
          }
        }

        final frame = await _sendGuarded(
          sendCommand,
          '14FFFFFF',
          tuning,
          clearAuthorization: authorization,
        );
        var payload = _pickNonPendingPayload(IsoTpReassembler.reassemble(frame.lines));

        // 7F 14 78 (ResponsePending): NVRAM silinirken ek P2* bekle (14'ü körlemesine çift basma)
        final initNrc = payload != null
            ? UdsDtcDecoder.tryDecodeNegativeResponse(payload.bytes)
            : null;
        if (initNrc != null && initNrc.isResponsePending) {
          await Future<void>.delayed(const Duration(milliseconds: 450));
          // TesterPresent ile hattı canlı tutup 19 01 doğrulamasıyla kontrol etmek yerine
          // açıkça yanıt bekleniyor/tamamlanmadı bilgisi verilir (çift yazma yok).
          results.add(
            EcuClearResult(
              target: target,
              cleared: false,
              statusLabelTurkish: 'Yanıt Bekleniyor (NRC 0x78)',
              detailTurkish:
                  'ECU arıza hafızasını silerken P2* ek süre istedi (NRC 0x78); yeniden tarayarak temizlendiğini doğrulayın.',
              nrcCode: 0x78,
            ),
          );
          continue;
        }

        if (payload != null && payload.bytes.isNotEmpty && payload.bytes[0] == 0x54) {
          results.add(
            EcuClearResult(
              target: target,
              cleared: true,
              statusLabelTurkish: 'Temizlendi',
              detailTurkish: '${target.nameTurkish} arıza hafızası temizlendi (0x54).',
            ),
          );
          continue;
        }

        final nrc = payload != null
            ? UdsDtcDecoder.tryDecodeNegativeResponse(payload.bytes)
            : null;
        if (nrc != null) {
          final label = switch (nrc.nrcCode) {
            0x33 || 0x34 => 'SGW Kilitli (${nrc.nrcHex})',
            0x22 => 'Koşullar Uygun Değil (NRC 0x22)',
            0x11 => 'Desteklenmiyor (NRC 0x11)',
            _ => 'Reddedildi (${nrc.nrcHex})',
          };
          results.add(
            EcuClearResult(
              target: target,
              cleared: false,
              statusLabelTurkish: label,
              detailTurkish: nrc.messageTurkish,
              nrcCode: nrc.nrcCode,
            ),
          );
        } else {
          results.add(
            EcuClearResult(
              target: target,
              cleared: false,
              statusLabelTurkish: 'Yanıt Yok',
              detailTurkish: 'ECU arıza silme isteğine olumlu yanıt vermedi.',
            ),
          );
        }
      } on DiagnosticSecurityException {
        rethrow;
      } catch (e) {
        results.add(
          EcuClearResult(
            target: target,
            cleared: false,
            statusLabelTurkish: 'Bağlantı / Zaman Aşımı',
            detailTurkish: 'ECU arıza silme sırasında iletişim hatası: $e',
          ),
        );
      } finally {
        await _restoreDefaultFilters(
          sendCommand,
          tuning,
          is29BitBus: target.is29Bit,
        );
      }
    }

    return List.unmodifiable(results);
  }

  /// `7F <SID> 78` (`ResponsePending`) ara çerçevesini hata saymadan P2* süresince bekler.
  Future<ElmFrame> _sendUdsWithNrc78Support(
    AdapterCommandSender sendCommand,
    String command, {
    required AdapterTransportTuning tuning,
    ScanCancellationToken? cancellationToken,
  }) async {
    final frame = await _sendGuarded(sendCommand, command, tuning);
    if (!frame.isSuccess || frame.lines.isEmpty) return frame;

    final payloads = IsoTpReassembler.reassemble(frame.lines);
    final hasFinal = payloads.any((p) {
      final nrc = UdsDtcDecoder.tryDecodeNegativeResponse(p.bytes);
      return nrc == null || !nrc.isResponsePending;
    });
    if (hasFinal) return frame;

    // Yalnızca 7F xx 78 alındıysa P2* içinde yeniden sorgulamadan bekleme/boş okuma
    final deadline = DateTime.now().add(p2StarWaitTimeout);
    var tries = 0;
    while (DateTime.now().isBefore(deadline) && tries < maxResponsePendingRetries) {
      cancellationToken?.throwIfCancelled();
      tries++;
      await Future<void>.delayed(const Duration(milliseconds: 120));
      final retryFrame = await _sendGuarded(sendCommand, command, tuning);
      final retryPayloads = IsoTpReassembler.reassemble(retryFrame.lines);
      final retryHasFinal = retryPayloads.any((p) {
        final nrc = UdsDtcDecoder.tryDecodeNegativeResponse(p.bytes);
        return nrc == null || !nrc.isResponsePending;
      });
      if (retryHasFinal) return retryFrame;
    }
    return frame;
  }

  EcuPayload? _pickNonPendingPayload(List<EcuPayload> payloads) {
    if (payloads.isEmpty) return null;
    for (final p in payloads) {
      final nrc = UdsDtcDecoder.tryDecodeNegativeResponse(p.bytes);
      if (nrc == null || !nrc.isResponsePending) {
        return p;
      }
    }
    return payloads.last;
  }

  Future<ElmFrame> _sendGuarded(
    AdapterCommandSender sendCommand,
    String command,
    AdapterTransportTuning tuning, {
    ClearAuthorizationToken? clearAuthorization,
  }) async {
    DiagnosticSecurityGuard.assertAllowedCommand(
      command,
      clearAuthorization: clearAuthorization,
    );
    if (tuning.interCommandDelayMs > 0) {
      await Future<void>.delayed(Duration(milliseconds: tuning.interCommandDelayMs));
    }
    return sendCommand(command);
  }

  Future<void> _restoreDefaultFilters(
    AdapterCommandSender sendCommand,
    AdapterTransportTuning tuning, {
    bool is29BitBus = false,
  }) async {
    // ELM327 v2.1 klonlarının bir bölümü parametresiz ATCRA komutuna '?' döndüğü için
    // ATAR + ATCM 000 + ATCF 000 + ATCFC1 + ATCAF1 birlikte gönderilerek CAN RX filtresi
    // kesin biçimde temizlenir (tümü RAM-only salt-okunur AT komutlarıdır).
    for (final cmd in <String>[
      'ATFC SM 0',
      'ATCRA',
      'ATAR',
      'ATCM 000',
      'ATCF 000',
      if (is29BitBus) ...const <String>['ATCP 18', 'ATSH DB33F1'] else 'ATSH 7DF',
      'ATCFC1',
      'ATCAF1',
      'ATST ${tuning.detailAtstHex}',
    ]) {
      try {
        await sendCommand(cmd);
      } catch (_) {}
    }
  }
}
