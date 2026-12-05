import 'qr_saver_stub.dart'
    if (dart.library.js_interop) 'qr_saver_web.dart'
    as impl;

/// Asset path of Copei's DuitNow QR. Replace the file to change the QR.
const duitNowQrAsset = 'assets/payment/duitnow_qr.png';

/// Saves the DuitNow QR image to the customer's device so they can pick it
/// with "scan from gallery" in their banking app. Returns false where
/// saving isn't supported (the Pay screen then tells them to screenshot).
Future<bool> saveDuitNowQr() =>
    impl.saveAsset(duitNowQrAsset, 'copei-duitnow-qr.png');
