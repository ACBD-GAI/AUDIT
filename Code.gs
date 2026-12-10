/**
 * DOCFLOW OTP EMAIL SENDER ONLY.
 * This Apps Script does NOT host the website and does NOT connect to Supabase.
 * GitHub Pages / Vercel hosts index.html. Supabase Edge Function handles the API.
 * Set DOCFLOW_OTP_HOOK_SECRET in Apps Script > Project Settings > Script Properties.
 */

function doGet() {
  return jsonOutput_({ ok: true, service: 'DOCFLOW OTP sender', message: 'Ready' });
}

function doPost(e) {
  try {
    const raw = e && e.postData && e.postData.contents ? e.postData.contents : '{}';
    const payload = JSON.parse(raw);
    const expectedSecret = PropertiesService.getScriptProperties().getProperty('DOCFLOW_OTP_HOOK_SECRET');

    if (!expectedSecret || !payload.secret || !constantTimeEqual_(String(payload.secret), String(expectedSecret))) {
      return jsonOutput_({ ok: false, message: 'Unauthorized request.' });
    }

    const email = String(payload.email || '').trim().toLowerCase();
    const code = String(payload.code || '').trim();
    const purpose = String(payload.purpose || '').trim().toLowerCase();

    if (!isValidEmail_(email)) return jsonOutput_({ ok: false, message: 'Invalid email address.' });
    if (!/^\d{6}$/.test(code)) return jsonOutput_({ ok: false, message: 'Invalid verification code.' });
    if (purpose !== 'register' && purpose !== 'login') return jsonOutput_({ ok: false, message: 'Invalid email purpose.' });

    const action = purpose === 'register' ? 'complete your DOCFLOW registration' : 'sign in to DOCFLOW';
    const subject = purpose === 'register' ? 'Verify your DOCFLOW account' : 'Your DOCFLOW sign-in code';
    const html = '<div style="font-family:Arial,sans-serif;max-width:520px;margin:auto;color:#182230;border:1px solid #e5eaf0;border-radius:14px;padding:28px">' +
      '<div style="font-size:12px;letter-spacing:2px;font-weight:700;color:#0b806e">DOCFLOW</div>' +
      '<h2 style="margin:18px 0 8px">Verify your email</h2>' +
      '<p style="color:#596579;line-height:1.6">Use this code to ' + action + '. It expires in 10 minutes.</p>' +
      '<div style="font-size:34px;font-weight:700;letter-spacing:8px;background:#f3f7f8;padding:18px;text-align:center;border-radius:10px">' + code + '</div>' +
      '<p style="color:#7b8795;font-size:12px;margin-top:22px">Never share this code. If you did not request it, you can ignore this email.</p></div>';

    MailApp.sendEmail({
      to: email,
      subject: subject,
      name: 'DOCFLOW Document Approval',
      body: 'Your DOCFLOW verification code is ' + code + '. It expires in 10 minutes. Do not share this code.',
      htmlBody: html
    });

    return jsonOutput_({ ok: true, message: 'OTP email sent.' });
  } catch (error) {
    return jsonOutput_({ ok: false, message: error && error.message ? error.message : String(error) });
  }
}

// Run once from the Apps Script editor to grant email permission.
function authorizeDocflowEmail() {
  const remaining = MailApp.getRemainingDailyQuota();
  Logger.log('DOCFLOW email sender authorized. Remaining daily recipients: ' + remaining);
  return 'Email permission authorized. Remaining daily recipients: ' + remaining;
}

function jsonOutput_(value) {
  return ContentService.createTextOutput(JSON.stringify(value))
    .setMimeType(ContentService.MimeType.JSON);
}

function isValidEmail_(email) {
  return /^[^\s@]+@[^\s@]+\.[^\s@]+$/.test(email) && email.length <= 254;
}

function constantTimeEqual_(a, b) {
  if (a.length !== b.length) return false;
  let difference = 0;
  for (let i = 0; i < a.length; i++) difference |= a.charCodeAt(i) ^ b.charCodeAt(i);
  return difference === 0;
}
