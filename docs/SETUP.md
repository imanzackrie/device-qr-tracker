# Setup

How to run it from scratch. About 30 minutes the first time.

## 1. Database (Supabase)
1. Create a free project at supabase.com.
2. In **SQL Editor**, run [`../supabase/schema.sql`](../supabase/schema.sql). That creates the branch tables, the check-in/out log, the views and the row-level security policies.
3. Load your devices into the branch tables (I imported ours from an Excel inventory, one sheet per branch).
4. **Authentication → Providers:** turn **off** public sign-ups, turn **on** leaked-password protection.
5. Add yourself as staff: create a user under **Authentication → Users**, then add the same email to the `it_staff` table.

## 2. Point the app at your project
In `web/index.html`, set:
```js
const SUPABASE_URL = "https://YOUR-PROJECT.supabase.co";
const SUPABASE_KEY = "YOUR-SUPABASE-ANON-KEY"; // the public anon key
```
The anon key is safe to expose — security is enforced by the RLS policies, not by hiding the key.

## 3. Deploy
Upload the `web/` folder to any static host (I use Cloudflare Pages — free, HTTPS, and it honours the `_headers` file for security headers). Then set the deployed URL as the **Site URL** in Supabase Auth.

## 4. Backups (optional)
`scripts/synology_backup.py` pulls the whole database to plain-text CSV/SQL/JSON on a schedule, so there's always an off-platform copy. Standard-library Python only. Put the **secret** key in the script (never in the web app) and schedule it.
