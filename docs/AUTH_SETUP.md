# Supabase sign-in setup

College 360 uses Supabase Auth for Email/Password and Google OAuth. Phone OTP and Firebase Auth are not used. Without Supabase credentials, the app starts in offline preview mode.

## Configure the app

Pass the Supabase project URL and public anon/publishable key at build time:

```sh
flutter run \
  --dart-define=SUPABASE_URL=https://YOUR_PROJECT.supabase.co \
  --dart-define=SUPABASE_ANON_KEY=YOUR_PUBLIC_ANON_KEY
```

Do not put a Supabase `service_role` key in the app. For a non-default OAuth callback, set `SUPABASE_REDIRECT_URL` to the registered redirect URI.

## Configure Supabase Auth

1. In the Supabase Dashboard, enable Email auth and configure email confirmation/password-reset settings for the project.
2. For Google sign-in, enable the Google provider and add its OAuth client credentials in Supabase. Register the app callback URI in the Supabase redirect allow-list.
3. Apply the schema and Row Level Security policies from [ARCHITECTURE.md](../ARCHITECTURE.md). Roles are resolved from `public.user_roles`; never let the client assign or elevate its own role.
4. Add production and local app/web callback URLs to the Supabase redirect allow-list, then test sign-in and password-reset flows on each target platform.

The app keeps offline preview available when Supabase is not configured or unreachable. Access to protected data must still be enforced by Supabase RLS, not by hiding UI elements.
