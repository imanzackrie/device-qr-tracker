# Security model

The web page is public and trusted with nothing — all access control lives in the database.

- The page ships with the Supabase **anon (publishable) key**, which is public by design.
- Every table has **Row Level Security** on. The policy returns rows only for a signed-in user whose email is in the `it_staff` table.
- `it_staff` itself has RLS on with **no policies**, so it's only editable from the dashboard.
- The views use `security_invoker`, so they respect the same policies instead of bypassing them.

Result: without a valid login that's on the staff list, the API returns nothing — even with the key and the URL.

| Key | Where | Public? |
|-----|-------|---------|
| anon / publishable | in the web page | yes — protected by RLS |
| service_role / secret | backup script only | **never** in the front end |

**Self-test (signed out, in the browser console):**
```js
fetch("https://YOUR-PROJECT.supabase.co/rest/v1/all_devices?select=*",
  { headers: { apikey: "YOUR-ANON-KEY" } }).then(r=>r.json()).then(console.log)
```
Expected: `[]` or a permission error. If it returns rows, the policies aren't applied.
