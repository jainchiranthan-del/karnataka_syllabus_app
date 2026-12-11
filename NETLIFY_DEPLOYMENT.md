# Deploy KAEdu to Netlify

The Git repository root is the Flutter application root. Netlify reads
`netlify.toml`, installs the pinned Flutter SDK, and publishes `build/web`.
The Netlify build opts production web requests into the site's origin;
Netlify proxies `/api/*` to the public Render backend URL configured in
`netlify.toml`. It passes `KAEdu_BACKEND_URL` and the Netlify-proxy flag
through Flutter's `--dart-define`. No API keys or database credentials belong
in the frontend.

## Before connecting Netlify

1. Commit and push the deployment files to the GitHub branch you plan to
   publish. No repository changes are made by this guide.
2. Confirm that the backend is available at
   `https://kaedu-backend-fresh.onrender.com/health`.
3. Keep provider API keys, database URLs, and other secrets on the backend
   (for example, in Render's environment settings). Never add them to
   Netlify's frontend build variables or Flutter source.

## Connect the GitHub repository

1. Sign in to Netlify and choose **Add new site** > **Import an existing
   project**.
2. Choose **GitHub**, authorize Netlify if asked, then select
   `jainchiranthan-del/karnataka_syllabus_app` and the branch to deploy.
3. Leave the base directory at the repository root. Let Netlify use the
   checked-in `netlify.toml` settings:
   - Build command: `bash netlify/build.sh`
   - Publish directory: `build/web`
4. In the site's environment-variable settings, add or confirm:
   - `KAEdu_BACKEND_URL` = `https://kaedu-backend-fresh.onrender.com`
   - `FLUTTER_VERSION` = `3.32.5` (already set in `netlify.toml`; only change
     this when intentionally upgrading and testing the Flutter SDK)
5. Start the deploy. The build runs Flutter in release mode, includes the
   declared textbook PDF assets, and uses the Netlify SPA rewrite for routes
   and refreshes.

`KAEdu_BACKEND_URL` is a public service URL, not a credential. Values passed
with `--dart-define` may be visible to users; never put a secret there.

## API routing and CORS

Production web requests use the Netlify site's own origin. The `/api/*` proxy
in `netlify.toml` forwards them to the Render backend before the SPA fallback,
so browser API calls are same-origin and do not depend on adding the Netlify
domain to Render's `CORS_ORIGINS` allowlist. Keep API keys, database URLs, and
other secrets on the backend; do not put them in the proxy rule or frontend
build variables.

## Verify the published site

1. Open `https://kaedu-backend-fresh.onrender.com/health`; it should return a
   successful health response.
2. Open the Netlify site and check sign-in or another backend-backed feature.
   In browser developer tools, confirm API requests use the Netlify origin
   under `/api/` and receive a response, rather than being blocked by CORS or
   mixed-content errors.
3. Open an in-app page using a direct URL and refresh it. The page should load
   rather than return a Netlify 404.
4. Open a textbook PDF and confirm it loads. The PDFs are bundled in the
   Flutter web output, so the initial deploy is large (about 938 MB of source
   PDFs); allow for the transfer, storage, and deploy-size limits of your
   Netlify plan.

Flutter Web targets current evergreen Chrome, Edge, Firefox, and Safari
browsers; Internet Explorer is not supported. Use HTTPS for the Netlify site
and backend.
