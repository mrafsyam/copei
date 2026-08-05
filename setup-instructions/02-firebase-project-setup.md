# Step 2: Set Up Your Firebase Project

**Goal:** Create the Firebase project that will handle customer login
(phone number / email sign-in) and push notifications (order status
alerts, promo alerts).

**Do this second**, while you're waiting for HitPay to approve your
account from Step 1.

**Time needed:** About 20 minutes.

## What you'll need before you start

- A Google account (a regular Gmail account works fine). If you don't have
  one, go to **accounts.google.com/signup** to create one first.

## Steps

### A. Create the project

1. Open your web browser and go to **console.firebase.google.com**.
2. Log in with the Google account you want to own this project (this
   should ideally be an account you and the business will keep long-term,
   not a personal throwaway account).
3. Click **"Add project"** (or **"Create a project"**).
4. Type the project name: **Copei Coffee**. Click **Continue**.
5. You'll be asked about Google Analytics — either option is fine. If
   unsure, turn it **off** to keep things simple. Click **Continue** (or
   **Create project**).
6. Wait about 30 seconds while Firebase sets up the project, then click
   **Continue** to go to the project dashboard.

### B. Turn on login methods

7. In the left-hand menu, click **Build**, then click **Authentication**.
8. Click **"Get started"**.
9. You'll see a list of sign-in providers. Click on **Phone**.
10. Toggle it to **Enable**, then click **Save**.
11. Click on **Email/Password** from the same list.
12. Toggle it to **Enable**, then click **Save**.

That's the minimum needed. (You can skip Google/Apple sign-in for now —
we can add those later if you want them.)

### C. Register the app so it can connect to Firebase

You'll register three "apps" inside this one Firebase project — one each
for Android, iOS, and Web. Don't worry, this doesn't mean building three
separate apps; it's just how Firebase connects to each platform our one
Flutter app runs on.

13. Click the **gear icon** ⚙️ near "Project Overview" in the top-left,
    then click **"Project settings"**.
14. Scroll down to the **"Your apps"** section.
15. Click the **Android icon** (it looks like the Android robot).
    - **Android package name**, type exactly:
      `com.copeicoffee.copei_coffee`
    - App nickname: `Copei Coffee Android` (optional, just a label)
    - Leave the debug signing certificate field blank for now.
    - Click **"Register app"**.
    - Click **"Download google-services.json"** — save this file
      somewhere you can find it (e.g. your Desktop or Downloads folder).
    - Click through the remaining steps (you can click **"Next"** a few
      times) until you reach **"Continue to console"**.
16. Back in **"Your apps"**, click **"Add app"** again and choose the
    **iOS icon** (Apple logo).
    - **iOS bundle ID**, type exactly: `com.copeicoffee.copeiCoffee`
    - App nickname: `Copei Coffee iOS` (optional)
    - Click **"Register app"**.
    - Click **"Download GoogleService-Info.plist"** — save this file in
      the same place as the previous one.
    - Click through the remaining steps until **"Continue to console"**.
17. Click **"Add app"** one more time and choose the **Web icon**
    (`</>` symbol).
    - App nickname: `Copei Coffee Web`
    - Click **"Register app"**.
    - You'll see a box of code with values like `apiKey`, `authDomain`,
      `projectId`, etc. **Take a screenshot of this box**, or copy and
      paste all of it into a text file and save it.
    - Click **"Continue to console"**.

### D. Confirm push notifications are ready

18. Still in **Project settings**, click the **"Cloud Messaging"** tab.
19. Confirm you see **"Firebase Cloud Messaging API (V1)"** listed as
    **Enabled**. If it shows a button to enable it, click that button.

## What to send back when you're done

Send your developer:

- [ ] The `google-services.json` file (from step 15)
- [ ] The `GoogleService-Info.plist` file (from step 16)
- [ ] The screenshot or text copy of the Web app config box (from step 17)

These files identify your app to Firebase — they're not passwords, so it's
fine to send them by email or file-sharing link to your developer.
