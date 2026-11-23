# Security model

The guiding principle is **zero trust in the front end**. The web page is public, anyone can read its source, and I assume an attacker has the code, the API URL and the public key. None of that should get them a single row of data. Everything that actually protects the data lives server-side in the database, and it's layered so that no single mistake exposes anything.

## Threat model

| Who | What they can try | What stops them |
|-----|-------------------|-----------------|
| Anonymous visitor | Read the page source, grab the anon key, hit the API directly | Row-Level Security — the anon role can't read any table |
| Signed-in but unauthorised user | Log in, then query the API | `is_it_staff()` check — not on the allowlist, zero rows |
| Attacker injecting data | Store `<script>` in a device note to run on someone else's screen | Output escaping + Content-Security-Policy |
| Network attacker | Intercept or tamper with traffic | TLS everywhere + HSTS |
| Someone phishing staff | Fake the login page, harvest a password | 2FA + custom domain + user training (see residual risk) |

## 1. Authentication

- Logins go through **Supabase Auth** (email + password) over HTTPS. The app never stores the password; it only holds a short-lived session token.
- **Public sign-ups are disabled** — accounts are created by an admin, so random people can't register.
- **Leaked-password protection** is on (passwords are checked against known breach corpora) with a minimum length.
- **2FA** is enabled on the admin accounts for Supabase and the hosting provider, since those are the keys to everything.

## 2. Authorisation (the core defence)

Row-Level Security is enabled on **every** table, and the policy is the same everywhere: a request only sees rows if it comes from a signed-in user whose email is in the `it_staff` table.

```sql
create policy "it staff only" on public.<table>
  for all to authenticated
  using (public.is_it_staff()) with check (public.is_it_staff());
```

- `is_it_staff()` is a `security definer` function that checks the caller's email against the allowlist. Execution is revoked from `anon` and granted only to authenticated users.
- The `it_staff` table has RLS on with **no policies at all**, so the allowlist itself can't be read or edited through the API — only from the dashboard.
- The `all_devices` and `device_checkout_status` views use **`security_invoker`**, so they run with the caller's permissions instead of bypassing RLS (a classic view-leak that `security_invoker` closes).
- `SELECT` on the combined view is explicitly **revoked from `anon`**.

Net effect: anon gets nothing, authenticated-but-not-staff gets nothing, only real IT staff get data.

## 3. Transport security

- HTTPS/TLS on every request (handled by the CDN). No plain HTTP.
- **HSTS** header tells browsers to refuse HTTP for the domain.

## 4. Browser-side hardening (the `_headers` file)

The host serves these on every response:

| Header | Purpose |
|--------|---------|
| `Content-Security-Policy` | Whitelists exactly which script/style/font/connect origins are allowed — blocks injected or third-party scripts |
| `X-Frame-Options: DENY` | Can't be embedded in an iframe → clickjacking protection |
| `X-Content-Type-Options: nosniff` | Stops MIME-type sniffing |
| `Referrer-Policy: no-referrer` | Doesn't leak the URL to other sites |
| `Permissions-Policy` | Disables geolocation/payment/etc.; camera limited to self (for the scanner) |
| `Strict-Transport-Security` | Enforces HTTPS |

## 5. Injection / XSS prevention

- Every value rendered into the page is passed through an HTML-escaping helper, so a device note like `<img onerror=...>` shows as text, never executes.
- The CSP is a **second layer**: even if something slipped past escaping, the browser won't run an injected inline or third-party script.
- Database access goes through the Supabase client with parameterised queries — no string-built SQL, so no SQL injection.
- App-level guards: duplicate device IDs are rejected, deletes require confirmation, and branch moves are transactional.

## 6. Key management

| Key | Where it lives | Public? |
|-----|----------------|---------|
| anon / publishable | in the web page | **yes** — safe, it's protected by RLS |
| service_role / secret | only the NAS backup script | **never** in the front end, the repo, or anywhere public |

If the anon key ever needed rotating it's a one-line change; the secret key never leaves the server and is stored in an admin-only folder.

## 7. Data minimisation & privacy

- The inventory includes staff names, so it's treated as personal data — kept in the database, never in this repo.
- This public repo contains **no** real data, no live keys, and no company specifics.
- Backups that contain names live in an admin-only location.

## 8. Backup & recovery

- A nightly script exports the whole database to plain-text CSV/SQL/JSON on a NAS, so there's always an **off-platform** copy if the cloud project is lost or corrupted.
- Restore is a single SQL file pasted back into the database.

## 9. Monitoring

- Supabase's built-in **security advisors** are checked after any schema change — they flag missing RLS policies, over-exposed functions, and weak auth settings.

## Self-test (prove the lockdown)

Signed out, paste into the browser console:

```js
fetch("https://YOUR-PROJECT.supabase.co/rest/v1/all_devices?select=*",
  { headers: { apikey: "YOUR-ANON-KEY" } })
  .then(r => r.json()).then(console.log)
```

Expected: `[]` or a permission error. If it ever returns rows, the policies aren't applied — re-run `schema.sql`.

## Residual risk: phishing

The weakest link isn't the code — it's a human being tricked into typing their password on a fake copy of the login page. Mitigations:

- a **custom company domain** staff recognise (so a look-alike URL stands out),
- optionally putting **Cloudflare Access** in front as a second identity wall before the app even loads,
- **2FA** so a stolen password alone is useless,
- telling staff to open their bookmark, never a login link from an email.

## Hardening checklist (deployment)

- [ ] `schema.sql` applied; signed-out self-test returns nothing
- [ ] Public sign-ups **off**; leaked-password protection **on**; min length 10+
- [ ] Only real IT staff in `it_staff`; leavers removed same day
- [ ] HTTPS only; security headers present (verify at securityheaders.com)
- [ ] 2FA on the Supabase and hosting accounts
- [ ] Secret key only on the NAS, never committed
- [ ] Supabase security advisors clean after any schema change
