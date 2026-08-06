/**
 * Copei Coffee backend — Google Apps Script Web App bound to the
 * "Copei Coffee DB" spreadsheet.
 *
 * Phase 1 scope: menu, order create/status, stamp accrual, reward
 * redemption, guest→member stamp conversion, HitPay webhook receiver.
 * Phase 2 added: member registration (+ welcome voucher), profile
 * fetch/update — needed by the Flutter app's sign-up and profile screens.
 * Everything lives in one file on purpose, so the manual "paste this into
 * the Apps Script editor" step (setup-instructions/04) stays a single
 * copy-paste instead of juggling multiple files.
 *
 * Required Script Properties (Project Settings → Script Properties):
 *   API_KEY      — shared secret the Flutter app sends on write requests.
 *   HITPAY_SALT  — HitPay's webhook signing salt (only needed once HitPay
 *                  is set up; the webhook branch fails cleanly without it).
 */

// ===================== Routing =====================

function doGet(e) {
  try {
    var action = e.parameter.action;
    switch (action) {
      case undefined:
      case null:
      case '':
      case 'ping':
        return okResponse_({ message: 'Copei Coffee API is running', time: nowIso_() });
      case 'menu':
        return okResponse_(MenuService_getMenu());
      case 'orderStatus':
        return okResponse_(OrderService_getOrderStatus(e.parameter.orderId));
      case 'memberOrders':
        return okResponse_(OrderService_getMemberOrders(e.parameter.memberId));
      case 'member':
        return okResponse_(MemberService_getMember(e.parameter.memberId));
      default:
        return errorResponse_('Unknown action: ' + action);
    }
  } catch (err) {
    return errorResponse_(err.message);
  }
}

function doPost(e) {
  try {
    if (e.parameter.action === 'hitpayWebhook') {
      return okResponse_(HitPayWebhook_handle(e));
    }
    var body = JSON.parse(e.postData.contents);
    switch (body.action) {
      case 'createOrder':
        return okResponse_(OrderService_createOrder(body));
      case 'updateOrderStatus':
        return okResponse_(OrderService_updateOrderStatus(body));
      case 'redeemReward':
        return okResponse_(LoyaltyService_redeemReward(body));
      case 'convertGuestOrders':
        return okResponse_(LoyaltyService_convertGuestOrders(body));
      case 'registerMember':
        return okResponse_(MemberService_registerMember(body));
      case 'updateMember':
        return okResponse_(MemberService_updateMember(body));
      default:
        return errorResponse_('Unknown action: ' + body.action);
    }
  } catch (err) {
    return errorResponse_(err.message);
  }
}

// ===================== Menu =====================

function MenuService_getMenu() {
  var sheet = getSheet_('MenuItems');
  var items = getRowsAsObjects_(sheet).filter(function (r) {
    return String(r.available).toUpperCase() === 'TRUE';
  });
  items.sort(function (a, b) { return Number(a.sortOrder || 0) - Number(b.sortOrder || 0); });
  return items.map(function (r) {
    return {
      itemId: r.itemId,
      category: r.category,
      name: r.name,
      description: r.description,
      priceIced: r.priceIced === '' ? null : Number(r.priceIced),
      priceHot: r.priceHot === '' ? null : Number(r.priceHot),
      badge: r.badge || null,
    };
  });
}

// ===================== Orders =====================

function OrderService_createOrder(body) {
  requireApiKey_(body);
  var items = body.items;
  if (!items || !items.length) throw new Error('Order must contain at least one item.');
  var customerType = body.memberId ? 'member' : 'guest';
  if (customerType === 'guest' && !body.guestPhone) {
    throw new Error('guestPhone is required for guest orders.');
  }

  var menuById = keyBy_(getRowsAsObjects_(getSheet_('MenuItems')), 'itemId');
  var subtotal = 0;
  var resolvedItems = items.map(function (line) {
    var menuItem = menuById[line.itemId];
    if (!menuItem) throw new Error('Unknown menu item: ' + line.itemId);
    if (String(menuItem.available).toUpperCase() !== 'TRUE') {
      throw new Error(menuItem.name + ' is not currently available.');
    }
    var variant = line.variant === 'hot' ? 'hot' : 'iced';
    var basePrice = Number(variant === 'hot' ? menuItem.priceHot : menuItem.priceIced);
    if (!basePrice) throw new Error('No ' + variant + ' price set for ' + menuItem.name);
    var addOnTotal = (line.addOns || []).reduce(function (sum, a) { return sum + (Number(a.price) || 0); }, 0);
    var quantity = line.quantity || 1;
    var lineTotal = (basePrice + addOnTotal) * quantity;
    subtotal += lineTotal;
    return {
      itemId: line.itemId,
      name: menuItem.name,
      variant: variant,
      addOns: line.addOns || [],
      quantity: quantity,
      lineTotal: lineTotal,
    };
  });

  // Voucher/discount validation lands in Phase 4 — for now the caller-supplied
  // discount is trusted as-is. Revisit before Phase 4 ships.
  var discount = Number(body.discount || 0);
  var total = Math.max(subtotal - discount, 0);
  var orderId = newOrderId_();

  appendObjectRow_(getSheet_('Orders'), {
    orderId: orderId,
    createdAt: nowIso_(),
    customerType: customerType,
    memberId: body.memberId || '',
    guestName: body.guestName || '',
    guestPhone: body.guestPhone || '',
    items: JSON.stringify(resolvedItems),
    subtotal: subtotal,
    discount: discount,
    total: total,
    paymentStatus: 'Pending',
    paymentMethod: '',
    orderStatus: 'Received',
    pickupTime: body.pickupTime || 'ASAP',
    outletId: body.outletId || 'main',
    hitpayReferenceId: '',
  });

  return { orderId: orderId, subtotal: subtotal, discount: discount, total: total };
}

function OrderService_getOrderStatus(orderId) {
  if (!orderId) throw new Error('orderId is required.');
  var row = findRowObjectByColumn_(getSheet_('Orders'), 'orderId', orderId);
  if (!row) throw new Error('Order not found: ' + orderId);
  return OrderService_toSummary_(row);
}

// Order history (Phase 3, members only) — newest first.
function OrderService_getMemberOrders(memberId) {
  if (!memberId) throw new Error('memberId is required.');
  var rows = getRowsAsObjects_(getSheet_('Orders')).filter(function (r) {
    return r.memberId === memberId;
  });
  rows.sort(function (a, b) {
    return new Date(b.createdAt).getTime() - new Date(a.createdAt).getTime();
  });
  return rows.map(OrderService_toSummary_);
}

function OrderService_toSummary_(row) {
  return {
    orderId: row.orderId,
    createdAt: row.createdAt,
    orderStatus: row.orderStatus,
    paymentStatus: row.paymentStatus,
    pickupTime: row.pickupTime,
    total: Number(row.total),
    items: JSON.parse(row.items || '[]'),
  };
}

// Used by the future admin panel (Phase 7) to move an order through
// Received → Preparing → Ready → Completed.
function OrderService_updateOrderStatus(body) {
  requireApiKey_(body);
  if (!body.orderId || !body.orderStatus) throw new Error('orderId and orderStatus are required.');
  var sheet = getSheet_('Orders');
  var rowNumber = findRowNumberByColumn_(sheet, 'orderId', body.orderId);
  if (rowNumber === -1) throw new Error('Order not found: ' + body.orderId);
  updateRowFields_(sheet, rowNumber, { orderStatus: body.orderStatus });
  return { orderId: body.orderId, orderStatus: body.orderStatus };
}

// Called by the HitPay webhook once a payment is confirmed. Not exposed as
// a doPost action directly — only ever triggered server-side.
function OrderService_markPaid_(orderId, hitpayReferenceId, paymentMethod) {
  var sheet = getSheet_('Orders');
  var rowNumber = findRowNumberByColumn_(sheet, 'orderId', orderId);
  if (rowNumber === -1) throw new Error('Order not found for payment confirmation: ' + orderId);
  updateRowFields_(sheet, rowNumber, {
    paymentStatus: 'Paid',
    paymentMethod: paymentMethod || '',
    hitpayReferenceId: hitpayReferenceId || '',
  });
  var order = getRowObjectByRowNumber_(sheet, rowNumber);
  if (order.memberId) {
    LoyaltyService_accrueStamps_(order.memberId, Number(order.total));
  }
  return order;
}

// ===================== Members =====================

// Auto-enrollment + Welcome Reward, per requirements.md §3.1/§3.4: called
// right after Firebase sign-up succeeds. Idempotent — calling it again for
// an already-registered memberId just returns their existing record
// instead of erroring or issuing a second welcome voucher.
function MemberService_registerMember(body) {
  requireApiKey_(body);
  if (!body.memberId) throw new Error('memberId is required.');
  var result;
  withLock_(function () {
    var membersSheet = getSheet_('Members');
    var existing = findRowObjectByColumn_(membersSheet, 'memberId', body.memberId);
    if (existing) {
      result = {
        memberId: existing.memberId,
        stampBalance: Number(existing.stampBalance || 0),
        alreadyRegistered: true,
        welcomeVoucher: null,
      };
      return;
    }

    appendObjectRow_(membersSheet, {
      memberId: body.memberId,
      name: body.name || '',
      email: body.email || '',
      phone: body.phone || '',
      joinDate: nowIso_(),
      stampBalance: 0,
      dob: body.dob || '',
      preferredOutletId: body.preferredOutletId || '',
    });

    var validityDays = Number(getConfigValue_(getSheet_('LoyaltyConfig'), 'welcomeVoucherValidityDays') || 30);
    var validUntil = new Date();
    validUntil.setDate(validUntil.getDate() + validityDays);
    var voucherId = newId_('vch');
    var code = newVoucherCode_('WELCOME');
    appendObjectRow_(getSheet_('Vouchers'), {
      voucherId: voucherId,
      code: code,
      type: 'buy1free1',
      eligibleItems: '',
      validFrom: nowIso_(),
      validUntil: validUntil.toISOString(),
      targetAudience: 'new_member',
      status: 'active',
      memberId: body.memberId,
      source: 'welcome',
    });

    result = {
      memberId: body.memberId,
      stampBalance: 0,
      alreadyRegistered: false,
      welcomeVoucher: { voucherId: voucherId, code: code, validUntil: validUntil.toISOString() },
    };
  });
  return result;
}

function MemberService_getMember(memberId) {
  if (!memberId) throw new Error('memberId is required.');
  var row = findRowObjectByColumn_(getSheet_('Members'), 'memberId', memberId);
  if (!row) throw new Error('Member not found: ' + memberId);
  return {
    memberId: row.memberId,
    name: row.name,
    email: row.email,
    phone: row.phone,
    joinDate: row.joinDate,
    stampBalance: Number(row.stampBalance || 0),
    dob: row.dob || null,
    preferredOutletId: row.preferredOutletId || null,
  };
}

function MemberService_updateMember(body) {
  requireApiKey_(body);
  if (!body.memberId) throw new Error('memberId is required.');
  var sheet = getSheet_('Members');
  var rowNumber = findRowNumberByColumn_(sheet, 'memberId', body.memberId);
  if (rowNumber === -1) throw new Error('Member not found: ' + body.memberId);
  var fields = {};
  ['name', 'email', 'phone', 'dob', 'preferredOutletId'].forEach(function (key) {
    if (body[key] !== undefined) fields[key] = body[key];
  });
  updateRowFields_(sheet, rowNumber, fields);
  return MemberService_getMember(body.memberId);
}

// ===================== Loyalty (stamps, rewards, guest conversion) =====================

// Wrapped in a lock: two orders paid at nearly the same instant for the
// same member must not clobber each other's stamp-balance update. See
// requirements.md §5 (Google Sheets concurrency decision).
function LoyaltyService_accrueStamps_(memberId, amountSpent) {
  withLock_(function () {
    var rate = Number(getConfigValue_(getSheet_('LoyaltyConfig'), 'stampEarnRatePerRM') || 1);
    var stampsEarned = Math.floor(amountSpent * rate);
    var membersSheet = getSheet_('Members');
    var rowNumber = findRowNumberByColumn_(membersSheet, 'memberId', memberId);
    if (rowNumber === -1) throw new Error('Member not found: ' + memberId);
    var member = getRowObjectByRowNumber_(membersSheet, rowNumber);
    var newBalance = Number(member.stampBalance || 0) + stampsEarned;
    updateRowFields_(membersSheet, rowNumber, { stampBalance: newBalance });
  });
}

function LoyaltyService_redeemReward(body) {
  requireApiKey_(body);
  if (!body.memberId || !body.rewardId) throw new Error('memberId and rewardId are required.');
  var result;
  withLock_(function () {
    var reward = findRowObjectByColumn_(getSheet_('Rewards'), 'rewardId', body.rewardId);
    if (!reward || String(reward.active).toUpperCase() !== 'TRUE') {
      throw new Error('Reward not available: ' + body.rewardId);
    }
    var stampCost = Number(reward.stampCost);

    var membersSheet = getSheet_('Members');
    var memberRowNumber = findRowNumberByColumn_(membersSheet, 'memberId', body.memberId);
    if (memberRowNumber === -1) throw new Error('Member not found: ' + body.memberId);
    var member = getRowObjectByRowNumber_(membersSheet, memberRowNumber);
    var balance = Number(member.stampBalance || 0);
    if (balance < stampCost) throw new Error('Not enough stamps: have ' + balance + ', need ' + stampCost);
    updateRowFields_(membersSheet, memberRowNumber, { stampBalance: balance - stampCost });

    var validityDays = Number(reward.validityDays || 30);
    var validUntil = new Date();
    validUntil.setDate(validUntil.getDate() + validityDays);

    var voucherId = newId_('vch');
    var code = newVoucherCode_('RWD');
    appendObjectRow_(getSheet_('Vouchers'), {
      voucherId: voucherId,
      code: code,
      type: 'reward',
      eligibleItems: reward.eligibleItems || '',
      validFrom: nowIso_(),
      validUntil: validUntil.toISOString(),
      targetAudience: 'member',
      status: 'active',
      memberId: body.memberId,
      source: 'redeemed',
    });

    result = { voucherId: voucherId, code: code, validUntil: validUntil.toISOString(), remainingStamps: balance - stampCost };
  });
  return result;
}

// Guest→member retroactive stamp conversion: if a guest signs up within 1
// hour of a paid guest order (matched by phone number), that order's
// stamps are backfilled. See requirements.md §3.1/§7.
function LoyaltyService_convertGuestOrders(body) {
  requireApiKey_(body);
  if (!body.memberId || !body.guestPhone) throw new Error('memberId and guestPhone are required.');
  var windowMs = 60 * 60 * 1000; // 1 hour
  var now = new Date().getTime();
  var ordersSheet = getSheet_('Orders');
  var rows = getRowsAsObjects_(ordersSheet);
  var converted = [];
  rows.forEach(function (row, idx) {
    if (row.customerType !== 'guest') return;
    if (row.guestPhone !== body.guestPhone) return;
    if (row.paymentStatus !== 'Paid') return;
    var createdAt = new Date(row.createdAt).getTime();
    if (now - createdAt > windowMs) return;
    var rowNumber = idx + 2; // header occupies row 1
    updateRowFields_(ordersSheet, rowNumber, { customerType: 'member', memberId: body.memberId });
    LoyaltyService_accrueStamps_(body.memberId, Number(row.total));
    converted.push(row.orderId);
  });
  return { convertedOrderIds: converted };
}

// ===================== HitPay webhook =====================

function HitPayWebhook_handle(e) {
  var params = e.parameter; // form-urlencoded fields land here automatically
  var salt = getConfigProperty_('HITPAY_SALT');
  if (!salt) throw new Error('HITPAY_SALT is not configured in Script Properties yet.');
  if (!HitPayWebhook_verifySignature_(params, salt)) {
    throw new Error('Invalid HitPay webhook signature.');
  }
  if (params.status !== 'completed') {
    return { received: true, ignored: true, status: params.status };
  }
  var orderId = params.reference_number;
  if (!orderId) throw new Error('Webhook missing reference_number.');
  var order = OrderService_markPaid_(orderId, params.payment_id, params.payment_type || '');
  return { received: true, orderId: orderId, memberId: order.memberId || null };
}

/**
 * Implements HitPay's classic Payment Request webhook signature method:
 * sort all POST fields except `hmac` by key, concatenate as key+value pairs
 * with no separator, HMAC-SHA256 with the webhook salt, hex-encode, compare
 * to the `hmac` field. This is the commonly documented method for HitPay's
 * Payment Request `webhook` callback (as opposed to their separate
 * "Webhooks" product, which reportedly signs the raw JSON body via a
 * `Hitpay-Signature` header instead).
 *
 * UNVERIFIED — HitPay's public docs did not expose the field-level spec at
 * the time this was written. This MUST be confirmed against a real webhook
 * payload as the Phase 1 "webhook POC" task (see plan.md) before payment
 * confirmation is trusted in production. That POC needs a live HitPay
 * account and a live deployment — both currently deferred.
 */
function HitPayWebhook_verifySignature_(params, salt) {
  if (!params.hmac) return false;
  var keys = Object.keys(params).filter(function (k) { return k !== 'hmac'; }).sort();
  var concatenated = keys.map(function (k) { return k + params[k]; }).join('');
  var computed = Utilities.computeHmacSha256Signature(concatenated, salt)
    .map(function (byte) {
      var v = (byte < 0 ? byte + 256 : byte).toString(16);
      return v.length === 1 ? '0' + v : v;
    })
    .join('');
  return computed === params.hmac;
}

// ===================== Sheet & response helpers =====================

function getScriptProperties_() { return PropertiesService.getScriptProperties(); }
function getConfigProperty_(key) { return getScriptProperties_().getProperty(key); }

function requireApiKey_(body) {
  var expected = getConfigProperty_('API_KEY');
  if (!expected) throw new Error('API_KEY is not configured in Script Properties.');
  if (!body || body.apiKey !== expected) throw new Error('Invalid or missing apiKey.');
}

function getSheet_(name) {
  var sheet = SpreadsheetApp.getActiveSpreadsheet().getSheetByName(name);
  if (!sheet) throw new Error('Sheet tab not found: ' + name);
  return sheet;
}

function getHeaderMap_(sheet) {
  var headers = sheet.getRange(1, 1, 1, sheet.getLastColumn()).getValues()[0];
  var map = {};
  headers.forEach(function (h, i) { if (h) map[h] = i + 1; });
  return map;
}

function getRowsAsObjects_(sheet) {
  var lastRow = sheet.getLastRow();
  if (lastRow < 2) return [];
  var headers = sheet.getRange(1, 1, 1, sheet.getLastColumn()).getValues()[0];
  var values = sheet.getRange(2, 1, lastRow - 1, sheet.getLastColumn()).getValues();
  return values.map(function (row) {
    var obj = {};
    headers.forEach(function (h, i) { if (h) obj[h] = row[i]; });
    return obj;
  });
}

function getRowObjectByRowNumber_(sheet, rowNumber) {
  var headers = sheet.getRange(1, 1, 1, sheet.getLastColumn()).getValues()[0];
  var values = sheet.getRange(rowNumber, 1, 1, sheet.getLastColumn()).getValues()[0];
  var obj = {};
  headers.forEach(function (h, i) { if (h) obj[h] = values[i]; });
  return obj;
}

function findRowNumberByColumn_(sheet, columnName, value) {
  var headerMap = getHeaderMap_(sheet);
  var col = headerMap[columnName];
  if (!col) throw new Error('Unknown column: ' + columnName);
  var lastRow = sheet.getLastRow();
  if (lastRow < 2) return -1;
  var values = sheet.getRange(2, col, lastRow - 1, 1).getValues();
  for (var i = 0; i < values.length; i++) {
    if (String(values[i][0]) === String(value)) return i + 2;
  }
  return -1;
}

function findRowObjectByColumn_(sheet, columnName, value) {
  var rowNumber = findRowNumberByColumn_(sheet, columnName, value);
  if (rowNumber === -1) return null;
  return getRowObjectByRowNumber_(sheet, rowNumber);
}

function appendObjectRow_(sheet, obj) {
  var headers = sheet.getRange(1, 1, 1, sheet.getLastColumn()).getValues()[0];
  var row = headers.map(function (h) { return obj.hasOwnProperty(h) ? obj[h] : ''; });
  sheet.appendRow(row);
}

function updateRowFields_(sheet, rowNumber, fields) {
  var headerMap = getHeaderMap_(sheet);
  Object.keys(fields).forEach(function (key) {
    var col = headerMap[key];
    if (!col) throw new Error('Unknown column: ' + key);
    sheet.getRange(rowNumber, col).setValue(fields[key]);
  });
}

function getConfigValue_(loyaltyConfigSheet, key) {
  var match = getRowsAsObjects_(loyaltyConfigSheet).filter(function (r) { return r.key === key; })[0];
  return match ? match.value : null;
}

function keyBy_(rows, field) {
  var map = {};
  rows.forEach(function (r) { map[r[field]] = r; });
  return map;
}

function nowIso_() { return new Date().toISOString(); }

function newId_(prefix) { return prefix + '_' + Utilities.getUuid(); }

function newOrderId_() {
  var stamp = Utilities.formatDate(new Date(), Session.getScriptTimeZone() || 'Asia/Kuala_Lumpur', 'yyMMddHHmmss');
  var suffix = Math.floor(Math.random() * 900 + 100); // 3 random digits
  return 'CP' + stamp + '-' + suffix;
}

function newVoucherCode_(prefix) {
  var chars = 'ABCDEFGHJKLMNPQRSTUVWXYZ23456789'; // no ambiguous 0/O, 1/I
  var code = '';
  for (var i = 0; i < 6; i++) code += chars.charAt(Math.floor(Math.random() * chars.length));
  return prefix + '-' + code;
}

// Guards read-modify-write sections (stamp balance updates) against races
// from concurrent orders. See requirements.md's Google Sheets concurrency
// decision (Apps Script LockService, moderate order volume).
function withLock_(fn) {
  var lock = LockService.getScriptLock();
  var acquired = lock.tryLock(10000);
  if (!acquired) throw new Error('System is busy, please try again in a moment.');
  try {
    return fn();
  } finally {
    lock.releaseLock();
  }
}

function jsonOutput_(payload) {
  return ContentService.createTextOutput(JSON.stringify(payload)).setMimeType(ContentService.MimeType.JSON);
}

function okResponse_(data) { return jsonOutput_({ ok: true, data: data }); }
function errorResponse_(message) { return jsonOutput_({ ok: false, error: String(message) }); }
