# Bunkkerrs Auth Email Templates & Inbox Deliverability Fix

Why OTP emails go to **Spam**:
By default, Supabase Auth sends emails from its shared mailer (`noreply@mail.app.supabase.io`), which has weak domain reputation (shared across thousands of apps), strict rate limits (~2–4 emails/hr), and no SPF/DKIM alignment with your sender identity.

To land OTP emails reliably in **Gmail Primary Inbox**, do BOTH steps below:

---

## 1. Enable Custom SMTP in Supabase (Required for Primary Inbox)

> Custom SMTP cannot be set from Flutter/client code or MCP; it takes ~2 minutes in the Supabase Dashboard.

### Option A — Best for Production: Resend or Brevo (Free Tier)
1. Create a free account at **Resend** (`resend.com`, 3,000 emails/month free) or **Brevo** (`brevo.com`, 300/day free).
2. Add your sending domain (recommended, with SPF + DKIM + DMARC DNS records) and generate an SMTP API key.
3. Open **Supabase Dashboard → Project Settings → Authentication → SMTP Settings**:
   - Toggle **Enable Custom SMTP** = **ON**
   - **Sender email**: `noreply@yourdomain.com`
   - **Sender name**: `Bunkkerrs`
   - **Host**: `smtp.resend.com` (or `smtp-relay.brevo.com`)
   - **Port**: `465` (Resend) or `587` (Brevo)
   - **Username / Password**: from Resend/Brevo SMTP settings
4. Click **Save**.

### Option B — Quickest Zero-Domain Setup (Gmail App Password)
1. Enable **2-Step Verification** on the Google account you want to send from.
2. Create a 16-character **App Password** (`myaccount.google.com/apppasswords`).
3. Open **Supabase Dashboard → Project Settings → Authentication → SMTP Settings**:
   - Toggle **Enable Custom SMTP** = **ON**
   - **Sender email**: `youraddress@gmail.com`
   - **Sender name**: `Bunkkerrs`
   - **Host**: `smtp.gmail.com`
   - **Port**: `465`
   - **Username**: `youraddress@gmail.com`
   - **Password**: your 16-character Google App Password (no spaces)
4. Click **Save** and send a test OTP signup.

---

## 2. Apply Link-Free High-Deliverability OTP Template (Critical for Gmail Primary Inbox)

Even with Gmail SMTP or Resend, **clickable `supabase.co` confirmation links inside signup emails trigger Gmail's cross-domain phishing/spam filter**. Keep **zero URLs** in `Confirm sign up` so students get only the clean 6-digit OTP (`{{ .Token }}`):

1. Open **Supabase Dashboard → Authentication → Emails (Templates)**.
2. Select **Confirm sign up**:
   - **Subject**: `{{ .Token }} is your Bunkkerrs verification code`
   - **Body**: Paste the link-free [`confirm_signup.html`](confirm_signup.html) and click **Save**.
3. If you use **Resend**, verify a real domain (`SPF + DKIM + DMARC` DNS records green) — never use `onboarding@resend.dev` in production.
4. Select **Reset password**:
   - **Subject**: `Reset your Bunkkerrs password`
   - **Body**: Paste the contents of [`reset_password.html`](reset_password.html) and click **Save**.

---

## 3. Redirect URL for Deep Link (Optional)
Open **Supabase Dashboard → Authentication → URL Configuration → Redirect URLs** and keep:
`bunkkerrs://login-callback`
