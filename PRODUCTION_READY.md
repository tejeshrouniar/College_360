# PRODUCTION_READY.md — College 360 Production Readiness Checklist

Complete audit of the **108-point checklist** + **Launch Day 4-step Load Test** from the attached screenshots, mapped accurately to what is currently implemented in **College 360** (Flutter + Supabase).

**Status legend:**
- **✅ Done** — Implemented in this repository or live in Supabase.
- **🟡 Partial / Next** — Foundation exists; app-level enhancement queued for next sprint.
- **☁️ Infra / Cloud** — Configured in Supabase Dashboard, Cloudflare/CDN, or CI/CD (not client Dart code).

---

## Launch Day Workflow (Load Test Loop)

From the launch checklist (`@buildbya.ditya`):
1. **Run a 1,000-user load test** (`k6` / Artillery against Supabase REST & RPC endpoints on a staging project).
2. **Identify what breaks first — with numbers** (p95 latency, error rate, connection pool saturation).
3. **Fix only that bottleneck** (index, query projection, RPC, or pooler setting).
4. **Re-run the load test** to confirm the fix before launch.

---

## 1. FAST

| # | Item | Status | College 360 Notes |
| --- | --- | --- | --- |
| 1 | Add Redis caching to my app | ☁️ Infra | Not needed client-side yet; use Supabase HTTP caching / CDN / Edge cache first; add Upstash Redis if Edge Functions bottleneck. |
| 2 | Debounce the search box | 🟡 Partial | Quick Jump (`Ctrl+K`) filters in-memory immediately; add debounce on remote Supabase search queries when added. |
| 3 | Lazy-load the images | 🟡 Partial | Low-data mode already supported; use `cacheWidth`/`cacheHeight` and lazy `ListView.builder` for future image feeds. |
| 4 | Convert photos to WebP | 🟡 Partial | Enforce WebP conversion in Supabase Storage upload pipeline when avatar/banner uploads go live. |
| 5 | Paginate the API results | 🟡 Partial | Add `.range(from, to)` pagination once campus roster/notices exceed ~100 rows. |
| 6 | Fix the N+1 queries | ✅ Done | Screens fetch related entities with PostgREST joins (`courses(code, name)`, `profiles(full_name)`). |
| 7 | Enable Brotli compression | ☁️ Infra | Handled automatically by CDN / web host (Cloudflare, Vercel, Netlify, Firebase Hosting). |
| 8 | Add browser caching to my app | ☁️ Infra | Configure `Cache-Control` headers for Flutter Web static assets on host. |
| 9 | Run API calls in parallel | ✅ Done | `Future.wait(...)` used in `CampusLiveStore.refreshAll()` and `AdminConsoleScreen._load()`. |
| 10 | Add virtual scrolling to lists | ✅ Done | Flutter `ListView.builder` / `GridView.builder` used for dynamic lists/grids. |
| 11 | Prevent duplicate API requests | 🟡 Partial | `CampusLiveStore.ensureStarted()` is idempotent; add in-flight request deduplication for high-frequency endpoints later. |
| 12 | Put my app on a CDN | ☁️ Infra | Deploy `build/web` behind Cloudflare / Vercel / Netlify CDN. |
| 13 | Add database indexes | ✅ Done | Indexes created across `0001_college_360_schema.sql` and `0003_class_scoping_roster_and_exams.sql`. |
| 14 | Split my code by page | 🟡 Partial | Use Dart `deferred as` imports for rarely used Admin/Web screens if web bundle size grows. |
| 15 | Add connection pooling | ☁️ Infra | Enable Supabase **Supavisor** transaction pooler for Edge Functions / backend workers. |

---

## 2. LOOKS GOOD & UX

| # | Item | Status | College 360 Notes |
| --- | --- | --- | --- |
| 1 | Add skeleton loaders | ✅ Done | `CollegeSkeletonBox` used on Home, Timetable, Exams, and Admin screens. |
| 2 | Add optimistic UI | ✅ Done | `CampusLiveStore` updates assignments, quizzes, notices & exam forms immediately before remote sync completes. |
| 3 | Prevent layout shifts | ✅ Done | Fixed skeleton heights, bounded containers, and single-line buttons (`CollegeOneLineButton`). |
| 4 | Make layouts responsive | ✅ Done | Automated widget tests verify core screens cleanly down to **320px width**. |
| 5 | Create proper empty states | ✅ Done | Clear empty-state cards on Timetable, Notices, Assignments, Quizzes, and Exam Queue. |
| 6 | Add smooth page transitions | ✅ Done | Material 3 routes + `AnimatedSwitcher` using `AppMotion`. |
| 7 | Add error states with retry | ✅ Done | `RefreshIndicator` pull-to-refresh + global `ErrorWidget.builder` fallback in `lib/main.dart`. |
| 8 | Add feedback on button clicks | ✅ Done | `InkWell` ripples + `SnackBar` confirmation messages + loading states (`_saving`, `_submitting`, `_syncing`). |
| 9 | Use shared design tokens | ✅ Done | Burgundy Material 3 `AppTheme`, `CollegeColors`, `AppSpacing`, and `AppMotion`. |
| 10 | Improve the colour contrast | ✅ Done | Dedicated light & dark `CollegeColors` tokens with accessible foreground/background pairs. |
| 11 | Add keyboard navigation | ✅ Done | `CallbackShortcuts` (`Ctrl+K` / `Cmd+K`) + standard Material focus traversal. |
| 12 | Respect reduced motion | ✅ Done | `AppMotion.durationOf(context, ...)` checks `MediaQuery.maybeDisableAnimationsOf(context)`. |
| 13 | Keep the scroll position | 🟡 Partial | Add `PageStorageKey` on tabbed `ListView`s where long lists are expected. |
| 14 | Add a dark mode | ✅ Done | Auto / Light / Dark switcher in Settings, persisted via `AppPreferences`. |
| 15 | Add toast messages | ✅ Done | Consistent `ScaffoldMessenger.showSnackBar(...)` notifications throughout. |
| 16 | Show clear form errors | ✅ Done | Validation checks on Exam Form, Assignments, Notices, Login, and Admin dialogs. |
| 17 | Add an undo button | 🟡 Partial | Add `SnackBarAction(label: 'Undo')` for destructive module toggles / deletes. |

---

## 3. SECURE

| # | Item | Status | College 360 Notes |
| --- | --- | --- | --- |
| 1 | Hash passwords with Argon2id | ☁️ Infra | Managed by Supabase Auth (bcrypt by default; managed server-side). |
| 2 | Keep API keys on the server | ✅ Done | Only public `SUPABASE_URL` & `SUPABASE_ANON_KEY` are in client config; privileged actions belong in Edge Functions. |
| 3 | Implement RBAC | ✅ Done | Server-side `roles` + `user_roles` + `has_role()` / `has_any_role()` + strict faculty class/course scoping. |
| 4 | Prevent SQL injection | ✅ Done | PostgREST parameterized queries + strongly typed SQL RPCs (`submit_exam_form`, `verify_exam_form`). |
| 5 | Add rate limiting | ☁️ Infra | Configure in Supabase Auth settings & Cloudflare WAF / Edge Functions. |
| 6 | Configure secure cookies | ☁️ Infra | Supabase PKCE auth flow; for custom web proxy cookies set `HttpOnly; Secure; SameSite=Lax`. |
| 7 | Add CSRF protection | ✅ Done | Stateless bearer token / PKCE flow avoids classic cookie-CSRF. |
| 8 | Set up CSP headers | ☁️ Infra | Configure `Content-Security-Policy` headers on Flutter Web hosting provider. |
| 9 | Validate inputs on the server | ✅ Done | `CHECK` constraints, `NOT NULL`, `UNIQUE`, and server-side RPC validation on all tables. |
| 10 | Rotate refresh tokens | ✅ Done | Enabled by Supabase Auth refresh-token rotation by default. |
| 11 | Check upload type and size | 🟡 Partial | Enforce MIME/size limits in Supabase Storage bucket policies when uploads are enabled. |
| 12 | Make reset links work once | ✅ Done | Supabase Auth one-time recovery links. |
| 13 | Force HTTPS everywhere | ✅ Done | `parseSafeExternalUrl()` enforces HTTPS-only external links; enable HTTPS-only on web host. |
| 14 | Add two-factor login | ☁️ Infra | Supabase Auth supports TOTP MFA; enable & add MFA enrollment UI in Settings when needed. |
| 15 | Turn on row level security | ✅ Done | **RLS enabled on all 35 tables** in `public` (verified live in Supabase). |
| 16 | Verify webhook signatures | ☁️ Infra | Required in payment/webhook Edge Functions before going live with online fee payments. |
| 17 | Keep dependencies updated | 🟡 Partial | Run `flutter pub outdated` & Dependabot regularly before releases. |
| 18 | Add a firewall (WAF) | ☁️ Infra | Put web app / API domain behind Cloudflare WAF. |
| 19 | Add DDoS protection | ☁️ Infra | Handled at Cloudflare / hosting edge. |
| 20 | Block SSRF in link requests | ✅ Done | `lib/core/security/safe_url.dart` blocks non-HTTPS, `localhost`, `.local`, `.internal`, RFC1918 private IPs & `169.254.169.254`. |
| 21 | Encrypt sensitive data fields | ☁️ Infra | TLS in transit + AES-256 at rest in Supabase; add pgcrypto column encryption if storing sensitive PII/IDs. |
| 22 | Use mTLS between services | ☁️ Infra | Relevant only if adding internal microservices. |
| 23 | Use signed URLs that expire | ✅ Done | `SupabaseService.createSignedUrl(..., expiresInSeconds: 3600)` helper implemented. |
| 24 | Give every login error one text | ✅ Done | Generic anti-enumeration auth error messages in `SupabaseAuthService`. |
| 25 | Show all logged-in devices | 🟡 Partial | Add active-session management screen once Supabase Pro/session API is wired. |
| 26 | Put an access gateway on admin | ✅ Done | Admin routes gated by `is_admin()` RLS + `userRole == 'admin'` UI gating; add IP/SSO gateway for enterprise rollout. |
| 27 | Restrict outgoing traffic | ☁️ Infra | Apply egress allowlists on Edge Functions / backend containers as needed. |
| 28 | Keep a tamper-proof audit log | ✅ Done | `0004_audit_immutability_and_health.sql` adds `trg_audit_logs_immutable` blocking `UPDATE`/`DELETE` on `public.audit_logs`. |

---

## 4. SCALABLE

| # | Item | Status | College 360 Notes |
| --- | --- | --- | --- |
| 1 | Implement horizontal scaling | ☁️ Infra | Serverless Supabase / Edge Functions / static CDN scale horizontally. |
| 2 | Move heavy work to a job queue | ☁️ Infra | Use `pgmq` / Supabase Cron / Edge Functions for bulk emails & CSV jobs at large scale. |
| 3 | Keep servers stateless | ✅ Done | Flutter client & Supabase Edge Functions are stateless. |
| 4 | Add load balancing | ☁️ Infra | Managed by Supabase / CDN edge. |
| 5 | Implement circuit breakers | 🟡 Partial | Add retry/circuit-breaker wrapper for third-party payment/AI Edge Functions. |
| 6 | Use idempotency keys | 🟡 Partial | Use `UNIQUE` constraints (`onConflict`) on attendance, exam forms & payments; pass idempotency keys to payment gateway. |
| 7 | Add autoscaling | ☁️ Infra | Configure compute tier / autoscaling in Supabase / hosting provider. |
| 8 | Add database read replicas | ☁️ Infra | Available on Supabase Pro for multi-campus / high read traffic. |
| 9 | Retry with exponential backoff | 🟡 Partial | Add exponential backoff helper for non-idempotent-safe GET retries. |
| 10 | Store files in object storage | ✅ Done | Centralized `CollegeBuckets` constants for Supabase Storage (`avatars`, `study-materials`, `assignments`, `receipts`, `notices`). |
| 11 | Partition the big tables | ☁️ Infra | Partition `attendance_records` & `audit_logs` by academic year when crossing millions of rows. |
| 12 | Add backpressure | ☁️ Infra | Enforce queue concurrency limits on bulk notification/email workers. |

---

## 5. RELIABLE

| # | Item | Status | College 360 Notes |
| --- | --- | --- | --- |
| 1 | Add automated backups | ☁️ Infra | Enable daily backups & PITR in Supabase project settings. |
| 2 | Implement structured logging | 🟡 Partial | Move `debugPrint` calls to structured logger (with PII scrubbing) before prod release. |
| 3 | Add OpenTelemetry tracing | ☁️ Infra | Connect Edge Functions / backend services to OTEL collector when deployed. |
| 4 | Set API timeouts | ✅ Done | `SupabaseService.initialize()` uses `.timeout(const Duration(seconds: 10))`. |
| 5 | Add integration tests | ✅ Done | Unit + widget tests in `test/college_360_*.dart` (28+ passing). Add E2E against staging Supabase before launch. |
| 6 | Implement automated rollbacks | ☁️ Infra | Use CI/CD deployment rollbacks & reversible SQL migrations. |
| 7 | Monitor p95 API latency | ☁️ Infra | Monitor via Supabase Reports / Sentry Performance / Grafana. |
| 8 | Add graceful shutdown | ☁️ Infra | Handled by Supabase/Edge runtime; Flutter disposes streams & Realtime channels cleanly. |
| 9 | Add React error boundaries | ✅ Done | Flutter equivalent added: `FlutterError.onError` + custom `ErrorWidget.builder` in `lib/main.dart`. |
| 10 | Add a dead-letter queue | ☁️ Infra | Configure DLQ when background email/notification workers are introduced. |
| 11 | Add uptime alerts | ☁️ Infra | Point UptimeRobot / BetterStack at `app_health_check()` RPC. |
| 12 | Version database migrations | ✅ Done | Numbered migrations `0001` → `0004` tracked & applied in Supabase. |
| 13 | Load test my app | ☁️ Infra | Run 1,000-user staging load test before launch (see Launch Day Workflow above). |
| 14 | Add error tracking | ☁️ Infra | Wire Sentry (`sentry_flutter`) or Crashlytics DSN at release build time. |
| 15 | Add feature flags | ✅ Done | Live `public.feature_flags` table + Admin Console toggle UI. |
| 16 | Add health checks | ✅ Done | `public.app_health_check()` RPC live in Supabase (returns `status`, `service`, `schema_version`, `timestamp`). |
| 17 | Set up a staging site | ☁️ Infra | Create a separate Supabase branch/project for staging + separate `.env.staging.json`. |
| 18 | Run my app in many regions | ☁️ Infra | Enable multi-region CDN / Supabase read replicas only if campus/users span regions. |
| 19 | Set a limit for each customer | ☁️ Infra | Enforce per-user/org quotas at API gateway / Edge Function layer. |
| 20 | Prevent cache stampedes | ☁️ Infra | Add jitter/locking if server-side shared cache is added. |
| 21 | Give background jobs a priority | ☁️ Infra | Split critical (OTP/receipts) vs low-priority (newsletters) queues. |
| 22 | Add event streaming | ✅ Done | Supabase Realtime (`supabase_realtime`) enabled on `assignments`, `quizzes`, `attendance_records`, `support_tickets`, `classes`, `faculty_assignments`, `exam_forms`. |
| 23 | Archive old data automatically | ☁️ Infra | Add scheduled `pg_cron` job to archive multi-year `attendance_records` / `notifications`. |
| 24 | Add service discovery | ☁️ Infra | Not needed for a single Supabase backend. |
| 25 | Give each job its own pool | ☁️ Infra | Applies when separate background worker services are added. |
| 26 | Use materialized views | 🟡 Partial | Convert heavy campus analytics dashboards to materialized views if queries slow down under load. |

---

## 6. PREMIUM UI

| # | Item | Status | College 360 Notes |
| --- | --- | --- | --- |
| 1 | Add a Ctrl+K command palette | ✅ Done | Added **Quick Jump (`Ctrl+K` / `Cmd+K`)** shortcut + search icon in `CollegeHomeScreen`. |
| 2 | Add an onboarding tour | 🟡 Partial | Queue a short first-run walkthrough for Student / Faculty / Admin roles. |
| 3 | Hide the advanced options | ✅ Done | Admin flags, roles, module config & roster tools live cleanly inside **Admin Console**. |
| 4 | Autosave and restore drafts | 🟡 Partial | Persist exam form & support ticket drafts locally via `SharedPreferences`. |
| 5 | Break long forms into steps | 🟡 Partial | Consider a `Stepper` for the Examination Form if more university fields are added. |
| 6 | Add filters to search | ✅ Done | Category/status filter chips on Notices and Assignments screens. |
| 7 | Add deep links to every screen | 🟡 Partial | Add `go_router` + App Links / Universal Links for push notification deep links. |
| 8 | Add tooltips to the buttons | ✅ Done | Tooltips set on AppBar icon buttons (`Quick jump (Ctrl+K)`, `Settings`, `Open QR session`). |
| 9 | Add bulk actions | ✅ Done | Bulk CSV roster import & bulk user sync in **Admin → Classes & Assignments → Roster**. |
| 10 | Show dates and money by country | 🟡 Partial | Uses ₹ INR & readable `DD Mon YYYY` format; wire `intl` locale formatting for multi-country campuses. |

---

## Live Supabase Verification Summary (2026-12-27)

- **Applied migrations:** `0001_college_360_schema`, `0002_tighten_function_grants`, `0003_class_scoping_roster_and_exams`, `0004_audit_immutability_and_health`.
- **Tables live:** **35** in `public`, **RLS enabled on every table**.
- **Security checks:** `audit_logs` is append-only (`trg_audit_logs_immutable`), `anon` revoked from privileged RPCs, external dynamic links validated with `parseSafeExternalUrl()`.
