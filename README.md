# Device QR Tracker

> *Scan a sticker, find the laptop. Built because our Excel sheet gained sentience and started lying to us.*

A lightweight web app for keeping track of company computers. Every PC, laptop and printer gets a QR sticker — scan it with a phone and you instantly see what the device is, which branch it's at, who's using it, its licence status and its hardware details. You can also check devices in and out when someone borrows one, print QR labels, and export the whole inventory to Excel.

I built this for the IT team at the company I work at. We run it across several branches and it tracks the whole fleet of machines.

> This is a sanitised public version for portfolio purposes — the demo data, company name and backend keys are all placeholders. The real deployment runs on a private Supabase project.

![Device list, device detail and check in/out](screenshots/devices.png)

## The problem I was solving

We were tracking the device inventory in a big shared Excel file and it was constantly out of date. Nobody really knew which laptop was with who. Machines got moved between branches without anyone writing it down. And during our software-licence audit it was painful to see which PCs were sorted and which still needed checking.

I wanted something I could pull out on my phone, scan a sticker, and get the answer in two seconds — and update it right there instead of going back to a spreadsheet later. So I built it.

## How it works

Here's roughly how I drew it out when I was figuring it out:

![How it works](screenshots/how-it-works.png)

The QR stickers just hold the device's asset tag (e.g. `AC-HQ-PC01`). Any phone camera can read that as plain text, and inside the app the scanner pulls up the full live record.

Under the hood it's a single-page web app — no server of my own to run or babysit. The page is static files on a CDN, and all the data lives in a Supabase (Postgres) database. The page loads the device list straight from the database over HTTPS and writes changes back the same way.

![Architecture](screenshots/architecture.png)

### The design decision I'm most happy with: security lives in the database

Because the page is public, I treat it as trusting nothing. The Supabase key baked into the page is the *public* anon key — it's meant to be public and it can't read anything on its own. Every table has Row Level Security, and the policy only lets through a request that is (a) signed in and (b) from an email on the `it_staff` list. So even if someone grabs the key and the API URL, they get back an empty list. Staff names and device notes never leak to anyone who isn't an authorised user.

I wrote up the model in [docs/SECURITY.md](docs/SECURITY.md), including a one-line self-test you can paste into the browser console to prove the lockdown works.

## Security

I treated this as if it were exposed to the internet from day one — because it is. The front end is public and trusted with nothing; every real control is server-side and layered, so no single slip exposes data.

| Layer | Measure |
|-------|---------|
| **Authentication** | Supabase Auth (email + password), public sign-ups disabled, leaked-password protection, 2FA on admin accounts |
| **Authorisation** | Row-Level Security on every table; an `is_it_staff()` allowlist check means only approved IT staff get rows. The allowlist table itself has no API policy; views use `security_invoker` so they can't bypass RLS; `anon` is revoked |
| **Transport** | HTTPS/TLS everywhere + HSTS |
| **Browser hardening** | Content-Security-Policy, `X-Frame-Options: DENY`, `nosniff`, `Referrer-Policy`, `Permissions-Policy` (shipped in `_headers`) |
| **Injection / XSS** | All output HTML-escaped, CSP as a second layer, parameterised DB queries |
| **Keys** | Only the public anon key is in the app; the secret key never leaves the server or touches this repo |
| **Backups** | Nightly off-platform plain-text export, one-file restore |

**The headline:** an attacker can have the code, the API URL and the public key — the standard self-test below still returns an empty list.

```js
// signed out, in the browser console:
fetch("https://YOUR-PROJECT.supabase.co/rest/v1/all_devices?select=*",
  { headers: { apikey: "YOUR-ANON-KEY" } }).then(r => r.json()).then(console.log)
// → []   (Row-Level Security blocks anyone who isn't signed-in IT staff)
```

The full write-up — threat model, every layer, and a hardening checklist — is in **[docs/SECURITY.md](docs/SECURITY.md)**.

## Design

Before writing any code I sketched the three screens that matter, because the whole point was to use this one-handed on a phone while standing next to a dusty PC. So everything had to be thumb-reachable and readable at a glance.

![Design draft](screenshots/design-draft.png)

A few things I decided early and stuck with:

- **Status is a colour, not a word** — green / amber / red, so you get the answer before you've read anything.
- **Filter chips instead of dropdowns** — faster to tap, and you can see every option at once.
- **Everything about a device on one scroll** — no tabs to dig through.
- **One main action per screen** — the important button is obvious, everything else stays quiet.

## Features

| | |
|---|---|
| **Scan** | Live camera scanner, photo upload, or type the tag |
| **Device list** | Search + filter by type / branch / licence; the type tiles double as live counts |
| **Device detail** | User, location, department, licence status + score, software list, and hardware/purchase info (brand, model, serial, CPU, RAM, IP, warranty…) |
| **Check in / out** | Lend a device with a due-back date, see what's out and overdue, full history per device |
| **Edit / move** | Add, edit, or move devices between branches from the phone |
| **Print & export** | QR labels sized to the actual sticker stock (e.g. 70 × 20 mm), plus Excel and PNG exports |
| **Installable** | Adds to the home screen like a native app (PWA) |

<p align="center">
  <img src="screenshots/login.png" width="30%" alt="Login">
  <img src="screenshots/device-detail.png" width="30%" alt="Device detail">
  <img src="screenshots/check-in-out.png" width="30%" alt="Check in / out">
</p>

## Tech, and why

- **Vanilla HTML / CSS / JavaScript, one file, no build step.** For a tool this size I didn't want a framework or a toolchain to maintain — it's just a page that anyone can open and read. QR generation with [qrious](https://github.com/neocotic/qrious), scanning with [jsQR](https://github.com/cozmo/jsQR), Excel export with [SheetJS](https://sheetjs.com/).
- **Supabase (Postgres + Auth + RLS)** for the backend. It gave me a real database, logins and a security model without me standing up and securing a server. The access rules are plain SQL policies I can read and reason about.
- **Cloudflare Pages** for hosting — free, HTTPS out of the box, and it applies the security headers in `_headers` (CSP, HSTS, etc.).
- **A small Python backup script** on our NAS that dumps the database to plain CSV/SQL every night, so there's always a copy outside the platform.

## Repo layout

```
web/                 the web app (what gets deployed)
  index.html         the whole thing
  _headers           security headers (CSP etc.)
  manifest.json      PWA manifest
supabase/
  schema.sql         tables, views, and the row-level security policies
scripts/
  synology_backup.py nightly plain-text backup
docs/
  SETUP.md           deploy from scratch
  SECURITY.md        the access-control model + self-test
screenshots/
```

## Running it

Deploy `web/` to any static host, run `supabase/schema.sql` in the Supabase SQL editor, add yourself to `it_staff`, and open the page. Full steps in [docs/SETUP.md](docs/SETUP.md).

To look at it locally:
```bash
npx serve web
```
(The live camera scanner needs HTTPS or `localhost`; photo upload works anywhere.)

## What I'd add next

- Audit log of who changed what and when
- A read-only role for non-IT staff
- CSV import straight from the app instead of SQL
- Optional email reminders for overdue checked-out devices

---

Built and maintained by me as an internal tool. Sanitised here for sharing.
