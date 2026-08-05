# Manual Setup Instructions

These are the steps that need a real person (not code) to do — creating
accounts, filling in business details, clicking through web consoles.
**Do them in this order**, since each one either takes time to get
approved or is needed before the next one:

1. [`01-hitpay-account-setup.md`](./01-hitpay-account-setup.md) — Register
   for payment processing. Start this first; approval can take a few
   days.
2. [`02-firebase-project-setup.md`](./02-firebase-project-setup.md) — Set
   up login and push notifications. Do this while waiting on Step 1.
3. [`03-google-sheets-workbook-setup.md`](./03-google-sheets-workbook-setup.md)
   — Create the app's database.
4. [`04-apps-script-deployment-setup.md`](./04-apps-script-deployment-setup.md)
   — Connect the database to the internet so the app can use it. Do this
   right after Step 3.

Each file ends with a **"What to send back when you're done"** checklist —
that's the information your developer needs from you to continue building.

Steps 2–4 can be done in any order relative to each other, but all should
happen before Step 1's HitPay approval typically comes through, so
there's no idle waiting.
