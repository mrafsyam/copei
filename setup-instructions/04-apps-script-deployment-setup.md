# Step 4: Deploy the Backend (Google Apps Script)

**Goal:** Turn your Google Sheet from Step 3 into a live web address (API)
that the app can talk to, by attaching a small script to it.

**Do this fourth**, right after finishing Step 3 — you need the
spreadsheet to exist first.

**Time needed:** About 15 minutes.

This step only sets up a placeholder that proves the connection works.
Later, as more app features are built, you'll be asked to come back,
replace the code with an updated version, and redeploy — that's expected
and normal, not a sign anything went wrong.

## Steps

1. Open the **"Copei Coffee DB"** spreadsheet you created in Step 3 (go to
   **sheets.google.com** and click on it).
2. At the top menu, click **Extensions**, then click **Apps Script**. This
   opens a new tab with a code editor.
3. You'll see a file called `Code.gs` with some placeholder text like
   `function myFunction() {}`. Click inside that editor area and select
   **all** the existing text (click inside the box, then press
   **Ctrl+A** on Windows/Linux or **Cmd+A** on Mac), then press
   **Delete** to clear it.
4. Copy the code below **exactly**, including the comment lines at the
   top (select it all, copy it), then paste it into the now-empty editor:

   ```javascript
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
   ```

5. At the top of the page, click the **project name** (it may say
   "Untitled project") and rename it to: **Copei Coffee Backend**
6. Click the **save icon** (looks like a floppy disk) near the top-left,
   or press **Ctrl+S** / **Cmd+S**.
7. Click the blue **"Deploy"** button in the top-right, then click
   **"New deployment"**.
8. A panel opens. Next to **"Select type"**, click the **gear/settings
   icon** ⚙️ and choose **"Web app"** from the list.
9. Fill in:
   - **Description:** `Copei Coffee API v1`
   - **Execute as:** leave as **"Me"**
   - **Who has access:** change this to **"Anyone"**
10. Click **"Deploy"**.
11. Google will ask you to authorize the script. Click **"Authorize
    access"**.
12. Choose your Google account.
13. You'll likely see a warning screen that says something like **"Google
    hasn't verified this app"**. This is expected and safe — it's just
    Google being cautious because this is a script you wrote yourself,
    not a public app. Click **"Advanced"** (small text link), then click
    **"Go to Copei Coffee Backend (unsafe)"**.
14. Click **"Allow"** on the next screen to grant the permissions.
15. You'll now see a **Web app URL** — a long web address starting with
    `https://script.google.com/macros/s/...`. Click the **copy icon**
    next to it, or select and copy it manually.
16. Click **"Done"**.

### Quick check that it worked

17. Open a new browser tab and paste the Web app URL you copied, then
    press Enter. You should see a small block of text appear that looks
    like:
    ```
    {"status":"ok","message":"Copei Coffee API is running","time":"..."}
    ```
    If you see that, it worked! If you see an error page instead, go back
    and re-check steps 9–14 (the "Who has access" setting is the most
    common thing to get wrong — it must be "Anyone", not "Only myself").

## What to send back when you're done

- [ ] The **Web app URL** (from step 15)
- [ ] Confirmation that the quick check in step 17 showed the "ok" message

## A note on future updates

Whenever your developer gives you updated backend code (for Phase 1 and
beyond), you'll repeat steps 3–4 (replace the code) and steps 7–16 (deploy
again) — except in step 7, choose **"Manage deployments"** instead of
"New deployment", click the pencil/edit icon on the existing deployment,
change the version to **"New version"**, and click **"Deploy"**. This
keeps the same Web app URL so nothing else needs to change.
