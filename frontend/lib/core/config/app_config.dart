import 'package:flutter_riverpod/flutter_riverpod.dart';

class AppConfig {
  const AppConfig({required this.apiBaseUrl});

  factory AppConfig.fromEnvironment() =>
      const AppConfig(apiBaseUrl: String.fromEnvironment('API_BASE_URL'));

  final String apiBaseUrl;

  Uri? get apiBaseUri {
    final uri = Uri.tryParse(apiBaseUrl.trim());
    if (uri == null ||
        (uri.scheme != 'http' && uri.scheme != 'https') ||
        uri.host.isEmpty ||
        uri.userInfo.isNotEmpty) {
      return null;
    }
    return uri;
  }

  bool get isValid => apiBaseUri != null;

  String? get validationMessage => isValid
      ? null
      : 'Set API_BASE_URL to your backend URL when launching the app. '
            'For the Android emulator, use http://10.0.2.2:8000.';
}

final appConfigProvider = NotifierProvider<AppConfigController, AppConfig>(
  AppConfigController.new,
);

class AppConfigController extends Notifier<AppConfig> {
  @override
  AppConfig build() => AppConfig.fromEnvironment();

  void setApiBaseUrl(String apiBaseUrl) {
    state = AppConfig(apiBaseUrl: apiBaseUrl.trim());
  }
}
