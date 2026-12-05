# Order log (Google Sheet)

When a customer taps **Send order on WhatsApp**, the app also sends the order
to a Google Sheet, one row per order. WhatsApp is still the real order record;
the sheet is a running list for the owner. There's no backend: the sheet's own
Apps Script receives the order.

- Sheet: [Copei Coffee Orders](https://docs.google.com/spreadsheets/d/1mRJzc5KogyRJtNDJsnvoc-pc_guoU4tv4WWPXRluF-o/edit)
- Columns: Logged at, Placed at, Name, Phone, Pickup, Items, Qty, Total (RM), Status, Notes.
  Status starts as `New`; change it to Paid / Collected / Cancelled by hand.
- Only the first tap logs the order, so tapping the button again doesn't add a second row.
- Logging is fire-and-forget: if the sheet is down or the URL is wrong,
  WhatsApp still opens and the order goes through as before.

## One-time setup

1. Open the sheet, then **Extensions → Apps Script**.
2. Replace everything in `Code.gs` with [`Code.gs`](Code.gs) from this folder. Save.
3. Optional check: pick `testLogOrder` in the function dropdown and press **Run**.
   Approve the permissions prompt (it only asks for this spreadsheet). A test row
   appears; delete it.
4. **Deploy → New deployment**, type **Web app**:
   - Execute as: **Me**
   - Who has access: **Anyone**
   Press Deploy and copy the **Web app URL** (ends in `/exec`).
5. In GitHub: **Settings → Secrets and variables → Actions → Variables → New
   repository variable**. Name `ORDER_LOG_URL`, value = the URL from step 4.
6. **Actions → Deploy web app to GitHub Pages → Run workflow** (or push to main).
   The live site then logs orders.

If you change `Code.gs` later, use **Deploy → Manage deployments → Edit → New
version** so the URL stays the same.

## Good to know

- Anyone who finds the URL could post fake rows. The script only accepts
  rows that look like orders and blocks spreadsheet formulas, but treat the
  sheet as a log, not proof of payment. Check payment in the bank app as now.
- Local builds log nothing unless you pass
  `--dart-define=ORDER_LOG_URL=<url>` to `flutter run` / `flutter build web`.
