# Step 1: Set Up Your HitPay Account

**Goal:** Create a HitPay (Malaysia) merchant account so the app can accept
payments — cards, FPX online banking, Touch 'n Go eWallet, GrabPay, and
ShopBack Pay.

**Do this first**, before any other setup step, because HitPay needs to
verify your business documents and that can take a few business days. You
can do the other setup steps (Firebase, Google Sheets) while you wait for
HitPay to approve you.

**Time needed:** About 20–30 minutes of your time, then a few days of
waiting for approval (you don't need to do anything during the wait).

## What you'll need before you start

Have these ready on your computer or phone:
- Your email address and a phone number for the business.
- A photo or scan of your IC (identity card) or passport.
- If Copei Coffee is a registered business: your SSM registration
  certificate (or equivalent business registration document). If it's not
  registered yet, you may still be able to sign up as a sole proprietor —
  HitPay will tell you what's needed during sign-up.
- Your bank account details (bank name, account number, account holder
  name) — this is where payments will be paid out to.

## Steps

1. Open your web browser and go to **hitpayapp.com**.
2. Click **"Get Started"** or **"Sign Up"** (usually a button near the top
   right of the page).
3. When asked to choose a country, select **Malaysia**.
4. Enter your business email address and create a password. Use an email
   you check regularly — HitPay will send you a verification link and
   important account updates.
5. Check your email inbox for a message from HitPay and click the
   verification link inside it. (If you don't see it within a few
   minutes, check your Spam/Junk folder.)
6. Log back into HitPay with your new email and password.
7. You'll be asked to fill in your business profile. Enter:
   - Business name: **Copei Coffee**
   - Business type: choose **Food & Beverage** / **Café / Restaurant**
     (pick whichever option most closely matches)
   - Business registration number (if you have an SSM number, enter it
     here — if not, follow whatever option HitPay shows for
     unregistered/sole proprietor businesses)
   - Business address and phone number
8. Upload the documents HitPay asks for. This typically includes:
   - Your IC or passport photo
   - Your SSM certificate (if applicable)
   - Proof of bank account (e.g. a bank statement or bank confirmation
     letter, if requested)
9. Enter your bank account details for payouts (the account where you want
   to receive money from sales).
10. Submit the application for review. You should see a confirmation
    message like "Your application is under review."
11. **Wait for approval.** This is usually a few business days. HitPay will
    email you once your account is approved. You don't need to do
    anything else until you get that email — move on to the next setup
    step (Firebase) while you wait.

## Once you get the "approved" email, come back and do these final steps:

12. Log in to your HitPay dashboard.
13. Find the **"Payment Methods"** section (may be under Settings) and
    turn on: **Cards** (Visa/Mastercard), **FPX**, **Touch 'n Go
    eWallet**, **GrabPay**, and **ShopBack Pay**. If any of these show as
    "requires approval" or aren't available yet, enable the ones you can
    now — the rest can be added later.
14. Find the **"Developers"** or **"API Keys"** section (may be under
    Settings).
15. Click **"Generate API Key"** (or similar). This creates:
    - An **API Key**
    - A **Salt** (sometimes called a "webhook secret" or "signing
      secret")
16. **Copy both values somewhere safe** — a password manager, or a private
    note. Treat these like passwords: anyone who has them could take
    payments through your account.

## What to send back when you're done

Once you've completed step 16, send these to your developer through a
secure channel (not a public chat or email you'd be uncomfortable
forwarding — a password manager's "share" feature, or a private message,
is fine):

- [ ] The **API Key**
- [ ] The **Salt / webhook secret**
- [ ] Confirmation of which payment methods you were able to enable
      (Cards / FPX / Touch 'n Go / GrabPay / ShopBack Pay)

**Do not commit these values to GitHub or paste them into any public
place** — they will be stored securely in the app's configuration, not in
the code itself.
