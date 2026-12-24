import 'package:flutter_test/flutter_test.dart';
import 'package:obtik/core/config/app_environment.dart';
import 'package:obtik/core/config/secure_config_service.dart';
import 'package:obtik/core/logging/diagnostic_logger.dart';

void main() {
  group('SecureConfigService ve Sıfır İsraf API Politikası', () {
    test('Derleme zamanı anahtarı güvenli depoya mühürlenir ve maskelenir',
        () async {
      final store = InMemorySecureKeyValueStore();
      final service = SecureConfigService(
        store: store,
        environment: const AppEnvironment(
          buildTimeApiKey: 'AQ.TestSecretKey1234567890XYZ',
          projectName: 'projects/330798354405',
          projectNumber: '330798354405',
          aiModel: 'gemini-2.5-flash',
        ),
      );

      await service.initializeAndSeedIfPresent();

      expect(await service.hasApiKey(), isTrue);
      expect(await service.getApiKey(), 'AQ.TestSecretKey1234567890XYZ');

      final cfg = await service.getProjectConfig();
      expect(cfg.maskedApiKey, 'AQ.T••••••0XYZ');
      expect(cfg.maskedApiKey.contains('TestSecretKey'), isFalse);
      expect(cfg.projectNumber, '330798354405');
    });

    test('Kullanıcı anahtarı sildikten sonra otomatik yeniden tohumlanmaz',
        () async {
      final store = InMemorySecureKeyValueStore();
      const env = AppEnvironment(buildTimeApiKey: 'AQ.SeedKey9999999999');

      final first = SecureConfigService(store: store, environment: env);
      await first.initializeAndSeedIfPresent();
      expect(await first.hasApiKey(), isTrue);

      await first.clearApiKey();
      expect(await first.hasApiKey(), isFalse);

      final second = SecureConfigService(store: store, environment: env);
      await second.initializeAndSeedIfPresent();
      expect(await second.hasApiKey(), isFalse);
    });

    test('Sıfır İsraf Politikası deterministik işlemleri kesin engeller',
        () async {
      final store = InMemorySecureKeyValueStore();
      final service = SecureConfigService(store: store);
      await service.setApiKey('AQ.ValidSyntheticTestKey1234');

      for (final deterministic in [
        AiRequestCategory.staticPidDecoding,
        AiRequestCategory.liveGaugeRendering,
        AiRequestCategory.fuelCostCalculation,
        AiRequestCategory.basicThresholdCheck,
        AiRequestCategory.vehicleSpecLookup,
      ]) {
        final decision = await service.evaluateRemoteAiAccess(
          category: deterministic,
          compressedSampleCount: 50,
          isCompressedPayload: true,
        );
        expect(decision.allowed, isFalse);
      }

      final rawDenied = await service.evaluateRemoteAiAccess(
        category: AiRequestCategory.postDriveSynthesis,
        compressedSampleCount: 50,
        isCompressedPayload: false,
      );
      expect(rawDenied.allowed, isFalse);

      final lowSamples = await service.evaluateRemoteAiAccess(
        category: AiRequestCategory.postDriveSynthesis,
        compressedSampleCount: 2,
        isCompressedPayload: true,
      );
      expect(lowSamples.allowed, isFalse);

      final t0 = DateTime(2026, 12, 3, 12, 0, 0);
      final approved = await service.evaluateRemoteAiAccess(
        category: AiRequestCategory.postDriveSynthesis,
        compressedSampleCount: 15,
        isCompressedPayload: true,
        now: t0,
      );
      expect(approved.allowed, isTrue);

      service.markRemoteCallCompleted(t0);
      final rateLimited = await service.evaluateRemoteAiAccess(
        category: AiRequestCategory.postDriveSynthesis,
        compressedSampleCount: 15,
        isCompressedPayload: true,
        now: t0.add(const Duration(seconds: 5)),
      );
      expect(rateLimited.allowed, isFalse);
    });
  });

  group('DiagnosticLogger Maskeleme', () {
    test('Günlük kayıtlarında AQ, AIza ve Bearer anahtarlarını gizler', () {
      final logger = DiagnosticLogger(maxEntries: 5);
      logger.info(
        'API',
        'Anahtar AQ.SyntheticLoggerRedactionTest123 ve Bearer gizliToken123456',
      );
      final line = logger.entries.first.formatLine();
      expect(line.contains('SyntheticLogger'), isFalse);
      expect(line.contains('gizliToken'), isFalse);
      expect(line.contains('AQ.[GİZLİ]'), isTrue);
      expect(line.contains('Bearer [GİZLİ]'), isTrue);
    });
  });
}
