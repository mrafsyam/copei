/**
 * Copei Coffee backend — Phase 0 placeholder.
 *
 * This is intentionally minimal: it only proves the Apps Script Web App
 * deployment works end to end. The real API endpoints (menu, orders,
 * stamps, vouchers, HitPay webhook) are added in Phase 1 — when that code
 * is ready, you'll be asked to replace the contents of this file with the
 * updated version and create a new deployment.
 */
function doGet(e) {
  var payload = {
    status: 'ok',
    message: 'Copei Coffee API is running',
    time: new Date().toISOString(),
  };
  return ContentService
    .createTextOutput(JSON.stringify(payload))
    .setMimeType(ContentService.MimeType.JSON);
}
