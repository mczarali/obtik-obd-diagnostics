import 'package:flutter_test/flutter_test.dart';
import 'package:obtik/obd/models/adapter_capability_profile.dart';
import 'package:obtik/obd/protocol/adapter_capability_profiler.dart';
import 'package:obtik/obd/protocol/diagnostic_security_guard.dart';
import 'package:obtik/obd/protocol/elm327_framer.dart';

void main() {
  group('DiagnosticSecurityGuard — Salt-Okunur & EEPROM Koruma Yasası', () {
    test('İzinli salt-okunur OBD-II, UDS 0x19/0x22/0x3E, KWP 0x17/0x18 ve ATPPS geçer', () {
      for (final cmd in [
        '0100',
        '010C',
        '020200',
        '03',
        '07',
        '0902',
        '0A',
        '1901FF',
        '1902FF',
        '1904017100FF',
        '1906017100FF',
        '190A',
        '1915',
        '22F190',
        '3E00',
        '3E80',
        '17FF00',
        '1802FF00',
        'ATPPS',
        'ATFC SH 752',
        'ATFC SD 30 00 00',
        'ATFC SM 1',
        'STI',
        'STDI',
      ]) {
        expect(
          () => DiagnosticSecurityGuard.assertAllowedCommand(cmd),
          returnsNormally,
          reason: '$cmd izinli salt-okunur komut olmalıdır',
        );
      }
    });

    test('Yasaklı UDS yazma/kodlama/flash/reset SID ve 10 03 keşif komutlarını kesin engeller', () {
      for (final forbidden in [
        '1101',
        '2EF190AABB',
        '2F010203',
        '3101FF00',
        '34004400',
        '3601AABB',
        '37',
        '3D140000',
        '1003',
      ]) {
        expect(
          () => DiagnosticSecurityGuard.assertAllowedCommand(forbidden),
          throwsA(isA<DiagnosticSecurityException>()),
          reason: '$forbidden kesin engellenmelidir',
        );
      }
    });

    test('Adaptör EEPROM değiştiren ATPP, ATCV ve AT@3 yazma komutlarını kesin engeller', () {
      for (final eepromWrite in [
        'ATPP 0C SV 23',
        'ATPP0CSV23',
        'ATPP 0C ON',
        'ATPP 0C OFF',
        'ATPP FF OFF',
        'ATCV0000',
        'ATCV 1250',
        'AT@3 MYADAPTER',
      ]) {
        expect(
          () => DiagnosticSecurityGuard.assertAllowedCommand(eepromWrite),
          throwsA(isA<DiagnosticSecurityException>()),
          reason: '$eepromWrite EEPROM yazma komutu engellenmelidir',
        );
      }
    });

    test('0x04 ve 0x14 yalnızca ClearAuthorizationToken + RPM == 0 ile izinlidir', () {
      expect(
        () => DiagnosticSecurityGuard.assertAllowedCommand('04'),
        throwsA(isA<DiagnosticSecurityException>()),
      );
      expect(
        () => DiagnosticSecurityGuard.assertAllowedCommand('14FFFFFF'),
        throwsA(isA<DiagnosticSecurityException>()),
      );

      final token = ClearAuthorizationToken.issue(
        parkedIgnitionOnConfirmed: true,
        measuredRpm: 0,
      );
      expect(
        () => DiagnosticSecurityGuard.assertAllowedCommand(
          '14FFFFFF',
          clearAuthorization: token,
        ),
        returnsNormally,
      );

      // Motor çalışıyorsa (RPM > 0) token üretimi kesinlikle reddedilir
      expect(
        () => ClearAuthorizationToken.issue(
          parkedIgnitionOnConfirmed: true,
          measuredRpm: 820,
        ),
        throwsA(isA<EngineRunningClearBlockedException>()),
      );
    });
  });

  group('AdapterCapabilityProfiler — Sürüm Matrisi, Ağırlıklı Puanlama ve Önbellek', () {
    ElmFrame okFrame([String line = 'OK']) => ElmFrame(
          rawText: line,
          lines: [line],
          status: ElmFrameStatus.ok,
        );
    ElmFrame unknownFrame() => const ElmFrame(
          rawText: '?',
          lines: [],
          status: ElmFrameStatus.unknownCommand,
        );

    test('Komut matrisi v1.0->v2.3 + STN kapsar ve HİÇBİR ATPP EEPROM yazması içermez', () {
      final matrix = AdapterCapabilityProfiler.buildReadOnlyMatrix();
      expect(matrix.length, greaterThanOrEqualTo(114));
      final groups = matrix.map((e) => e.versionGroup).toSet();
      expect(
        groups,
        containsAll([
          'v1.0',
          'v1.1',
          'v1.2',
          'v1.3',
          'v1.4',
          'v1.4b',
          'v2.0',
          'v2.1',
          'v2.2',
          'v2.3',
          'STN',
        ]),
      );
      for (final probe in matrix) {
        final compact = probe.command.replaceAll(' ', '').toUpperCase();
        expect(compact.startsWith('ATCV'), isFalse, reason: 'ATCV EEPROM kalibrasyonunu bozar');
        expect(compact.startsWith('AT@3'), isFalse, reason: 'AT@3 OTP EEPROM yazar');
        expect(compact == 'ATSI' || compact == 'ATFI', isFalse, reason: 'Aktif K-Line başlatması yapılmamalı');
        expect(compact.startsWith('ATSP'), isFalse, reason: 'Probing sırasında EEPROM yazan ATSP yerine RAM-only ATTP kullanılmalı');
        expect(
          () => DiagnosticSecurityGuard.assertAllowedCommand(probe.command),
          returnsNormally,
          reason: 'Matris komutu ${probe.command} salt-okunur güvenlikten geçmeli',
        );
      }
    });

    test('Senaryo A (Gerçek PIC18F25K80): 103/114 yeşil, ATPPS (PPS KO) ve v1.3 önemsiz ? olsa da v1.4/v1.4b yeşil -> pic18FullCommandSet', () async {
      final sent = <String>[];
      const nonCriticalFails = {
        'ATPPS',
        'ATFE',
        'ATJS',
        'ATJE',
        'ATIFR0',
        'ATAMC',
        'ATAMT20',
        'ATCTM1',
        'ATCTM5',
        'ATFT',
        'AT@2',
      };
      final profiler = AdapterCapabilityProfiler(
        postResetDelay: Duration.zero,
      );

      final profile = await profiler.runFullCapabilityTest(
        adapterKey: 'AA:BB:CC:11:22:33',
        sendCommand: (cmd) async {
          sent.add(cmd);
          if (cmd == 'ATZ' || cmd == 'ATI') return okFrame('ELM327 v1.5');
          if (cmd.startsWith('ST')) return unknownFrame();
          if (nonCriticalFails.contains(cmd)) return unknownFrame();
          return okFrame();
        },
      );

      expect(profile.hardwareClass, AdapterHardwareClass.pic18FullCommandSet);
      expect(profile.v14CriticalGatesPassed, isTrue);
      expect(profile.v14bCriticalGatesPassed, isTrue);
      expect(profile.tuning.supportsManualAtfc, isTrue);
      expect(profile.tuning.psaSubModulesReady, isTrue);
      expect(profile.nonCriticalFailureCount, greaterThan(0));
      expect(profile.summaryTurkish, contains('PIC18'));
      expect(profile.explanationTurkish, contains('PPS KO'));
      // Bitişte adaptör temiz başlatmaya döndürülmüş olmalı
      expect(sent.last, isNot('ATFC SM 1'));
      expect(sent.where((c) => c == 'ATZ').length, greaterThanOrEqualTo(2));
      // JSONL dışa aktarma geçerli olmalı
      final jsonl = profile.toJsonl();
      expect(jsonl.split('\n').where((l) => l.trim().isNotEmpty).length, greaterThanOrEqualTo(114));
    });

    test('Senaryo B (Sahte Klon v2.1): ATI ELM327 v2.1 ama ATFC SM 1 / ATAL / ATCF700 ? -> restrictedClone', () async {
      final profiler = AdapterCapabilityProfiler(postResetDelay: Duration.zero);
      final profile = await profiler.runFullCapabilityTest(
        adapterKey: 'DE:AD:BE:EF:00:21',
        sendCommand: (cmd) async {
          if (cmd == 'ATZ' || cmd == 'ATI') return okFrame('ELM327 v2.1');
          if (cmd.startsWith('ST')) return unknownFrame();
          if (cmd.startsWith('ATFC') || cmd == 'ATAL' || cmd.startsWith('ATCF')) {
            return unknownFrame();
          }
          return okFrame();
        },
      );

      expect(profile.hardwareClass, AdapterHardwareClass.restrictedClone);
      expect(profile.v14CriticalGatesPassed, isFalse);
      expect(profile.tuning.supportsManualAtfc, isFalse);
      expect(profile.tuning.interCommandDelayMs, inInclusiveRange(50, 100));
      expect(profile.tuning.psaSubModulesReady, isFalse);
    });

    test('Senaryo C (STN2120 / OBDLink): STI/STDI/STVR/STPX pozitif -> stnGenuine', () async {
      final profiler = AdapterCapabilityProfiler(postResetDelay: Duration.zero);
      final profile = await profiler.runFullCapabilityTest(
        adapterKey: 'OBDLink-MX-01',
        sendCommand: (cmd) async {
          if (cmd == 'ATZ' || cmd == 'ATI') return okFrame('ELM327 v1.4b');
          if (cmd == 'STI') return okFrame('STN2120 v5.6.5');
          if (cmd == 'STDI') return okFrame('OBDLink MX+ r2.0');
          if (cmd == 'STVR') return okFrame('STN2120 v5.6.5');
          if (cmd.startsWith('ST')) return okFrame('OK');
          return okFrame();
        },
      );

      expect(profile.hardwareClass, AdapterHardwareClass.stnGenuine);
      expect(profile.tuning.supportsStpx, isTrue);
      expect(profile.tuning.bufferSizeBytes, greaterThanOrEqualTo(2048));
      expect(profile.tuning.interCommandDelayMs, 0);
    });

    test('Hızlı bağlantı önbellekteki adaptörde 114 komutu tekrar koşmaz, yalnızca hızlı parmak izi doğrular', () async {
      final cache = InMemoryAdapterProfileCache();
      final profiler = AdapterCapabilityProfiler(
        cache: cache,
        postResetDelay: Duration.zero,
      );

      var fullCount = 0;
      await profiler.profileOrLoadCached(
        adapterKey: 'MAC-FAST-01',
        sendCommand: (cmd) async {
          fullCount++;
          if (cmd == 'ATZ' || cmd == 'ATI') return okFrame('ELM327 v1.5');
          if (cmd.startsWith('ST') || cmd == 'ATPPS') return unknownFrame();
          return okFrame();
        },
      );
      expect(fullCount, greaterThanOrEqualTo(114));

      var quickCount = 0;
      final second = await profiler.profileOrLoadCached(
        adapterKey: 'MAC-FAST-01',
        sendCommand: (cmd) async {
          quickCount++;
          if (cmd == 'ATI') return okFrame('ELM327 v1.5');
          return okFrame();
        },
      );
      expect(second.hardwareClass, AdapterHardwareClass.pic18FullCommandSet);
      expect(second.loadedFromCache, isTrue);
      expect(quickCount, lessThanOrEqualTo(5));
    });
  });
}
