DOCFLOW - GITHUB / VERCEL REBUILD
=================================

THIS IS THE CORRECT HOSTING SETUP
---------------------------------
- index.html is the WEBSITE. Upload it to your GitHub repository.
- GitHub Pages or Vercel serves the website to employees.
- Google Apps Script is ONLY the OTP email sender. It does not host the website.
- A Supabase Edge Function is the secure API/backend.
- Supabase stores separate DOCFLOW users, OTP challenges, sessions, documents, and private files.

Your existing Supabase project is reused:
https://zjuivpsvhuzceltszjut.supabase.co
Project ref: zjuivpsvhuzceltszjut

DOCFLOW does NOT use Supabase Auth and does NOT add employees to auth.users.
It does not alter the VillFam tables or the previous employee_file_reviews table.

PACKAGE FILES
-------------
index.html                              Static website for GitHub / Vercel
setup.sql                               Separate DOCFLOW tables + private bucket
Code.gs                                 Apps Script OTP email sender ONLY
appsscript.json                        Apps Script manifest
supabase/config.toml                    Edge Function settings
supabase/functions/docflow-api/index.ts Secure API/backend
.gitignore                              Suggested Git ignore rules

INSTALLATION ORDER
==================

STEP 1 - CREATE THE DOCFLOW DATABASE OBJECTS
--------------------------------------------
1. Open:
   https://supabase.com/dashboard/project/zjuivpsvhuzceltszjut/sql/new
2. Open setup.sql in this package.
3. Copy the full SQL, paste it into Supabase SQL Editor, and click Run.
4. Confirm that the result lists these four tables:
   docflow_users
   docflow_otp_challenges
   docflow_sessions
   docflow_documents
5. Confirm the private bucket named docflow-private-files exists in Storage.

This SQL creates separate DOCFLOW objects. It does not modify auth.users, VillFam tables,
or the earlier employee_file_reviews table. If you already ran the previous DOCFLOW SQL,
these CREATE TABLE IF NOT EXISTS statements are designed to reuse the same DOCFLOW tables.

STEP 2 - SET UP GOOGLE APPS SCRIPT FOR OTP EMAIL ONLY
----------------------------------------------------
1. Go to https://script.google.com/ and create a NEW standalone Apps Script project.
2. Name it: DOCFLOW OTP Email Sender.
3. Open Code.gs in this package. Copy all code into the Apps Script editor's Code.gs file.
4. In Apps Script Project Settings > Script Properties, add:

   Property: DOCFLOW_OTP_HOOK_SECRET
   Value: create a long random secret (at least 40 characters; letters and numbers are easiest).

   Keep a copy of this same secret. You will enter it into Supabase in Step 3.
   Do not put the secret in index.html or in GitHub.

5. In the Apps Script function dropdown, choose authorizeDocflowEmail and click Run.
6. Approve Google's email permission request.
7. Click Deploy > New deployment > Web app.
8. Set Execute as: Me.
9. Set Who has access: Anyone.
10. Click Deploy and copy the Web app URL ending in /exec.

IMPORTANT: Do NOT create an HTML file in Apps Script. Do NOT paste index.html into Apps Script.
Apps Script is only the private OTP email delivery endpoint called by the Supabase Edge Function.

STEP 3 - CONFIGURE AND DEPLOY THE SUPABASE EDGE FUNCTION
-------------------------------------------------------
Use a Windows PowerShell terminal opened in the DOCFLOW_GitHub_Rebuild folder.
The Supabase CLI is required. Your project ref is already known:

   zjuivpsvhuzceltszjut

If the project is not linked in this folder, run:

   npx.cmd supabase login
   npx.cmd supabase link --project-ref zjuivpsvhuzceltszjut

Now set these THREE secrets. Replace the values with your own:

   npx.cmd supabase secrets set DOCFLOW_OTP_HOOK_URL="PASTE_YOUR_APPS_SCRIPT_WEB_APP_EXEC_URL" DOCFLOW_OTP_HOOK_SECRET="PASTE_THE_SAME_SECRET_FROM_APPS_SCRIPT" DOCFLOW_OTP_PEPPER="PASTE_A_DIFFERENT_LONG_RANDOM_SECRET" --project-ref zjuivpsvhuzceltszjut

DOCFLOW_OTP_HOOK_URL must be the Apps Script URL ending in /exec.
DOCFLOW_OTP_HOOK_SECRET must exactly match the Apps Script Script Property.
DOCFLOW_OTP_PEPPER must be a DIFFERENT long random secret. It is used to HMAC-hash OTPs.
Do not put either secret in index.html or GitHub.

The Edge Function uses the Supabase project's built-in SUPABASE_URL and
SUPABASE_SERVICE_ROLE_KEY server secrets. You do not paste the service-role key into
Apps Script or the website.

Deploy the function:

   npx.cmd supabase functions deploy docflow-api --no-verify-jwt --project-ref zjuivpsvhuzceltszjut

The function has its own DOCFLOW session-token checks. The --no-verify-jwt setting is
intentional because this separate DOCFLOW login does not use Supabase Auth JWTs.
The function still requires the project's publishable key at the API gateway and checks
its own DOCFLOW session token for every account/document operation.

STEP 4 - CONFIGURE THE STATIC WEBSITE
------------------------------------
1. Open index.html in VS Code or Notepad.
2. Near the top of the JavaScript, find:

   const SUPABASE_PUBLIC_KEY = 'PASTE_YOUR_SUPABASE_PUBLISHABLE_OR_ANON_KEY';

3. Open Supabase Dashboard > Project Settings > API Keys.
4. Copy the Publishable key (it begins with sb_publishable_). A legacy anon key also works.
5. Paste the key between the quotes in index.html.
6. Save index.html.

Only the publishable/anon key belongs in the website. NEVER put the secret/service_role key
in index.html, GitHub, Vercel, or a browser.

STEP 5 - UPLOAD TO GITHUB
------------------------
1. Open your GitHub repository (create a new repository named DOCFLOW if preferred).
2. Upload these items to the repository root:
   - index.html
   - setup.sql (optional to keep as a reference)
   - Code.gs (optional to keep as a reference; no secret is inside it)
   - appsscript.json (optional reference)
   - supabase folder (REQUIRED for the Edge Function source)
   - README_SETUP.txt
3. Commit the files to the main branch.

If using GitHub Pages:
- Repository > Settings > Pages.
- Choose Deploy from a branch.
- Branch: main; Folder: / (root).
- Save. GitHub will publish index.html at your Pages URL.

If using Vercel:
- Import the GitHub repository into Vercel.
- Framework preset: Other.
- Build command: leave blank.
- Output directory: .
- Deploy. Vercel will serve the root index.html.

STEP 6 - TEST WITH TWO EMPLOYEE EMAILS
--------------------------------------
1. Open the deployed GitHub Pages / Vercel website.
2. Select Create account, enter an employee name and email, and request the OTP.
3. The email should arrive from the Gmail account that owns the Apps Script.
4. Enter the six-digit code. DOCFLOW creates the employee in public.docflow_users.
5. Repeat with a second employee email. The second account can act as reviewer.
6. Sign in as employee 1, upload a document, and assign employee 2's registered email.
7. Sign in as employee 2, open For my review, preview the file, and approve/reject it.
8. Sign back in as employee 1. The download button appears only after approval.

HOW THE ACCESS RULES WORK
-------------------------
- Employee records are in public.docflow_users, not auth.users.
- Registration and login both require a six-digit OTP sent by Apps Script.
- OTP expires after 10 minutes and is limited to five attempts.
- OTP email requests are rate-limited to five per email per hour, 20 total per hour, and 80 total per day.
- DOCFLOW session tokens are random and only their SHA-256 hashes are stored in the database.
- A reviewer can open the file assigned to them.
- The uploader cannot download the file until its status is approved.
- The Storage bucket is private. The Edge Function issues short-lived signed URLs after checking permissions.
- Maximum file size is 50 MB.

TROUBLESHOOTING
---------------
OTP does not arrive:
- Check Gmail spam/junk.
- Open Apps Script > Executions and look for errors.
- Confirm the Apps Script web app is deployed with access set to Anyone.
- Confirm DOCFLOW_OTP_HOOK_URL and DOCFLOW_OTP_HOOK_SECRET in Supabase secrets exactly match.
- Confirm authorizeDocflowEmail was run and granted permission.
- Google MailApp has daily sending quotas.

Edge Function returns 401:
- Confirm you deployed with --no-verify-jwt.
- Ensure the website contains the project's publishable/anon key.
- Check that the request includes the apikey header (the included index.html does this).

Edge Function returns 404:
- Confirm docflow-api was deployed to project ref zjuivpsvhuzceltszjut.
- Confirm the endpoint is https://zjuivpsvhuzceltszjut.supabase.co/functions/v1/docflow-api.

Reviewer email not found:
- The reviewer must register in DOCFLOW first using that exact email address.

Upload fails:
- Confirm setup.sql created the docflow-private-files bucket.
- Confirm the Edge Function deployed and its Supabase service role configuration is present.
- The bucket must remain private.

IMPORTANT SECURITY NOTES
------------------------
- Never expose SUPABASE_SERVICE_ROLE_KEY or DOCFLOW_OTP_HOOK_SECRET or DOCFLOW_OTP_PEPPER.
- The only Supabase key in index.html is the publishable/anon key.
- Do not make docflow-private-files public.
- Do not paste secrets into GitHub commits, issue trackers, or chat.
- Test with two employee accounts before using confidential production documents.
- This is a first release; check the Apps Script and Supabase logs during your initial tests.
