import 'dart:js_interop';

import 'package:web/web.dart' as web;

/// Web: navigator.sendBeacon queues a text/plain POST that the browser
/// finishes even if the page goes to WhatsApp straight after. It needs no
/// CORS preflight and we never read the reply.
bool sendOrderLog(String url, String body) {
  try {
    if (web.window.navigator.sendBeacon(url, body.toJS)) return true;
  } catch (_) {
    // Fall through to fetch.
  }
  web.window
      .fetch(
        url.toJS,
        web.RequestInit(
          method: 'POST',
          mode: 'no-cors',
          keepalive: true,
          body: body.toJS,
          headers:
              {'Content-Type': 'text/plain;charset=utf-8'}.jsify()!
                  as web.HeadersInit,
        ),
      )
      .toDart
      .ignore();
  return true;
}
