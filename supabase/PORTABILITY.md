# Moving / Transferring College 360 to Another Supabase Account

College 360 is intentionally designed with **zero hardcoding and zero lock-in** so transferring from one Supabase account/project to another takes ~5 minutes.

---

## Why It's Easy to Switch

1. **All config lives in `--dart-define` env vars** (`lib/core/config/supabase_config.dart`). No URLs or keys are hardcoded in Dart screens.
2. **All tables, RLS policies, RPCs, storage buckets, and Realtime setup live in SQL** (`supabase/migrations/0001_college_360_schema.sql`).
3. **Default roles, modules, settings, and flags live in `supabase/seed.sql`** (idempotent — safe to run repeatedly).
4. **Standard PostgreSQL only** — no proprietary backend logic trapped inside the dashboard UI.

---

## Option A: Fresh New Supabase Account (Schema Only)

1. Create a new project in the new Supabase account.
2. Open **SQL Editor** → paste and run [`migrations/0001_college_360_schema.sql`](migrations/0001_college_360_schema.sql).
3. Run [`seed.sql`](seed.sql).
4. Enable **Email** and **Google** providers under **Authentication → Providers**.
5. Add your redirect URL: `com.justy.college360://login-callback`.
6. Build/run Flutter with the new project's URL & Anon Key:
   ```sh
   flutter run \
     --dart-define=SUPABASE_URL=https://NEW_PROJECT.supabase.co \
     --dart-define=SUPABASE_ANON_KEY=NEW_ANON_KEY \
     --dart-define=GOOGLE_WEB_CLIENT_ID=YOUR_GOOGLE_WEB_CLIENT_ID
   ```

---

## Option B: Transfer Existing Data (Full Migration)

1. Export the old database (using the old project's DB connection string from **Project Settings → Database**):
   ```sh
   pg_dump "$OLD_DB_URL" --schema=public --data-only --column-inserts -f college360_data.sql
   ```
2. On the **new** Supabase project, run `0001_college_360_schema.sql` first.
3. Import your data:
   ```sh
   psql "$NEW_DB_URL" -f college360_data.sql
   ```
4. For **Storage files**, download buckets via the Supabase Dashboard / CLI and re-upload to matching bucket names (`avatars`, `study-materials`, `assignments`, `receipts`, `notices`).
5. Update your **Google Cloud OAuth** redirect URI to:
   `https://NEW_PROJECT.supabase.co/auth/v1/callback`
6. Run the app with the new `--dart-define` values (and update your CI/CD secrets).

---

## Promoting Yourself to Admin

After signing in once with your email or Google account, run this in the **SQL Editor**:

```sql
insert into public.user_roles (user_id, role_key)
select id, 'admin' from public.profiles
where email = 'YOUR_EMAIL@example.com'
on conflict (user_id, role_key) do nothing;
```
