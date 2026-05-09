# Veil Mobile

## Required Runtime Config

The app requires Supabase credentials at runtime.

If these values are missing, auth calls fail with errors such as:

`Invalid argument(s): No host specified in URI /auth/v1/signup?`

Provide both values via `--dart-define`:

- `SUPABASE_URL`
- `SUPABASE_ANON_KEY`
- `SUPABASE_EMAIL_REDIRECT_TO` (for email confirmation callback)

Set this in Supabase dashboard as well:

1. Open `Authentication -> URL Configuration`.
2. Add `veil://login-callback` to **Redirect URLs**.
3. Remove `localhost:3000` redirect if you are not using a local web app.

## Run

```bash
flutter run \
	--dart-define=SUPABASE_URL=https://<project-ref>.supabase.co \
	--dart-define=SUPABASE_ANON_KEY=<your-anon-key> \
	--dart-define=SUPABASE_EMAIL_REDIRECT_TO=veil://login-callback
```

## Build APK

```bash
flutter build apk \
	--dart-define=SUPABASE_URL=https://<project-ref>.supabase.co \
	--dart-define=SUPABASE_ANON_KEY=<your-anon-key> \
	--dart-define=SUPABASE_EMAIL_REDIRECT_TO=veil://login-callback
```

## Optional: Use .env file for defines

Create a local `.env` file and run:

```bash
flutter run --dart-define-from-file=.env
```

`.env` example:

```env
SUPABASE_URL=https://<project-ref>.supabase.co
SUPABASE_ANON_KEY=<your-anon-key>
SUPABASE_EMAIL_REDIRECT_TO=veil://login-callback
```
