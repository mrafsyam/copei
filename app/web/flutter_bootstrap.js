{{flutter_js}}
{{flutter_build_config}}

// Default Flutter Web loading fetches the CanvasKit renderer from Google's
// CDN (gstatic.com) even though flutter build web already bundles a local
// copy under canvaskit/. Force the local copy: it's already on this
// server, and it avoids depending on an external CDN being reachable
// (which fails outright in some restricted/offline environments).
_flutter.loader.load({
  config: {
    canvasKitBaseUrl: "canvaskit/",
  },
});
