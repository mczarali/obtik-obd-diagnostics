import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:obtik/app/obtik_app.dart';
import 'package:obtik/app/obtik_controller.dart';
import 'package:obtik/core/config/app_environment.dart';
import 'package:obtik/core/config/secure_config_service.dart';
import 'package:obtik/core/logging/diagnostic_logger.dart';
import 'package:obtik/core/storage/local_database.dart';
import 'package:obtik/features/fuel/fuel_price_service.dart';
import 'package:sqflite_common_ffi/sqflite_ffi.dart';

void main() {
  setUpAll(() {
    sqfliteFfiInit();
  });

  testWidgets('Obtik ana ekranı dar telefonda taşma yapmaz ve 5 ana modülü gösterir',
      (WidgetTester tester) async {
    tester.view.physicalSize = const Size(360, 780);
    tester.view.devicePixelRatio = 1.0;
    addTearDown(() {
      tester.view.resetPhysicalSize();
      tester.view.resetDevicePixelRatio();
    });

    final db = LocalDatabase(
      databaseFactoryOverride: databaseFactoryFfiNoIsolate,
      customPath: inMemoryDatabasePath,
    );
    final logger = DiagnosticLogger();
    final controller = ObtikController(
      database: db,
      secureConfig: SecureConfigService(
        store: InMemorySecureKeyValueStore(),
        environment: const AppEnvironment(projectNumber: '330798354405'),
      ),
      logger: logger,
      fuelPriceService: FuelPriceService(
        database: db,
        logger: logger,
        httpClient: MockClient((_) async => http.Response('{}', 200)),
      ),
    );
    await controller.initialize();
    addTearDown(() async {
      controller.dispose();
      await db.close();
    });

    await tester.pumpWidget(
      ObtikApp(controller: controller, showLaunchDisclaimer: false),
    );
    await tester.pumpAndSettle();

    expect(find.text('Obtik'), findsOneWidget);
    expect(find.text('Araç Seçilmedi'), findsOneWidget);
    expect(find.text('Citroën C4 1.6 HDi'), findsNothing);
    expect(find.byKey(const Key('no_vehicle_prompt_card')), findsOneWidget);
    expect(controller.vehicles, isEmpty);
    expect(controller.activeVehicle, isNull);
    expect(find.text('Arıza Kodlarını Tara'), findsOneWidget);
    await tester.scrollUntilVisible(
      find.text('Gösterge Modları'),
      160,
    );
    expect(find.text('Gösterge Modları'), findsOneWidget);

    await tester.scrollUntilVisible(
      find.text('Sürüş Esnasında Hata Analiz Asistanı'),
      200,
    );
    expect(find.text('Sürüş Esnasında Hata Analiz Asistanı'), findsOneWidget);

    await tester.scrollUntilVisible(
      find.text('Canlı Sensör Verilerini İzle'),
      200,
    );
    expect(find.text('Canlı Sensör Verilerini İzle'), findsOneWidget);

    await tester.scrollUntilVisible(
      find.text('Aracıma Dair Bilgiler'),
      200,
    );
    expect(find.text('Aracıma Dair Bilgiler'), findsOneWidget);
  });
}
