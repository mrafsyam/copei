import 'package:web/web.dart' as web;

/// Web: triggers a normal browser download of the bundled asset. Flutter
/// web serves assets under `assets/<path>` relative to the page's base URL.
Future<bool> saveAsset(String assetPath, String fileName) async {
  final anchor = web.HTMLAnchorElement()
    ..href = 'assets/$assetPath'
    ..download = fileName;
  web.document.body?.append(anchor);
  anchor.click();
  anchor.remove();
  return true;
}
