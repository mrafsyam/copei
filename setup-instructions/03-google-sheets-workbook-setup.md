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
