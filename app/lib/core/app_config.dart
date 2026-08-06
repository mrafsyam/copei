/// Backend wiring for the Copei Coffee Apps Script API.
///
/// TODO(setup): [backendBaseUrl] is a placeholder until
/// setup-instructions/04-apps-script-deployment-setup.md is done — replace
/// it with the real "Web app URL" from that step. Everything will throw a
/// clear network error until then, which is expected.
abstract final class AppConfig {
  static const String backendBaseUrl =
      'TODO-REPLACE-WITH-APPS-SCRIPT-WEB-APP-URL';

  /// Matches the `API_KEY` Script Property set in
  /// setup-instructions/04-apps-script-deployment-setup.md (Step B). Keep
  /// these in sync — see backend/apps_script/README.md.
  static const String backendApiKey =
      '8a9b20cd9493902bb1865a6ed4da92fad00f6e59d287bc02';

  static const String defaultOutletId = 'main';
}
