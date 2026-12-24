import 'package:flutter/material.dart';

import '../core/widgets/obtik_brand_logo.dart';
import '../features/home/home_screen.dart';
import '../features/splash/obtik_splash_gate.dart';
import 'app_theme.dart';
import 'obtik_controller.dart';

/// Obtik: OBD & Araç Arıza Teşhis kök Material uygulaması.
class ObtikApp extends StatelessWidget {
  const ObtikApp({
    super.key,
    required this.controller,
    this.showLaunchDisclaimer = true,
    this.enableSplash = false,
    this.splashDuration = const Duration(milliseconds: 2000),
  });

  final ObtikController controller;
  final bool showLaunchDisclaimer;
  final bool enableSplash;
  final Duration splashDuration;

  @override
  Widget build(BuildContext context) {
    final homeScreen = HomeScreen(
      controller: controller,
      showLaunchDisclaimer: showLaunchDisclaimer,
    );
    return MaterialApp(
      title: ObtikBrand.fullAppName,
      debugShowCheckedModeBanner: false,
      theme: ObtikTheme.buildDarkTheme(),
      home: enableSplash
          ? ObtikSplashGate(
              duration: splashDuration,
              child: homeScreen,
            )
          : homeScreen,
    );
  }
}
