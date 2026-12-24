import 'package:flutter/material.dart';

import 'app/obtik_app.dart';
import 'app/obtik_controller.dart';
import 'core/config/secure_config_service.dart';
import 'core/logging/diagnostic_logger.dart';
import 'core/storage/local_database.dart';
import 'features/dtc/services/offline_dtc_catalog_repository.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();

  final logger = DiagnosticLogger();
  final database = LocalDatabase();
  final offlineDtcCatalog = OfflineDtcCatalogRepository();
  final secureConfig = SecureConfigService(
    store: FlutterSecureKeyValueStore(),
  );

  final controller = ObtikController(
    database: database,
    secureConfig: secureConfig,
    logger: logger,
    offlineDtcCatalog: offlineDtcCatalog,
    autoCheckUpdatesOnStartup: true,
  );
  await controller.initialize();
  logger.info('Sistem', 'Obtik başlatıldı.');

  runApp(
    ObtikApp(
      controller: controller,
      enableSplash: true,
    ),
  );
}
