# HolyMeds

Medication administration record (MAR) portal for **Holy Residential Group Home**.

A production-grade PWA that runs on any modern browser and installs as a native-feeling app on Android and iOS home screens.

---

## What's inside

- **Express + Vite + React + Tailwind + shadcn/ui + Drizzle + SQLite** (single-port fullstack template).
- **Custom session auth** — no email magic links, no third-party auth. Email + one-time codes + 30-day device trust cookies.
- **PWA** — installable, offline shell, network-first API, cache-first static.
- **Role-based access**: Director / GM / Manager / DSP — enforced server-side, mirrored in the UI.
- **Audit log** — every login attempt, code generation, MAR entry, and incident change is recorded with user + IP + timestamp.
- **Mobile-first UI** — bottom nav on phones, sidebar on desktop, dark mode auto-syncs to system preference.

## Quick start (development)

```bash
npm install
npm run dev
# open http://localhost:5000
```

## Build & run (production)

```bash
npm run build
NODE_ENV=production node dist/index.cjs
# Listens on port 5000 by default; override with PORT=8080
```

---

## First-boot: claim the Director account

On first start, the database is empty. The server creates a one-time Director invitation for `estifanos1617@gmail.com` and prints the code to:

1. The server log (a clearly-boxed banner — search for "HOLYMEDS — FIRST RUN").
2. The file `/tmp/holymeds-setup-code.txt` (mode 0600).

The code looks like `XXXX-XXXX` (8 base32 chars with a hyphen).

To claim the account:

1. Open the deployed URL.
2. The login page detects the empty database and shows a **"First-run setup"** prompt instead of the usual email field.
3. Paste the code from the log file and click **Claim Director account**.
4. You're signed in. The current device is automatically marked as a trusted device for 30 days.

If you lose the code, restart the server while the `users` table is empty and a fresh code will be generated. Once the Director account exists, this flow is disabled.

---

## Adding new staff

Only **Director** or **General Manager** can invite users.

1. Sign in.
2. Open **Staff & Invites** in the sidebar (mobile: tap **More**).
3. Click **Invite user**, fill in name, email, and role.
4. The server generates an 8-char one-time code (e.g. `K7M2-P9XR`) that:
   - Is bound to that email + role.
   - Expires in **72 hours**.
   - Can be used **once**.
5. Copy the code from the modal and share it with the staff member via your usual side channel (phone, in person, etc).
6. They go to the login page, enter their email, then enter the code. On success their browser/phone is trusted for 30 days — they'll log in with just their email after that.
7. Pending invitations are visible in the same page and can be **revoked** if needed.

To add a new device for an existing user, repeat the invitation flow — codes are how you bootstrap any new device.

---

## Authentication model — why no passwords?

This portal is used by group-home staff on shared and personal phones, often without reliable email. Passwords are weak and the team explicitly didn't want magic links. So:

- **Identity** = email address (assigned by Director/GM).
- **Authorization to use a new device** = one-time code from an admin (high-friction by design — adding a device requires real-world coordination).
- **Daily login on a known device** = email only (low-friction; the device cookie does the work).

The device-trust cookie is opaque random bytes, sha256-hashed before storage. A signed JWT (HS256, secret in the SQLite `settings` table) carries the session itself. Both cookies are `httpOnly`, `sameSite=lax`, and `secure` in production.

---

## Role permissions

| Capability                       | Director | GM | Manager | DSP |
| -------------------------------- | :------: | :-: | :-----: | :-: |
| Manage users & invitations       |    ✓     | ✓ |    –    |  – |
| View audit log                   |    ✓     | – |    –    |  – |
| Create/edit clients              |    ✓     | ✓ |    ✓    |  – |
| View clients                     |    ✓     | ✓ |    ✓    | ✓ (assigned only) |
| Create/edit medications          |    ✓     | ✓ |    ✓    |  – |
| Record MAR administration        |    ✓     | ✓ |    ✓    |  ✓ |
| Edit / delete past MAR entries   |    ✓     | ✓ |    –    |  – |
| Create incident reports          |    ✓     | ✓ |    ✓    |  ✓ |
| Mark incidents reviewed          |    ✓     | ✓ |    ✓    |  – |
| Delete incidents                 |    ✓     | – |    –    |  – |

Enforced both in the UI (hide/disable controls) and on the backend (returns 403). The backend is the source of truth.

---

## Installing on a phone

- **Android** (Chrome / Edge): an **Install** button appears on the login screen. You can also use Chrome's three-dot menu → **Install app**.
- **iOS / iPadOS** (Safari): tap **Share** → **Add to Home Screen**. Hint shown on the login page.

After install, the app launches in standalone mode (no browser chrome), supports offline shell caching, and shows a dark slate status-bar.

---

## Data & storage

- SQLite at `./data.db` (WAL mode).
- Tables auto-created at server boot.
- JWT secret is generated with `crypto.randomBytes(64)` on first boot and stored in `settings.jwt_secret`.

To reset everything during testing: stop the server, delete `data.db`, restart. A fresh bootstrap code will be issued.

---

## All times shown in America/Los_Angeles (Portland, OR).
