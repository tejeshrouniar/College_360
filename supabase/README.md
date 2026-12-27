# College 360 — Supabase Backend Setup

Everything for Supabase is ready to paste or push directly:

| File | Purpose |
| --- | --- |
| `migrations/0001_college_360_schema.sql` | All 29 tables, triggers, indexes, RPCs, RLS policies, storage buckets, and Realtime setup. |
| `seed.sql` | Default roles, dynamic modules (`app_modules` + role access), settings, feature flags, starter departments & bus routes. |
| `functions/admin-actions/index.ts` | Edge Function scaffold for privileged admin actions (assigning roles, sending bulk notices, etc.). |
| `PORTABILITY.md` | 5-minute guide to transfer/migrate to a different Supabase account. |

## Quick Setup (Dashboard — No CLI Needed)

1. Open your Supabase project → **SQL Editor → New Query**.
2. Paste `supabase/migrations/0001_college_360_schema.sql` and click **Run**.
3. Paste `supabase/seed.sql` and click **Run**.
4. Go to **Authentication → Providers** and enable **Email** + **Google**.
5. Under **Authentication → URL Configuration**, add:
   - `com.justy.college360://login-callback`
6. Run Flutter:
   ```sh
   flutter run \
     --dart-define=SUPABASE_URL=https://YOUR_PROJECT.supabase.co \
     --dart-define=SUPABASE_ANON_KEY=YOUR_ANON_KEY
   ```

## Adding or Removing Features Easily

- **Toggle or add a module live (no app release):** Use **Admin → Module Manager** in the app or update `public.app_modules`.
- **Add/remove a role:** Insert/delete a row in `public.roles` and grant access in `public.module_role_access`.
- **Flip a feature flag:** Update `public.feature_flags`.
