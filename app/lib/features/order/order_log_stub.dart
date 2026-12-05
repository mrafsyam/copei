import 'dart:convert';
import 'dart:io';

/// Android/iOS: a plain POST in the background. Apps Script answers with a
/// redirect we don't follow; the row is already written by then.
bool sendOrderLog(String url, String body) {
  Future<void> send() async {
    final client = HttpClient()
      ..connectionTimeout = const Duration(seconds: 10);
    try {
      final request = await client.postUrl(Uri.parse(url));
      request.headers.contentType = ContentType(
        'text',
        'plain',
        charset: 'utf-8',
      );
      request.add(utf8.encode(body));
      await (await request.close()).drain<void>();
    } catch (_) {
      // Logging is best-effort.
    } finally {
      client.close();
    }
  }

  send();
  return true;
}
