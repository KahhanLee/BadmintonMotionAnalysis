# Supabase setup (dev)

Steps to create the ShuttleSense Supabase project and the role test accounts. The app code that uses it comes in phase S5; until then the app uses fake sign-in with the same accounts (plan §0.6).

## 1. Create the project
1. [supabase.com](https://supabase.com) → **New project**.
2. Name: `shuttlesense-dev`. Region: **Southeast Asia (Singapore)** (closest to Malaysia).
3. Save the database password in your password manager. The app never needs it.

## 2. Auth settings
**Authentication → Sign In / Providers → Email**:
- Email provider: **on**.
- **Confirm email: off** for development, so new sign-ups can log in straight away. Turn it back on before release.
- **Minimum password length: 8**, to match the app's sign-up rule (Supabase defaults to 6). This applies to new sign-ups and password changes only; existing accounts with shorter passwords can still sign in, and the app's sign-in form doesn't enforce a length for that reason.

Google sign-in is set up later (S5); it needs a Google Cloud OAuth client.

## 3. Create the tables
**SQL Editor → New query**. Run every file in [`supabase/migrations/`](../supabase/migrations/) **in filename order**, each as its own query:
1. `20261208000000_profiles.sql`: creates `public.profiles` with row-level security (each user sees only their own row) and a trigger that creates the profile on sign-up.
2. `20261208000100_profiles_grants.sql`: gives signed-in users read access and lets them update only the editable fields. New Supabase projects don't grant API access to tables created in SQL, so without this every read fails with `permission denied for table profiles`.
3. `20261208000200_profiles_hardening.sql`: caps the name length, stops the trigger functions being called through the API, and marks `skill_level` as a UI preference that must never be used for access control.

## 4. Create the test accounts
**Authentication → Users → Add user → Create new user**, tick **Auto Confirm User**. Create these 5, all with the **same test password** of your choice:

| Role | Name | Email | Hand | Height |
|---|---|---|---|---|
| Beginner | Maya Lim | `maya.beginner@example.com` | R | 160 |
| Club | Marcus Tan | `marcus.club@example.com` | R | 178 |
| Club | Wei Ming Lim | `weiming.club@example.com` | R | 173 |
| Club (left-handed) | Aisyah Liyana | `aisyah.club@example.com` | L | 165 |
| Coach | Coach Kenji | `kenji.coach@example.com` | R | 175 |

Why these: one account per tab bar (beginner / club / coach), plus a second club player for the doubles partner and leaderboard later, and a left-handed player to test the mirroring logic.

Then **SQL Editor**: paste and run [`supabase/seed/test_accounts.sql`](../supabase/seed/test_accounts.sql). It sets each profile's name, role, hand and height. The final `select` should list 5 rows.

> `example.com` can't receive email, so these accounts can't test **Reset Password**. For that, sign up once in the app with your own email.

## 5. Keep the secrets out of git
Create **`supabase/.env`** (already gitignored):
```
TEST_ACCOUNT_PASSWORD=the-password-you-chose
```

Create **`app/env.json`** (already gitignored) from [`app/env.example.json`](../app/env.example.json):
```json
{
  "SUPABASE_URL": "https://<project-ref>.supabase.co",
  "SUPABASE_ANON_KEY": "<publishable / anon key>"
}
```
Both values are under **Project Settings → API Keys** (the URL is under **Data API**). Use the base URL only, without `/rest/v1` at the end. Use the **publishable** key (`sb_publishable_…`) or the legacy **anon** key.

> ⚠️ **Never** put the **secret** / **service_role** key in the app, in `env.json` or in chat. It bypasses row-level security and gives full access to the database.

The app reads `env.json` with `flutter run -d chrome --dart-define-from-file=env.json`.

## 6. What to send back
Tell Claude that steps 1–5 are done. Claude reads `app/env.json` and `supabase/.env` locally; you don't need to paste keys or passwords into the chat.
