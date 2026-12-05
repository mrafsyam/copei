/**
 * Copei Coffee order log.
 *
 * A tiny Google Apps Script web app bound to the "Copei Coffee Orders"
 * spreadsheet. The app has no backend: when a customer taps "Send order on
 * WhatsApp", the app also POSTs the order here (fire-and-forget) and this
 * script adds one row to the Orders tab. WhatsApp stays the real order
 * record; this sheet is a convenience log for the owner.
 *
 * Paste this whole file into Extensions > Apps Script of the spreadsheet,
 * then Deploy > New deployment > Web app, Execute as: Me, Who has access:
 * Anyone. See order-log/README.md.
 */

var SHEET_NAME = 'Orders';
var HEADERS = ['Logged at', 'Placed at', 'Name', 'Phone', 'Pickup', 'Items', 'Qty', 'Total (RM)', 'Status', 'Notes'];
var MAX_TEXT = 500;
var MAX_ITEMS_TEXT = 4000;

function doGet() {
  return text_('Copei order log is running');
}

function doPost(e) {
  var lock = LockService.getScriptLock();
  try {
    var data = JSON.parse((e && e.postData && e.postData.contents) || '{}');
    var row = buildRow_(data);
    if (!row) return text_('ignored');

    lock.waitLock(10000);
    var sheet = getSheet_();
    if (isDuplicate_(sheet, row)) return text_('duplicate');
    sheet.appendRow(row);
    return text_('ok');
  } catch (err) {
    console.error(err);
    return text_('error');
  } finally {
    lock.releaseLock();
  }
}

/** Turns the app's JSON into a sheet row, or null if it doesn't look like an order. */
function buildRow_(d) {
  var name = clean_(d.name, MAX_TEXT);
  var phone = clean_(d.phone, 40);
  var lines = Array.isArray(d.lines) ? d.lines.slice(0, 50) : [];
  var total = Number(d.total);
  var placedAt = new Date(d.placedAt);
  if (!name || !phone || lines.length === 0 || !isFinite(total) || isNaN(placedAt.getTime())) {
    return null;
  }

  var qty = 0;
  var items = lines.map(function (l) {
    var q = Math.max(0, Math.floor(Number(l.quantity) || 0));
    qty += q;
    var addOns = l.addOnLabel ? ' ' + String(l.addOnLabel) : '';
    var lineTotal = Number(l.lineTotal) || 0;
    return q + 'x ' + String(l.title || '') + addOns + ' - RM ' + lineTotal.toFixed(2);
  }).join('\n');

  return [
    new Date(),
    placedAt,
    name,
    phone,
    clean_(d.pickup, 40),
    clean_(items, MAX_ITEMS_TEXT),
    qty,
    Math.round(total * 100) / 100,
    'New',
    ''
  ];
}

/** The same order sent twice (e.g. a retry) has the same placed-at time and phone. */
function isDuplicate_(sheet, row) {
  var last = sheet.getLastRow();
  if (last < 2) return false;
  var from = Math.max(2, last - 49); // only the last 50 orders
  var values = sheet.getRange(from, 2, last - from + 1, 3).getValues(); // Placed at, Name, Phone
  var placed = row[1].getTime();
  for (var i = 0; i < values.length; i++) {
    var v = values[i];
    if (v[0] instanceof Date && v[0].getTime() === placed && String(v[2]) === String(row[3]).replace(/^'/, '')) {
      return true;
    }
  }
  return false;
}

function getSheet_() {
  var ss = SpreadsheetApp.getActiveSpreadsheet();
  var sheet = ss.getSheetByName(SHEET_NAME);
  if (!sheet) {
    sheet = ss.insertSheet(SHEET_NAME);
    sheet.appendRow(HEADERS);
    sheet.setFrozenRows(1);
    sheet.getRange('D:D').setNumberFormat('@'); // keep the phone's leading 0
  }
  return sheet;
}

/** Trims, caps the length, and stops text like "=..." being read as a formula. */
function clean_(value, max) {
  var s = String(value == null ? '' : value).trim().slice(0, max);
  if (/^[=+\-@]/.test(s)) s = "'" + s;
  return s;
}

function text_(s) {
  return ContentService.createTextOutput(s).setMimeType(ContentService.MimeType.TEXT);
}

/** Run once from the editor to check the setup: adds a sample row. */
function testLogOrder() {
  var result = doPost({ postData: { contents: JSON.stringify({
    placedAt: new Date().toISOString(),
    name: 'Test Customer',
    phone: '0123456789',
    pickup: 'ASAP',
    total: 14,
    lines: [{ title: 'Latte (Iced, Hazelnut)', addOnLabel: '+ Extra Shot', quantity: 1, lineTotal: 14 }]
  }) } });
  console.log(result.getContent());
}
