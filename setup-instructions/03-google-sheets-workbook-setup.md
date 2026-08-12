# Step 3: Set Up the Google Sheets Database

**Goal:** Create the Google Sheet that will act as the app's database —
storing the menu, orders, members, vouchers, and loyalty settings.

**Do this third**, any time after Step 2. It doesn't depend on HitPay or
Firebase being finished.

**Time needed:** About 20–30 minutes of careful typing. Accuracy matters
here — the tab names and column headers must be typed **exactly** as
shown (same spelling, same capital/lowercase letters), because the app's
code will look for them by these exact names.

## What you'll need before you start

- A Google account (the same one from Step 2, or a dedicated one for the
  business — your choice, just remember which one you use).

## Steps

### A. Create the spreadsheet

1. Open your web browser and go to **sheets.google.com**.
2. Log in with your Google account if asked.
3. Click the **blank spreadsheet** option (a plus sign or blank square,
   usually top-left) to create a new spreadsheet.
4. At the top-left corner, click on **"Untitled spreadsheet"** and rename
   it to: **Copei Coffee DB**

### B. Set up the tabs (sheets) and column headers

At the bottom of the screen you'll see a tab labeled **"Sheet1"**. You're
going to rename that one and add 8 more, so you end up with 9 tabs total.
For each tab: right-click the tab name at the bottom → **Rename** (for the
first one) or click the **+** button at the bottom-left to add a new tab,
then right-click → **Rename**.

For each tab, after renaming it, click cell **A1** and type each column
header below into consecutive cells across row 1 (A1, then B1, then C1,
and so on — press **Tab** on your keyboard after each one to move to the
next cell).

---

**Tab 1 — rename to exactly: `MenuItems`**

Row 1 headers, in order:
`itemId`, `category`, `name`, `description`, `priceIced`, `priceHot`,
`badge`, `available`, `sortOrder`

This is the real Copei Coffee menu (extracted from the physical menu
board photo, `app/assets/menu/copei_menu.jpg` — 45 items across Latte,
Hiyodori Matcha, Mocktail, Chocolate, Favourite, and Tea & Soda). Rather
than typing all 45 rows by hand, paste them in one shot: click cell
**A2**, then paste the block below — Google Sheets automatically splits
tab-separated text into columns and rows.

```
latte	Latte	Latte	Coffee & milk	10	9	Best Seller	TRUE	10
latte-gula-anau	Latte	Latte Gula Anau	Coffee, milk & gula anau	11	10	Recommended	TRUE	20
jazmin-razmin	Latte	Jazmin Razmin	Coffee, milk & jasmine	11	10	Recommended	TRUE	30
latte-butterscotch	Latte	Butterscotch Latte	Latte with butterscotch	11	10		TRUE	40
latte-salted-caramel	Latte	Salted Caramel Latte	Latte with salted caramel	11	10		TRUE	50
latte-coconut	Latte	Coconut Latte	Latte with coconut	11	10		TRUE	60
latte-hazelnut	Latte	Hazelnut Latte	Latte with hazelnut	11	10		TRUE	70
latte-roasted-almond	Latte	Roasted Almond Latte	Latte with roasted almond	11	10		TRUE	80
latte-vanilla	Latte	Vanilla Latte	Latte with vanilla	11	10		TRUE	90
latte-akasia-honey	Latte	Akasia Honey Latte	Latte with akasia honey	12	11		TRUE	100
matcha-latte	Hiyodori Matcha	Matcha Latte	Matcha, milk	10	9		TRUE	110
matcha-blueberry	Hiyodori Matcha	Matcha Blueberry	Matcha, milk & blueberry	12		Recommended	TRUE	120
matcha-banana	Hiyodori Matcha	Matcha Banana	Matcha, milk & banana	12			TRUE	130
matcha-coffee	Hiyodori Matcha	Matcha Coffee	Matcha, milk & coffee	14			TRUE	140
matcha-salted-caramel	Hiyodori Matcha	Matcha Salted Caramel	Matcha with salted caramel	12	11		TRUE	150
matcha-coconut	Hiyodori Matcha	Matcha Coconut	Matcha with coconut	12	11		TRUE	160
matcha-peach	Hiyodori Matcha	Matcha Peach	Matcha with peach	12	11		TRUE	170
matcha-vanilla	Hiyodori Matcha	Matcha Vanilla	Matcha with vanilla	12	11		TRUE	180
citrus-coffee	Mocktail	Citrus Coffee	Orange juice & coffee	11		Best Seller	TRUE	190
yuzu-coffee	Mocktail	Yuzu Coffee	Japanese citrus & coffee	10		Recommended	TRUE	200
peach-coffee	Mocktail	Peach Coffee	Peach & coffee	9			TRUE	210
florist-black	Mocktail	Florist Black	Black coffee & jasmine	9			TRUE	220
chocolate	Chocolate	Chocolate	Chocolate & milk	10	9	Best Seller	TRUE	230
black-forest	Chocolate	Black Forest	Chocolate, milk & blueberry	11	10	Recommended	TRUE	240
monkey-business	Chocolate	Monkey Business	Chocolate, milk & banana	11	10		TRUE	250
chocolate-coconut	Chocolate	Chocolate Coconut	Chocolate with coconut	11	10		TRUE	260
chocolate-hazelnut	Chocolate	Chocolate Hazelnut	Chocolate with hazelnut	11	10		TRUE	270
chocolate-vanilla	Chocolate	Chocolate Vanilla	Chocolate with vanilla	11	10		TRUE	280
white-coffee	Favourite	White Coffee	Coffee & condensed milk	8	7	Best Seller	TRUE	290
white-coffee-black	Favourite	White Coffee Black	White coffee, black flavour	9	8		TRUE	300
white-coffee-salted-karamella	Favourite	White Coffee Salted Karamella	White coffee with salted karamella	9	8		TRUE	310
white-coffee-nut-after	Favourite	White Coffee Nut After	White coffee with nut after	9	8		TRUE	320
white-coffee-mocha	Favourite	White Coffee Mocha	White coffee with mocha	9	8		TRUE	330
spanish-latte	Favourite	Spanish Latte	Coffee, condensed milk & full cream milk	11		Recommended	TRUE	340
spanish-latte-salted-karamella	Favourite	Spanish Latte Salted Karamella	Spanish latte with salted karamella	12			TRUE	350
spanish-latte-nut-after	Favourite	Spanish Latte Nut After	Spanish latte with nut after	12			TRUE	360
spanish-latte-coconut	Favourite	Spanish Latte Coconut	Spanish latte with coconut	12			TRUE	370
spanish-latte-roasted-almond	Favourite	Spanish Latte Roasted Almond	Spanish latte with roasted almond	12			TRUE	380
iced-peach-tea	Tea & Soda	Iced Peach Tea	Black tea & peach	7		Best Seller	TRUE	390
iced-grenadine-tea	Tea & Soda	Iced Grenadine Tea	Black tea & pomegranate	7		Recommended	TRUE	400
iced-yuzu-tea	Tea & Soda	Iced Yuzu Tea	Black tea & japanese citrus	7			TRUE	410
iced-jasmine-tea	Tea & Soda	Iced Jasmine Tea	Black tea & jasmine	7			TRUE	420
blue-curacao	Tea & Soda	Blue Curacao	Soda & lemon syrup	7			TRUE	430
grenadine-soda	Tea & Soda	Grenadine Soda	Soda & pomegranate	7			TRUE	440
yuzu-soda	Tea & Soda	Yuzu Soda	Soda & japanese citrus	7			TRUE	450
```

A few notes on this data:
- Flavor variants that the menu board prices as their own line item
  (e.g. every "Latte Selections" / "Matcha Range" / "Selections" /
  White Coffee / Spanish Latte flavor box) are included as separate
  rows, since each is independently orderable and priced.
- `priceHot` is blank for iced-only drinks (all Mocktail, Tea & Soda,
  Matcha Blueberry/Banana/Coffee, and Spanish Latte) — the app already
  handles a missing hot price by only offering the iced variant (see
  `MenuItem.startingPrice` / the temperature selector in
  `item_detail_screen.dart`).
- `badge` is `Best Seller` or `Recommended` on the flagship item(s) per
  category (matching the menu board's teal/red thumbs-up icons), blank
  otherwise.
- Feel free to edit prices, descriptions, or add/remove rows later —
  this is just accurate starter data, not something the app depends on
  being exact.

---

**Tab 2 — rename to exactly: `Orders`**

Row 1 headers, in order:
`orderId`, `createdAt`, `customerType`, `memberId`, `guestName`,
`guestPhone`, `items`, `subtotal`, `discount`, `total`, `paymentStatus`,
`paymentMethod`, `orderStatus`, `pickupTime`, `outletId`,
`hitpayReferenceId`

---

**Tab 3 — rename to exactly: `Members`**

Row 1 headers, in order:
`memberId`, `name`, `email`, `phone`, `joinDate`, `stampBalance`, `dob`,
`preferredOutletId`, `fcmToken`

`fcmToken` starts empty — the app fills it in automatically (Phase 6)
the first time a signed-in member grants notification permission on a
device.

---

**Tab 4 — rename to exactly: `Vouchers`**

Row 1 headers, in order:
`voucherId`, `code`, `type`, `eligibleItems`, `validFrom`, `validUntil`,
`targetAudience`, `status`, `memberId`, `source`

---

**Tab 5 — rename to exactly: `LoyaltyConfig`**

Row 1 headers, in order:
`key`, `value`, `description`

After typing the headers, also fill in these 3 starter rows (this sets
the defaults we agreed on — RM1 = 1 stamp, 30-day voucher validity):

| key | value | description |
|---|---|---|
| stampEarnRatePerRM | 1 | Stamps earned per RM1 spent |
| welcomeVoucherValidityDays | 30 | Days the Buy 1 Free 1 welcome voucher stays valid |
| redeemedRewardValidityDays | 30 | Days a stamp-redeemed reward voucher stays valid |

---

**Tab 6 — rename to exactly: `Rewards`**

Row 1 headers, in order:
`rewardId`, `name`, `stampCost`, `eligibleItems`, `validityDays`, `active`

---

**Tab 7 — rename to exactly: `StampTransactions`**

Row 1 headers, in order:
`txnId`, `memberId`, `type`, `amount`, `balanceAfter`, `reference`,
`description`, `createdAt`

This is a running history of every time a member earns or spends stamp
points — you don't need to type anything into it beyond the header row;
the app fills it in automatically.

---

**Tab 8 — rename to exactly: `Staff`**

Row 1 headers, in order:
`email`, `name`, `role`, `active`

This is who's allowed into the staff admin panel. After creating the
headers, add one row per staff member who needs access — for example:

| email | name | role | active |
|---|---|---|---|
| you@example.com | Your Name | owner | TRUE |

The `email` must exactly match the email address that person will use to
sign in (see `setup-instructions/02` for how customer/staff accounts
work — it's the same Firebase sign-in, just checked against this list).
Set `active` to `FALSE` (instead of deleting the row) to revoke someone's
access later.

---

**Tab 9 — rename to exactly: `Notifications`**

Row 1 headers, in order:
`notificationId`, `title`, `body`, `type`, `targetAudience`, `createdAt`

Like `StampTransactions`, you don't need to type anything into this one —
it's filled in automatically, both by the app (order status updates,
stamp milestones) and by staff using the admin panel's "Send
Notification" screen.

---

### C. Get the Spreadsheet ID

5. Look at the web address (URL) in your browser's address bar. It will
   look something like:
   `https://docs.google.com/spreadsheets/d/`**`1AbCdEfGhIjKlMnOpQrStUvWxYz`**`/edit`
6. Copy the long string of letters/numbers between `/d/` and `/edit` —
   that's your **Spreadsheet ID**. Save it in a text file.

## What to send back when you're done

- [ ] The **Spreadsheet ID** (from step C)
- [ ] Confirmation that all 9 tabs are named exactly as listed above
- [ ] Confirmation of who's listed in the `Staff` tab (needed so I know
      whose sign-in to test the admin panel with)

You do **not** need to share the spreadsheet with anyone else — the next
step (Step 4) sets up the connection securely from inside the sheet
itself.
