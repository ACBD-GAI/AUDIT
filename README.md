# DOCFLOW (GitHub / Vercel)

The static website is `index.html` and is hosted by GitHub Pages or Vercel. Google Apps Script is only the OTP email sender. The Supabase Edge Function is the backend/API. See [README_SETUP.txt](README_SETUP.txt) for the full installation sequence.

Supabase project: `zjuivpsvhuzceltszjut`.

**Never commit secrets.** The website may contain only the Supabase publishable/anon key. Keep `SUPABASE_SERVICE_ROLE_KEY`, `DOCFLOW_OTP_HOOK_SECRET`, and `DOCFLOW_OTP_PEPPER` in server-side settings only.
