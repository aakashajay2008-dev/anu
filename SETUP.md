# NET Literature Hub: Setup, Google APIs & Free Web Deployment

## 1. Run the Web App Locally
1. Copy `.env.example` to `.env.local` (never commit `.env.local`).
2. Install dependencies and start Vite:
   ```bash
   npm install
   npm run dev
   ```
3. Open `http://localhost:5173` (or press `F5` in VS Code using `.vscode/launch.json`).
   - Without `.env.local` credentials, the web app runs in **sample preview mode** using the schema's sample lesson and question.

## 2. Create the Free Supabase Project & Run Migrations
1. Sign up at [supabase.com](https://supabase.com) and create a project.
2. In **Project Settings → API**, copy the **Project URL** and **anon public** key into `.env.local` (`VITE_SUPABASE_URL` and `VITE_SUPABASE_ANON_KEY`).
   - Keep `SUPABASE_SERVICE_ROLE_KEY` out of the frontend and out of Git.
3. Run the migrations in order (Supabase Dashboard → SQL Editor, or via Supabase CLI `npx supabase link --project-ref <ref>` then `npx supabase db push`):
   1. `supabase/migrations/0001_schema.sql`
   2. `supabase/migrations/0002_security_rls.sql`
   3. `supabase/migrations/0003_functions_search_scoring.sql`
   4. `supabase/seed.sql` (placeholder exam rules + one clearly labelled SAMPLE lesson/question)

## 3. Create the First Admin (the only way roles are created)
1. Sign up once through the site (or Authentication → Users → Add user).
2. In the Supabase SQL Editor run:
   ```sql
   insert into user_roles (user_id, role)
   select id, 'admin' from auth.users where email = 'you@example.com';
   ```
3. Admins can add editors from the database/admin panel; nobody can self-promote.

## 4. Configure Google APIs (Gemini AI Tutor + Google Sign-In)

### A. Google Gemini API (AI Study Tutor)
1. Create a free API key in [Google AI Studio](https://aistudio.google.com/apikey).
2. Add `GEMINI_API_KEY=...` (no `VITE_` prefix!) to `.env.local`.
3. Requests go through `/api/gemini` (`vite.config.ts` dev middleware locally, `api/gemini.ts` serverless function on Vercel), so your key is never bundled into browser code.

### B. Google Sign-In (OAuth via Supabase Auth)
1. In [Google Cloud Console](https://console.cloud.google.com/apis/credentials), create an **OAuth 2.0 Client ID** (Web application).
2. Add your Supabase callback URL (`https://<YOUR-PROJECT-REF>.supabase.co/auth/v1/callback`) as an Authorized redirect URI.
3. In **Supabase Dashboard → Authentication → Providers → Google**, enable Google and paste your `Client ID` and `Client Secret`.
4. In **Authentication → URL Configuration**, add `http://localhost:5173` and your production Vercel URL.

## 5. Free Web Deployment (Vercel)
`vercel.json` and `api/gemini.ts` are pre-configured for Vercel's free Hobby tier:
1. Import the repository at [vercel.com/new](https://vercel.com/new) (or run `npx vercel`).
2. Add Environment Variables in Vercel Project Settings:
   - `VITE_SUPABASE_URL`
   - `VITE_SUPABASE_ANON_KEY`
   - `GEMINI_API_KEY`
   - `GEMINI_MODEL` (optional, defaults to `gemini-2.5-flash`)
3. Deploy — both the Vite frontend and `/api/gemini` serverless endpoint deploy automatically for free.

## 6. Antigravity MCP Servers
Install the recommended plugins directly from the Antigravity Marketplace cards shown in chat (or configure global servers in `~/.gemini/config/mcp_config.json`):
- **Supabase** (`antigravity-plugins-partners/plugin/supabase`) — database, migrations, and project management MCP.
- **Gemini API** (`antigravity-plugins-official/plugin/gemini-api`) — Gemini API CLI & workflow integration.
- **Vercel** (`antigravity-plugins-partners/plugin/vercel-plugin`) — Vercel deployment & project MCP.

## 7. Verify Database Security
Run `supabase/tests/smoke_test.sql` on a scratch database (not production). Each line states its expected value.

## Known Limits & Data Honesty
- **Official syllabus & PYQs** are not pre-seeded; import them from verified official UGC NET / NTA PDFs with source URLs and verification dates.
- **Confirmed marking rules:** `exam_settings` holds placeholders with `is_confirmed = false` until updated against the latest NTA bulletin.
- **`reveal_answer`** works for any published question in untimed practice; timed attempts score server-side via `submit_attempt()`.
