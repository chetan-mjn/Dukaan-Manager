/// TEMPORARY: Module-level configuration flag for Intern 4.
/// Switch [useMockData] to `false` once Intern 3's backend endpoints and
/// Intern 1's shared HTTP/auth client are ready.
class DukaanPartiesConfig {
  DukaanPartiesConfig._();

  /// Single flag to switch between mock and live API repositories.
  static bool useMockData = true;

  /// TEMPORARY: Replace with Intern 1/Intern 3 shared API base URL config.
  static const String baseUrl = String.fromEnvironment(
    'API_BASE_URL',
    defaultValue: 'http://10.0.2.2:8000',
  );
}
