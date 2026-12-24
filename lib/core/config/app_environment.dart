/// Derleme zamanı (--dart-define veya --dart-define-from-file) ortam değişkenlerini okur.
/// Güvenlik gereği kaynak kod içine açık metin API anahtarı gömülmez.
class AppEnvironment {
  const AppEnvironment({
    this.buildTimeApiKey = _defaultBuildTimeApiKey,
    this.projectName = _defaultProjectName,
    this.projectNumber = _defaultProjectNumber,
    this.aiModel = _defaultAiModel,
  });

  static const String _defaultBuildTimeApiKey = String.fromEnvironment(
    'AI_API_KEY',
    defaultValue: '',
  );
  static const String _defaultProjectName = String.fromEnvironment(
    'AI_PROJECT_NAME',
    defaultValue: '',
  );
  static const String _defaultProjectNumber = String.fromEnvironment(
    'AI_PROJECT_NUMBER',
    defaultValue: '',
  );
  static const String _defaultAiModel = String.fromEnvironment(
    'AI_MODEL',
    defaultValue: 'gemini-2.5-flash',
  );

  final String buildTimeApiKey;
  final String projectName;
  final String projectNumber;
  final String aiModel;

  bool get hasBuildTimeApiKey => buildTimeApiKey.trim().isNotEmpty;
}
