# Step 4: Deploy the Backend (Google Apps Script)

**Goal:** Turn your Google Sheet from Step 3 into a live web address (API)
that the app can talk to, by attaching a script to it.

**Do this fourth**, right after finishing Step 3 — you need the
spreadsheet to exist first.

**Time needed:** About 20 minutes.

This deploys the real backend (menu lookup, order creation, order status,
stamp points, reward redemption, and the payment confirmation receiver).
As more app features are built, you may be asked to come back, replace
this code with an updated version, and redeploy — that's expected and
normal, not a sign anything went wrong (see the note at the very bottom).

## Steps

### A. Paste in the code

1. Open the **"Copei Coffee DB"** spreadsheet you created in Step 3 (go to
   **sheets.google.com** and click on it).
2. At the top menu, click **Extensions**, then click **Apps Script**. This
   opens a new tab with a code editor.
3. You'll see a file called `Code.gs` with some placeholder text like
   `function myFunction() {}`. Click inside that editor area and select
   **all** the existing text (click inside the box, then press
   **Ctrl+A** on Windows/Linux or **Cmd+A** on Mac), then press
   **Delete** to clear it.
4. Copy **everything** in the code block below (it's long — make sure you
   get all of it, from the very first `/**` to the very last line) and
   paste it into the now-empty editor:

   ```javascript
   /**
    * Copei Coffee backend — Google Apps Script Web App bound to the
    * "Copei Coffee DB" spreadsheet.
    *
    * Phase 1 scope: menu, order create/status, stamp accrual, reward
    * redemption, guest→member stamp conversion, HitPay webhook receiver.
    * Phase 2 added: member registration (+ welcome voucher), profile
    * fetch/update — needed by the Flutter app's sign-up and profile screens.
    * Phase 3 added: memberOrders (order history).
    * Phase 4 added: a StampTransactions ledger (earn/redeem history),
    * rewards catalog listing, member voucher listing, and real server-side
    * voucher validation in createOrder (closing the "discount trusted from
    * the caller" gap flagged since Phase 1).
    * Phase 5 added: creating a HitPay payment request at checkout and
    * refunding a paid order.
    * Phase 6 added: an in-app Notifications feed (member-facing list +
    * admin-authored broadcasts) — the real, testable half of "push
    * notifications"; see NotificationService below for why.
    * Phase 7 added: the admin panel's backend half — a Staff tab +
    * requireStaff_ authorization, order queue (adminOrders), menu CRUD,
    * targeted promo voucher issuance, loyalty config editing, reward CRUD,
    * basic reporting, and notification authoring.
    * Everything lives in one file on purpose, so the manual "paste this into
    * the Apps Script editor" step (setup-instructions/04) stays a single
    * copy-paste instead of juggling multiple files.
    *
    * Required Script Properties (Project Settings → Script Properties):
    *   API_KEY              — shared secret the Flutter app sends on writes.
    *   HITPAY_SALT          — HitPay's webhook signing salt.
    *   HITPAY_API_KEY       — HitPay's Business API key, for creating
    *                          payment requests and refunds (Phase 5).
    *   HITPAY_API_BASE_URL  — optional; defaults to
    *                          https://api.hit-pay.com/v1 (production). Set to
    *                          https://api.sandbox.hit-pay.com/v1 to test
    *                          against HitPay's sandbox instead.
    *   WEB_APP_BASE_URL     — optional; the deployed Flutter web app's base
    *                          URL, used as HitPay's post-payment redirect
    *                          target (e.g. https://order.copeicoffee.com).
    *                          Falls back to this Apps Script deployment's own
    *                          URL if unset, which works but isn't a nice page
    *                          for a customer to land on.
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
           // Deliberately open, no apiKey: this is the guest "shareable
           // tracking link" from requirements.md §3.6 — a plain bookmarkable
           // URL by design, and an orderId alone doesn't unlock anything
           // beyond that one order's own status/items/total.
           return okResponse_(OrderService_getOrderStatus(e.parameter.orderId));
         case 'memberOrders':
           requireApiKeyFromParams_(e.parameter);
           return okResponse_(OrderService_getMemberOrders(e.parameter.memberId));
         case 'member':
           requireApiKeyFromParams_(e.parameter);
           return okResponse_(MemberService_getMember(e.parameter.memberId));
         case 'rewards':
           return okResponse_(RewardService_getRewards());
         case 'memberVouchers':
           requireApiKeyFromParams_(e.parameter);
           return okResponse_(VoucherService_getMemberVouchers(e.parameter.memberId));
         case 'stampHistory':
           requireApiKeyFromParams_(e.parameter);
           return okResponse_(LoyaltyService_getStampHistory(e.parameter.memberId));
         case 'notifications':
           requireApiKeyFromParams_(e.parameter);
           return okResponse_(NotificationService_getForMember(e.parameter.memberId));
         // ---- Admin (Phase 7): sensitive, gated beyond the plain apiKey ----
         case 'staffLookup':
           requireApiKeyFromParams_(e.parameter);
           return okResponse_(StaffService_lookup(e.parameter.email));
         case 'adminOrders':
           requireStaffFromParams_(e.parameter);
           return okResponse_(OrderService_getAllOrders());
         case 'adminMenu':
           requireStaffFromParams_(e.parameter);
           return okResponse_(MenuService_getAllMenuItems());
         case 'adminReport':
           requireStaffFromParams_(e.parameter);
           return okResponse_(AdminService_getReport());
         case 'adminLoyaltyConfig':
           requireStaffFromParams_(e.parameter);
           return okResponse_(LoyaltyConfigService_getAll());
         case 'adminRewards':
           requireStaffFromParams_(e.parameter);
           return okResponse_(RewardService_getAllRewards());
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
           requireStaff_(body);
           return okResponse_(OrderService_updateOrderStatus(body));
         case 'redeemReward':
           return okResponse_(LoyaltyService_redeemReward(body));
         case 'convertGuestOrders':
           return okResponse_(LoyaltyService_convertGuestOrders(body));
         case 'registerMember':
           return okResponse_(MemberService_registerMember(body));
         case 'updateMember':
           return okResponse_(MemberService_updateMember(body));
         case 'registerDeviceToken':
           return okResponse_(MemberService_registerDeviceToken(body));
         case 'createPayment':
           return okResponse_(PaymentService_createPaymentRequest(body));
         case 'refundOrder':
           requireStaff_(body);
           return okResponse_(PaymentService_refundOrder(body));
         // ---- Admin (Phase 7) ----
         case 'upsertMenuItem':
           requireStaff_(body);
           return okResponse_(MenuService_upsertMenuItem(body));
         case 'issuePromoVoucher':
           requireStaff_(body);
           return okResponse_(VoucherService_issuePromoVoucher(body));
         case 'updateLoyaltyConfig':
           requireStaff_(body);
           return okResponse_(LoyaltyConfigService_update(body));
         case 'upsertReward':
           requireStaff_(body);
           return okResponse_(RewardService_upsertReward(body));
         case 'createNotification':
           requireStaff_(body);
           return okResponse_(NotificationService_create(body));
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
   
   // Admin menu management (Phase 7): every item, including unavailable
   // ones, with its raw row data (not the trimmed customer-facing shape
   // above) so the admin UI can edit every field.
   function MenuService_getAllMenuItems() {
     var items = getRowsAsObjects_(getSheet_('MenuItems'));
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
         available: String(r.available).toUpperCase() === 'TRUE',
         sortOrder: Number(r.sortOrder || 0),
       };
     });
   }
   
   // Create (no itemId) or update (existing itemId) a menu item.
   function MenuService_upsertMenuItem(body) {
     if (!body.name || !body.category) throw new Error('name and category are required.');
     var sheet = getSheet_('MenuItems');
     var itemId = body.itemId;
     var fields = {
       category: body.category,
       name: body.name,
       description: body.description || '',
       priceIced: body.priceIced === null || body.priceIced === undefined ? '' : Number(body.priceIced),
       priceHot: body.priceHot === null || body.priceHot === undefined ? '' : Number(body.priceHot),
       badge: body.badge || '',
       available: body.available === false ? 'FALSE' : 'TRUE',
       sortOrder: Number(body.sortOrder || 0),
     };
   
     if (itemId) {
       var rowNumber = findRowNumberByColumn_(sheet, 'itemId', itemId);
       if (rowNumber === -1) throw new Error('Menu item not found: ' + itemId);
       updateRowFields_(sheet, rowNumber, fields);
     } else {
       itemId = newId_('item');
       appendObjectRow_(sheet, Object.assign({ itemId: itemId }, fields));
     }
     return Object.assign({ itemId: itemId }, fields);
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
   
     // Phase 4: discount is no longer trusted from the caller — a voucher
     // code is validated server-side (ownership, active status, expiry,
     // item eligibility) and the discount amount is computed here. Closes
     // the gap flagged since Phase 1.
     var discount = 0;
     var appliedVoucher = null;
     if (body.voucherCode) {
       if (!body.memberId) throw new Error('Sign in to use a voucher.');
       appliedVoucher = VoucherService_applyVoucher_(body.voucherCode, body.memberId, resolvedItems);
       discount = appliedVoucher.discount;
     }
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
   
     if (appliedVoucher) {
       updateRowFields_(appliedVoucher.sheet, appliedVoucher.rowNumber, { status: 'used' });
     }
   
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
   
   // Admin order queue (Phase 7): every order (guest + member), most recent
   // first, capped at 200 rows so the payload stays reasonable as Orders
   // grows — the queue only needs recent/active orders in practice, not the
   // full history.
   function OrderService_getAllOrders() {
     var rows = getRowsAsObjects_(getSheet_('Orders'));
     rows.sort(function (a, b) {
       return new Date(b.createdAt).getTime() - new Date(a.createdAt).getTime();
     });
     return rows.slice(0, 200).map(function (row) {
       var summary = OrderService_toSummary_(row);
       summary.customerType = row.customerType;
       summary.customerName = row.customerType === 'guest' ? row.guestName : '';
       summary.customerPhone = row.guestPhone || '';
       summary.memberId = row.memberId || '';
       return summary;
     });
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
     if (!body.orderId || !body.orderStatus) throw new Error('orderId and orderStatus are required.');
     var sheet = getSheet_('Orders');
     var rowNumber = findRowNumberByColumn_(sheet, 'orderId', body.orderId);
     if (rowNumber === -1) throw new Error('Order not found: ' + body.orderId);
     updateRowFields_(sheet, rowNumber, { orderStatus: body.orderStatus });
     var order = getRowObjectByRowNumber_(sheet, rowNumber);
     if (order.memberId) {
       // Phase 6: "push notification on each order status change" — this is
       // the in-app feed half; see the Notifications section header comment
       // for why that's the part that actually works right now.
       NotificationService_notifyMember_(
         order.memberId,
         'Order ' + order.orderId,
         'Your order is now ' + body.orderStatus + '.',
         'order_status'
       );
     }
     return { orderId: body.orderId, orderStatus: body.orderStatus };
   }
   
   // Called by the HitPay webhook once a payment is confirmed. Not exposed as
   // a doPost action directly — only ever triggered server-side.
   function OrderService_markPaid_(orderId, hitpayReferenceId, paymentMethod) {
     var sheet = getSheet_('Orders');
     var rowNumber = findRowNumberByColumn_(sheet, 'orderId', orderId);
     if (rowNumber === -1) throw new Error('Order not found for payment confirmation: ' + orderId);
     var existing = getRowObjectByRowNumber_(sheet, rowNumber);
     if (existing.paymentStatus === 'Paid') {
       // Idempotent: webhook senders (HitPay included) can and do redeliver
       // the same event. Re-processing would double-accrue stamps.
       return existing;
     }
     updateRowFields_(sheet, rowNumber, {
       paymentStatus: 'Paid',
       paymentMethod: paymentMethod || '',
       hitpayReferenceId: hitpayReferenceId || '',
     });
     var order = getRowObjectByRowNumber_(sheet, rowNumber);
     if (order.memberId) {
       LoyaltyService_accrueStamps_(order.memberId, Number(order.total), orderId, 'Order ' + orderId);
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
   
   // Phase 6: stores the FCM device token so this member *could* receive a
   // real push. Storage-only — nothing in this backend actually calls the
   // FCM Admin API to send a push yet (that's a separate integration, not
   // wired up; see backend/apps_script/README.md's Notifications section).
   // Overwrites any previous token, which is fine: a device only ever needs
   // its latest token remembered.
   function MemberService_registerDeviceToken(body) {
     requireApiKey_(body);
     if (!body.memberId || !body.fcmToken) throw new Error('memberId and fcmToken are required.');
     var sheet = getSheet_('Members');
     var rowNumber = findRowNumberByColumn_(sheet, 'memberId', body.memberId);
     if (rowNumber === -1) throw new Error('Member not found: ' + body.memberId);
     updateRowFields_(sheet, rowNumber, { fcmToken: body.fcmToken });
     return { memberId: body.memberId, registered: true };
   }
   
   // ===================== Rewards & Vouchers =====================
   
   // Redemption catalog (Phase 4) — only what's currently redeemable.
   function RewardService_getRewards() {
     var rows = getRowsAsObjects_(getSheet_('Rewards')).filter(function (r) {
       return String(r.active).toUpperCase() === 'TRUE';
     });
     return rows.map(function (r) {
       return {
         rewardId: r.rewardId,
         name: r.name,
         stampCost: Number(r.stampCost),
         eligibleItems: r.eligibleItems || '',
         validityDays: Number(r.validityDays || 30),
       };
     });
   }
   
   // All Rewards rows, including inactive ones (Phase 7 admin screen needs
   // to show/edit inactive rewards too, unlike the customer-facing catalog
   // above which only shows redeemable ones).
   function RewardService_getAllRewards() {
     return getRowsAsObjects_(getSheet_('Rewards')).map(function (r) {
       return {
         rewardId: r.rewardId,
         name: r.name,
         stampCost: Number(r.stampCost),
         eligibleItems: r.eligibleItems || '',
         validityDays: Number(r.validityDays || 30),
         active: String(r.active).toUpperCase() === 'TRUE',
       };
     });
   }
   
   // Admin reward CRUD (Phase 7). Create (no rewardId) or update (existing
   // rewardId) a catalog entry.
   function RewardService_upsertReward(body) {
     if (!body.name || body.stampCost === undefined) {
       throw new Error('name and stampCost are required.');
     }
     var sheet = getSheet_('Rewards');
     var rewardId = body.rewardId;
     var fields = {
       name: body.name,
       stampCost: Number(body.stampCost),
       eligibleItems: body.eligibleItems || '',
       validityDays: Number(body.validityDays || 30),
       active: body.active === false ? 'FALSE' : 'TRUE',
     };
   
     if (rewardId) {
       var rowNumber = findRowNumberByColumn_(sheet, 'rewardId', rewardId);
       if (rowNumber === -1) throw new Error('Reward not found: ' + rewardId);
       updateRowFields_(sheet, rowNumber, fields);
     } else {
       rewardId = newId_('rwd');
       appendObjectRow_(sheet, Object.assign({ rewardId: rewardId }, fields));
     }
     return Object.assign({ rewardId: rewardId }, fields);
   }
   
   // A member's vouchers (welcome + redeemed), newest first — shown on the
   // membership home screen and picked from at checkout.
   function VoucherService_getMemberVouchers(memberId) {
     if (!memberId) throw new Error('memberId is required.');
     var rows = getRowsAsObjects_(getSheet_('Vouchers')).filter(function (r) {
       return r.memberId === memberId;
     });
     rows.sort(function (a, b) { return new Date(b.validFrom).getTime() - new Date(a.validFrom).getTime(); });
     return rows.map(function (r) {
       return {
         voucherId: r.voucherId,
         code: r.code,
         type: r.type,
         eligibleItems: r.eligibleItems || '',
         validFrom: r.validFrom,
         validUntil: r.validUntil,
         status: r.status,
         source: r.source,
       };
     });
   }
   
   // Validates a voucher code against its owner, active status, and expiry,
   // then computes the discount: the price of one unit of the cheapest
   // *eligible* line in the cart (add-ons excluded — this is "free drink"
   // semantics, not "free add-on"). `eligibleItems` empty means any item
   // qualifies (matches the welcome Buy 1 Free 1 voucher). Called from
   // OrderService_createOrder; does not itself mark the voucher used — the
   // caller does that only after the order row is successfully written, so a
   // failed order write doesn't burn the voucher.
   function VoucherService_applyVoucher_(voucherCode, memberId, resolvedItems) {
     var sheet = getSheet_('Vouchers');
     var rowNumber = findRowNumberByColumn_(sheet, 'code', voucherCode);
     if (rowNumber === -1) throw new Error('Voucher not found: ' + voucherCode);
     var voucher = getRowObjectByRowNumber_(sheet, rowNumber);
     if (voucher.memberId !== memberId) throw new Error('This voucher does not belong to this account.');
     if (voucher.status !== 'active') throw new Error('This voucher is ' + voucher.status + ', not active.');
     if (new Date(voucher.validUntil).getTime() < Date.now()) throw new Error('This voucher has expired.');
   
     var eligibleItemIds = String(voucher.eligibleItems || '')
       .split(',')
       .map(function (s) { return s.trim(); })
       .filter(Boolean);
     var candidates = eligibleItemIds.length
       ? resolvedItems.filter(function (item) { return eligibleItemIds.indexOf(item.itemId) !== -1; })
       : resolvedItems;
     if (!candidates.length) throw new Error('No eligible item in the cart for this voucher.');
   
     var cheapestUnitValue = candidates.reduce(function (min, item) {
       var unitValue = item.lineTotal / item.quantity;
       return unitValue < min ? unitValue : min;
     }, Infinity);
   
     return { discount: cheapestUnitValue, sheet: sheet, rowNumber: rowNumber };
   }
   
   // Admin promo voucher issuance (Phase 7): staff issues a voucher directly
   // to one member — the "Promotions" admin screen. Deliberately
   // member-targeted, not a broadcast/campaign-wide code: the Vouchers
   // schema (and VoucherService_applyVoucher_'s ownership check above) was
   // built around one voucher belonging to exactly one member, and widening
   // that to "any member can redeem this shared code once" would need
   // tracking per-member redemption state separately — a real schema/logic
   // change, not just a new admin form. Scoped out for now; issuing to
   // members one at a time (or in a loop from the admin UI) covers the
   // "create a promo voucher" need without it.
   function VoucherService_issuePromoVoucher(body) {
     if (!body.memberId) throw new Error('memberId is required.');
     var member = findRowObjectByColumn_(getSheet_('Members'), 'memberId', body.memberId);
     if (!member) throw new Error('Member not found: ' + body.memberId);
   
     var validityDays = Number(body.validityDays || 30);
     var validUntil = new Date();
     validUntil.setDate(validUntil.getDate() + validityDays);
   
     var voucherId = newId_('vch');
     var code = newVoucherCode_('PROMO');
     appendObjectRow_(getSheet_('Vouchers'), {
       voucherId: voucherId,
       code: code,
       type: body.type || 'promo',
       eligibleItems: body.eligibleItems || '',
       validFrom: nowIso_(),
       validUntil: validUntil.toISOString(),
       targetAudience: 'promo',
       status: 'active',
       memberId: body.memberId,
       source: 'promo',
     });
   
     return { voucherId: voucherId, code: code, validUntil: validUntil.toISOString() };
   }
   
   // ===================== Loyalty (stamps, rewards, guest conversion) =====================
   
   // Wrapped in a lock: two orders paid at nearly the same instant for the
   // same member must not clobber each other's stamp-balance update. See
   // requirements.md §5 (Google Sheets concurrency decision).
   function LoyaltyService_accrueStamps_(memberId, amountSpent, reference, description) {
     withLock_(function () {
       var rate = Number(getConfigValue_(getSheet_('LoyaltyConfig'), 'stampEarnRatePerRM') || 1);
       var stampsEarned = Math.floor(amountSpent * rate);
       if (stampsEarned <= 0) return;
       var membersSheet = getSheet_('Members');
       var rowNumber = findRowNumberByColumn_(membersSheet, 'memberId', memberId);
       if (rowNumber === -1) throw new Error('Member not found: ' + memberId);
       var member = getRowObjectByRowNumber_(membersSheet, rowNumber);
       var newBalance = Number(member.stampBalance || 0) + stampsEarned;
       updateRowFields_(membersSheet, rowNumber, { stampBalance: newBalance });
       LoyaltyService_logTransaction_(memberId, 'earned', stampsEarned, newBalance, reference, description);
   
       // Phase 6: "push notification on stamp milestones" — every 50 stamps.
       // Compares before/after rather than newBalance % 50 === 0 so a jump
       // that crosses a milestone in one order (e.g. 45 -> 60) still fires,
       // instead of only exact hits.
       var milestoneSize = 50;
       var previousMilestones = Math.floor(Number(member.stampBalance || 0) / milestoneSize);
       var currentMilestones = Math.floor(newBalance / milestoneSize);
       if (currentMilestones > previousMilestones) {
         NotificationService_notifyMember_(
           memberId,
           'Milestone reached!',
           "You've earned " + (currentMilestones * milestoneSize) + ' stamps. Check the rewards catalog!',
           'stamp_milestone'
         );
       }
     });
   }
   
   function LoyaltyService_logTransaction_(memberId, type, amount, balanceAfter, reference, description) {
     appendObjectRow_(getSheet_('StampTransactions'), {
       txnId: newId_('txn'),
       memberId: memberId,
       type: type,
       amount: amount,
       balanceAfter: balanceAfter,
       reference: reference || '',
       description: description || '',
       createdAt: nowIso_(),
     });
   }
   
   // Stamp/voucher transaction history (Phase 4) — newest first.
   function LoyaltyService_getStampHistory(memberId) {
     if (!memberId) throw new Error('memberId is required.');
     var rows = getRowsAsObjects_(getSheet_('StampTransactions')).filter(function (r) {
       return r.memberId === memberId;
     });
     rows.sort(function (a, b) { return new Date(b.createdAt).getTime() - new Date(a.createdAt).getTime(); });
     return rows.map(function (r) {
       return {
         txnId: r.txnId,
         type: r.type,
         amount: Number(r.amount),
         balanceAfter: Number(r.balanceAfter),
         reference: r.reference,
         description: r.description,
         createdAt: r.createdAt,
       };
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
       var newBalance = balance - stampCost;
       updateRowFields_(membersSheet, memberRowNumber, { stampBalance: newBalance });
   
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
       LoyaltyService_logTransaction_(body.memberId, 'redeemed', -stampCost, newBalance, voucherId, 'Redeemed: ' + reward.name);
   
       result = { voucherId: voucherId, code: code, validUntil: validUntil.toISOString(), remainingStamps: newBalance };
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
       LoyaltyService_accrueStamps_(body.memberId, Number(row.total), row.orderId, 'Guest order converted');
       converted.push(row.orderId);
     });
     return { convertedOrderIds: converted };
   }
   
   // Admin loyalty settings (Phase 7): upsert a single key in LoyaltyConfig
   // (e.g. stampEarnRatePerRM, welcomeVoucherValidityDays). Creates the row
   // if the key doesn't exist yet, so this also works for adding brand-new
   // config keys later without a manual sheet edit.
   // All LoyaltyConfig rows as-is (Phase 7 admin screen needs the current
   // values to prefill its form; the customer-facing app never reads this
   // directly, it calls getConfigValue_ internally instead).
   function LoyaltyConfigService_getAll() {
     return getRowsAsObjects_(getSheet_('LoyaltyConfig'));
   }
   
   function LoyaltyConfigService_update(body) {
     if (!body.key) throw new Error('key is required.');
     var sheet = getSheet_('LoyaltyConfig');
     var rowNumber = findRowNumberByColumn_(sheet, 'key', body.key);
     if (rowNumber === -1) {
       appendObjectRow_(sheet, { key: body.key, value: body.value, description: body.description || '' });
     } else {
       var fields = { value: body.value };
       if (body.description !== undefined) fields.description = body.description;
       updateRowFields_(sheet, rowNumber, fields);
     }
     return { key: body.key, value: body.value };
   }
   
   // ===================== Staff (Phase 7) =====================
   
   // Bootstrapping check: called right after a staff member signs in via
   // Firebase, before we know whether they're actually staff — so this only
   // needs the app's apiKey (requireApiKeyFromParams_), not requireStaff_
   // (which would be circular here). See AdminAuthController on the Flutter
   // side for the full flow.
   function StaffService_lookup(email) {
     if (!email) throw new Error('email is required.');
     var staff = findRowObjectByColumn_(getSheet_('Staff'), 'email', email);
     if (!staff || String(staff.active).toUpperCase() !== 'TRUE') {
       throw new Error('Not an active staff account: ' + email);
     }
     return { email: staff.email, name: staff.name, role: staff.role };
   }
   
   // ===================== Reporting (Phase 7) =====================
   
   // Basic aggregate stats for the admin dashboard. Deliberately simple
   // (full-table scans, computed on every call) — fine at this app's single-
   // outlet scale (see requirements.md's concurrency/scale notes); a real
   // analytics need would call for pre-aggregation instead of recomputing
   // from raw rows each time.
   function AdminService_getReport() {
     var orders = getRowsAsObjects_(getSheet_('Orders'));
     var paidOrders = orders.filter(function (o) { return o.paymentStatus === 'Paid'; });
     var totalRevenue = paidOrders.reduce(function (sum, o) { return sum + Number(o.total || 0); }, 0);
   
     var vouchers = getRowsAsObjects_(getSheet_('Vouchers'));
     var redemptions = vouchers.filter(function (v) { return v.status === 'used' || v.source === 'redeemed'; }).length;
   
     var members = getRowsAsObjects_(getSheet_('Members'));
   
     return {
       totalOrders: orders.length,
       paidOrders: paidOrders.length,
       totalRevenue: totalRevenue,
       redemptions: redemptions,
       activeMembers: members.length,
       generatedAt: nowIso_(),
     };
   }
   
   // ===================== Notifications (Phase 6 + 7) =====================
   
   // This is the *real, testable* half of "push notifications": a
   // backend-stored feed the app pulls (GET notifications), authored either
   // by the system (order status, voucher expiry, stamp milestones — see
   // NotificationService_notifyOrderStatus_ etc. called from other services)
   // or by staff via the admin panel (createNotification). It works fully
   // today, without any Firebase config.
   //
   // True OS-level push (an alert while the app isn't open) additionally
   // needs FCM device tokens and a real Firebase project to deliver through
   // — that part is wired on the Flutter side (see
   // lib/features/notifications/push_registration.dart) but is inert until
   // setup-instructions/02 is done, same as every other Firebase-dependent
   // feature in this app. This feed doesn't wait on that.
   function NotificationService_create(body) {
     if (!body.title || !body.body) throw new Error('title and body are required.');
     var targetAudience = body.memberId ? body.memberId : 'all';
     var notificationId = newId_('ntf');
     appendObjectRow_(getSheet_('Notifications'), {
       notificationId: notificationId,
       title: body.title,
       body: body.body,
       type: body.type || 'promotion',
       targetAudience: targetAudience,
       createdAt: nowIso_(),
     });
     return { notificationId: notificationId, targetAudience: targetAudience };
   }
   
   // Internal helper other services call to raise a system notification for
   // one member (order status changes, voucher expiry reminders, stamp
   // milestones) — same storage as admin-authored ones, just always
   // targeted at a single memberId rather than 'all'.
   function NotificationService_notifyMember_(memberId, title, body, type) {
     appendObjectRow_(getSheet_('Notifications'), {
       notificationId: newId_('ntf'),
       title: title,
       body: body,
       type: type,
       targetAudience: memberId,
       createdAt: nowIso_(),
     });
   }
   
   // A member's feed: broadcasts targeted at 'all' plus anything targeted
   // specifically at them, newest first.
   function NotificationService_getForMember(memberId) {
     if (!memberId) throw new Error('memberId is required.');
     var rows = getRowsAsObjects_(getSheet_('Notifications')).filter(function (r) {
       return r.targetAudience === 'all' || r.targetAudience === memberId;
     });
     rows.sort(function (a, b) { return new Date(b.createdAt).getTime() - new Date(a.createdAt).getTime(); });
     return rows.map(function (r) {
       return {
         notificationId: r.notificationId,
         title: r.title,
         body: r.body,
         type: r.type,
         createdAt: r.createdAt,
       };
     });
   }
   
   // Phase 6: "push notification reminders for voucher/reward expiry."
   // Not wired to run automatically — Apps Script only runs code on a
   // request or a time-based trigger, and this project hasn't added one
   // (that's a manual step: open this project in the Apps Script editor,
   // go to Triggers (clock icon), add a time-driven trigger calling this
   // function daily). Callable directly in the meantime, e.g. from the
   // Apps Script editor's "Run" button for a manual check.
   function NotificationService_checkExpiringVouchers() {
     // No de-duplication: running this daily would re-notify the same
     // voucher on each of its last 3 days, since Notifications rows don't
     // track "already reminded for X." Acceptable for a manual/occasional
     // check; would need a small schema addition (e.g. a reminded flag on
     // the voucher row) before wiring this to a real daily trigger.
     var reminderWindowMs = 3 * 24 * 60 * 60 * 1000; // 3 days
     var now = Date.now();
     var vouchers = getRowsAsObjects_(getSheet_('Vouchers')).filter(function (v) {
       if (v.status !== 'active' || !v.memberId) return false;
       var msUntilExpiry = new Date(v.validUntil).getTime() - now;
       return msUntilExpiry > 0 && msUntilExpiry <= reminderWindowMs;
     });
     vouchers.forEach(function (v) {
       NotificationService_notifyMember_(
         v.memberId,
         'Voucher expiring soon',
         'Your voucher ' + v.code + ' expires on ' + new Date(v.validUntil).toDateString() + '.',
         'voucher_expiry'
       );
     });
     return { remindersSent: vouchers.length };
   }
   
   // ===================== Payments (HitPay) =====================
   
   // Creates a HitPay Payment Request for an existing order and returns the
   // hosted checkout URL for the Flutter app to open. Payment confirmation
   // itself comes back later via the webhook (HitPayWebhook_handle), not
   // from this call — HitPay's hosted page handles the actual card/FPX/
   // e-wallet flow outside our app.
   //
   // UNVERIFIED — built from HitPay's Payment Request API field
   // documentation (endpoint, headers, field names), but the exact request
   // content-type (form-encoded, matching UrlFetchApp's default object-
   // payload behavior, vs. JSON) was not confirmed against their docs site,
   // which didn't render for this environment's fetch tooling. Confirm
   // against a real request once a live HitPay account exists — same
   // "unverified, confirm before trusting in production" status as the
   // webhook signature check above.
   function PaymentService_createPaymentRequest(body) {
     requireApiKey_(body);
     if (!body.orderId) throw new Error('orderId is required.');
     var order = findRowObjectByColumn_(getSheet_('Orders'), 'orderId', body.orderId);
     if (!order) throw new Error('Order not found: ' + body.orderId);
     if (order.paymentStatus === 'Paid') throw new Error('This order is already paid.');
   
     var apiKey = getConfigProperty_('HITPAY_API_KEY');
     if (!apiKey) throw new Error('HITPAY_API_KEY is not configured in Script Properties yet.');
     var baseUrl = getConfigProperty_('HITPAY_API_BASE_URL') || 'https://api.hit-pay.com/v1';
     var deploymentUrl = ScriptApp.getService().getUrl();
     var webAppBaseUrl = getConfigProperty_('WEB_APP_BASE_URL') || deploymentUrl;
   
     var payload = {
       amount: Number(order.total).toFixed(2),
       currency: 'myr',
       reference_number: order.orderId,
       webhook: deploymentUrl + '?action=hitpayWebhook',
       // HitPay appends its own ?reference=&status= params on top of this.
       redirect_url: webAppBaseUrl + '/order/' + order.orderId,
     };
     if (order.guestName) payload.name = order.guestName;
     if (order.guestPhone) payload.phone = order.guestPhone;
   
     var response = UrlFetchApp.fetch(baseUrl + '/payment-requests', {
       method: 'post',
       headers: { 'X-BUSINESS-API-KEY': apiKey },
       payload: payload,
       muteHttpExceptions: true,
     });
     var result = JSON.parse(response.getContentText());
     if (response.getResponseCode() >= 400) {
       throw new Error('HitPay error creating payment: ' + (result.message || response.getContentText()));
     }
     return { paymentUrl: result.url, hitpayPaymentId: result.id };
   }
   
   // Refunds a paid order in full. There's no admin panel yet to put a
   // button on (that's Phase 7) — this is the callable backend half of the
   // Phase 5 refund requirement, ready for that UI once it exists, and
   // usable directly (e.g. via the testing curl recipe in this file's
   // README) in the meantime.
   //
   // UNVERIFIED — same caveat as payment creation above; the exact refund
   // endpoint path/fields are this function's best-effort match to HitPay's
   // documented conventions, not confirmed against a real call.
   function PaymentService_refundOrder(body) {
     requireApiKey_(body);
     if (!body.orderId) throw new Error('orderId is required.');
     var sheet = getSheet_('Orders');
     var rowNumber = findRowNumberByColumn_(sheet, 'orderId', body.orderId);
     if (rowNumber === -1) throw new Error('Order not found: ' + body.orderId);
     var order = getRowObjectByRowNumber_(sheet, rowNumber);
     if (order.paymentStatus !== 'Paid') throw new Error('Only paid orders can be refunded.');
     if (!order.hitpayReferenceId) throw new Error('No HitPay payment reference on this order.');
   
     var apiKey = getConfigProperty_('HITPAY_API_KEY');
     if (!apiKey) throw new Error('HITPAY_API_KEY is not configured in Script Properties yet.');
     var baseUrl = getConfigProperty_('HITPAY_API_BASE_URL') || 'https://api.hit-pay.com/v1';
   
     var response = UrlFetchApp.fetch(baseUrl + '/refund', {
       method: 'post',
       headers: { 'X-BUSINESS-API-KEY': apiKey },
       payload: {
         payment_id: order.hitpayReferenceId,
         amount: Number(order.total).toFixed(2),
       },
       muteHttpExceptions: true,
     });
     var result = JSON.parse(response.getContentText());
     if (response.getResponseCode() >= 400) {
       throw new Error('HitPay error issuing refund: ' + (result.message || response.getContentText()));
     }
     updateRowFields_(sheet, rowNumber, { paymentStatus: 'Refunded' });
     return { orderId: body.orderId, paymentStatus: 'Refunded' };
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
   
   // GET actions only receive e.parameter, not a JSON body — this adapts it
   // into the shape requireApiKey_/requireStaff_ expect so the same checks
   // work for both. Applied to every GET action that takes a memberId
   // (member, memberOrders, memberVouchers, stampHistory, notifications) and
   // to the GET admin actions (adminOrders etc., via requireStaffFromParams_
   // below, which also calls this). `menu`/`rewards`/`orderStatus` stay open
   // on purpose — they're either public catalog data or (orderStatus) the
   // guest tracking link, which is meant to work as a bare URL. The member-
   // scoped ones are not: `member` alone returns email/phone/dob, so leaving
   // it open would let anyone who obtains a memberId (e.g. from the
   // membership QR code shown at checkout) pull that member's full profile,
   // order history, vouchers, and stamp history with no apiKey at all — a
   // real information-disclosure gap, not just the accepted "shared apiKey,
   // not per-user auth" risk documented in the README.
   function requireApiKeyFromParams_(params) {
     requireApiKey_({ apiKey: params.apiKey });
   }
   
   function requireStaffFromParams_(params) {
     requireStaff_({ apiKey: params.apiKey, staffEmail: params.staffEmail });
   }
   
   // Stronger than requireApiKey_ alone: also checks the caller-supplied
   // staffEmail against the Staff tab. Still not cryptographic per-user
   // auth (nothing stops a client from sending someone else's staffEmail
   // alongside a valid apiKey) — same accepted-risk model as the rest of
   // this backend's "shared secret, not per-user tokens" design (see
   // backend/apps_script/README.md) — but it's a meaningfully higher bar
   // than the plain apiKey check for admin actions specifically, since the
   // Flutter admin UI only ever sends the *signed-in* staff member's own
   // email (see AdminAuthController), and getting it requires having
   // already passed a real Firebase sign-in.
   function requireStaff_(body) {
     requireApiKey_(body);
     if (!body || !body.staffEmail) throw new Error('staffEmail is required.');
     var staff = findRowObjectByColumn_(getSheet_('Staff'), 'email', body.staffEmail);
     if (!staff || String(staff.active).toUpperCase() !== 'TRUE') {
       throw new Error('Not authorized: ' + body.staffEmail + ' is not an active staff member.');
     }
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
   ```

5. At the top of the page, click the **project name** (it may say
   "Untitled project") and rename it to: **Copei Coffee Backend**
6. Click the **save icon** (looks like a floppy disk) near the top-left,
   or press **Ctrl+S** / **Cmd+S**.

### B. Set the shared secret (API key)

This is a password the app and the backend use to trust each other. One
has already been generated for you — you just need to enter it once here.

7. In the left-hand sidebar of the Apps Script editor, click the **gear
   icon** ⚙️ labeled **"Project Settings"**.
8. Scroll down to **"Script Properties"** and click **"Add script
   property"**.
9. In the **Property** box, type exactly: `API_KEY`
10. In the **Value** box, type exactly:
    `8a9b20cd9493902bb1865a6ed4da92fad00f6e59d287bc02`
11. Click **"Save script properties"**.

(You do **not** need to add `HITPAY_SALT` or `HITPAY_API_KEY` yet — those
come from your HitPay account in Step 1, which you're doing separately.
The parts of the app that need them will simply show a clear error until
then, which is expected and fine for now. Once Step 1 is done, come back
here and repeat steps 8–11 twice more:
- Property `HITPAY_SALT`, value = the **Salt** from HitPay (Step 1,
  "What to send back").
- Property `HITPAY_API_KEY`, value = the **API Key** from HitPay (same
  place).

No redeploy needed after adding these — Script Properties take effect
immediately, unlike code changes.)

### C. Deploy it

12. Go back to the code editor (click **"Editor"** — the `<>` icon — in
    the left sidebar).
13. Click the blue **"Deploy"** button in the top-right, then click
    **"New deployment"**.
14. A panel opens. Next to **"Select type"**, click the **gear/settings
    icon** ⚙️ and choose **"Web app"** from the list.
15. Fill in:
    - **Description:** `Copei Coffee API v1`
    - **Execute as:** leave as **"Me"**
    - **Who has access:** change this to **"Anyone"**
16. Click **"Deploy"**.
17. Google will ask you to authorize the script. Click **"Authorize
    access"**.
18. Choose your Google account.
19. You'll likely see a warning screen that says something like **"Google
    hasn't verified this app"**. This is expected and safe — it's just
    Google being cautious because this is a script you wrote yourself,
    not a public app. Click **"Advanced"** (small text link), then click
    **"Go to Copei Coffee Backend (unsafe)"**.
20. Click **"Allow"** on the next screen to grant the permissions.
21. You'll now see a **Web app URL** — a long web address starting with
    `https://script.google.com/macros/s/...`. Click the **copy icon**
    next to it, or select and copy it manually.
22. Click **"Done"**.

### Quick check that it worked

23. Open a new browser tab and paste the Web app URL you copied, then
    press Enter. You should see a small block of text appear that looks
    like:
    ```
    {"ok":true,"data":{"message":"Copei Coffee API is running","time":"..."}}
    ```
    If you see that, it worked! If you see an error page instead, go back
    and re-check steps 15–20 (the "Who has access" setting is the most
    common thing to get wrong — it must be "Anyone", not "Only myself").
24. As a second check, add `?action=menu` to the end of the URL in your
    browser and press Enter — since the `MenuItems` tab is still empty at
    this point, you should see `{"ok":true,"data":[]}` (an empty list is
    correct; it just confirms the menu lookup itself works).

## What to send back when you're done

- [ ] The **Web app URL** (from step 21)
- [ ] Confirmation that both quick checks in steps 23–24 worked

## A note on future updates

Whenever your developer gives you updated backend code, you'll repeat
steps 3–6 (replace the code) and steps 13–22 (deploy again) — except in
step 13, choose **"Manage deployments"** instead of "New deployment",
click the pencil/edit icon on the existing deployment, change the version
to **"New version"**, and click **"Deploy"**. This keeps the same Web app
URL so nothing else needs to change.
