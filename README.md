# FARMPik — Integrated Flutter project (3.0.0)

The original FARMPiK Flutter application by Yash and Saee is the app shell.
The opening artwork, animated water reveal, dashboard artwork, crop illustrations,
market-comparison and map screens, original supply-chain grid, and transport planner
are retained. The intro copy is refreshed. Real database-backed services replace the
old local-only lot, buyer-demand and profile previews.

## What's in this source bundle

| Path | Purpose |
|---|---|
| lib/ | Original Flutter application and navigation, enhanced intro/dashboard, service workspace, language and Sakhi launcher |
| assets/, EMOJIS/ | Original app artwork, fonts, crop illustrations |
| android/ | Original Flutter Android project, now with secure Android WebView workspace, native recognizer and optional female voice fallback |
| app/ | Bilingual embedded service interface, animated talking Sakhi, voice and lot conversation, browser fallback, copies of your crop and service illustrations |
| backend/main.py | Unified FastAPI application: authentication, lots, marketplace, buyer demands, offers/reservations, schemes, weather, news and AI |
| backend/ProfitLoss/, backend/market_compat.py | Original native market calculation engine and compatible API routes |
| backend/engines/, data/ | SEVA eligibility rules, weather archive, original integrated market engine and data |
| tests/, test/ | Python, JavaScript and Flutter test suites |
| Dockerfile, render.yaml | Render backend deployment |
| .github/workflows/ | Tests and Flutter Android APK build |
| docs/ | Architecture, setup, original reports and validation notes |

One backend origin, one database and one APK. No dependency on the three formerly
deployed websites for the core services. New service pages run **inside the Flutter
app** on Android, not in three separate apps. The original market comparison and
route-map screens remain native Flutter. On non-Android targets, the new service
workspace opens in the browser instead. Legacy Flutter profile/listing/buyer preview
files are retained for reference but no longer linked from the live supply-chain
grid; the database-backed forms use original artwork with a matching green/cream theme.

## Start here — update your existing Render service

You do not need to create a second PostgreSQL database or a second web service.

1. Extract this zip. The project root is the directory containing `pubspec.yaml`,
   `Dockerfile`, `lib`, and `backend`.
2. Open that folder in VS Code. Do not copy the zip itself into Git.
3. Safest way to update your **existing** GitHub repo: make a fresh clone in a
   separate folder. Keep your original local working folder and Git history intact.
   Example PowerShell commands (replace URL if yours differs):

   ```powershell
   git clone https://github.com/YashPawar3116/FARMPiK.git FARMPik-Integrated-Repo
   cd FARMPik-Integrated-Repo
   git switch -c integrated-v3
   git rm -r .
   ```

   The last command removes tracked files **only in this fresh clone/branch**.
   Copy the entire extracted final project contents into the clone, including
   hidden files `.github`, `.gitignore`, `.dockerignore` and `.env.example`.
   Do not copy or replace its existing `.git` directory. In VS Code, check the
   source-control changes and then:

   ```powershell
   git add .
   git status
   git commit -m "Integrate FARMPik Flutter UI, services and Sakhi"
   git push -u origin integrated-v3
   ```

   On GitHub open a pull request from integrated-v3 into main, review and merge.
   Existing Render service watching main should redeploy the new Dockerfile.
   If you want direct deployment, after reviewing the branch merge it into main.
   Do not force push. Do not commit `.env`, database URLs, API keys or keystores.
4. In Render, open the **existing** FARMPik web service and check its Settings:
   Branch main, Docker runtime, Root Directory blank (repository root),
   Dockerfile ./Dockerfile, health check path /api/health. Keep existing region.
5. Under Environment, retain the existing `DATABASE_URL` (internal PostgreSQL
   connection URL in the same Render region) and `GEMINI_API_KEY`.
   Optional configuration is listed below. Do not put any secret in GitHub code.
   If you previously configured AI_PROVIDER=ollama but now use Gemini, set
   AI_PROVIDER=gemini. Redeploy latest commit if Render did not start automatically.
6. Once live, open the Render service HTTPS URL and test:
   - `https://YOUR-SERVICE.onrender.com/api/health`
   - `https://YOUR-SERVICE.onrender.com/api/assistant/status`
   - `https://YOUR-SERVICE.onrender.com/api/assistant/voice/status`
   - `https://YOUR-SERVICE.onrender.com/?module=assistant&lang=mr`
   Status endpoints report configuration, not provider connectivity; test a real
   spoken response after sign-in. Your existing Render database is retained.
   The free database may have an expiry date; back up or migrate before it expires.

### Environment variables (Render only)

| Key | Value |
|---|---|
| DATABASE_URL | Existing Render PostgreSQL internal connection URL |
| GEMINI_API_KEY | Your existing private Gemini API key |
| AI_PROVIDER | gemini (optional; auto-selected when key exists) |
| GEMINI_MODEL | gemini-3.8-flash (optional, default) |
| SAKHI_TTS_MODEL | gemini-3.8-flash-lite-tts (optional, default) |
| SAKHI_TTS_VOICE | Kore (optional, default; use a female voice) |

The dedicated speech endpoint uses the provider's stateless Interactions API,
a named voice, and a Marathi/Indian English style cue. It never uses a random
default male voice. On Android, the fallback chooses only a known named or
female-labelled voice in the selected language. If none is available it shows
the response as text with a retry button. Gemini availability depends on your API
key, quota, region and network. Voice and AI quotas are configurable in
`.env.example`. The AI sends advisory/speech text to the provider; no API key or
database credentials are sent to the app. Guest navigation and the deterministic
lot wizard do not need an LLM; signed-in cloud voice and open-ended advisory
require Gemini (or a configured alternative for advisory). 

## Build the app using GitHub (recommended)

After backend deployment succeeds:

1. Open the repository on GitHub → **Actions**.
2. Select **Build FARMPik Flutter APK** → **Run workflow** (main branch).
3. Set backend_url to your exact Render HTTPS origin (e.g.
   `https://farmpik.onrender.com`, no `/api` path). If you leave it blank, it
   uses the repository variable PUBLIC_API_URL, or the original default URL.
4. Run the workflow. It installs Flutter, restores the original project's
   package dependencies, runs selected Flutter tests, and builds an Android APK.
5. When successful, open the workflow run, download **FARMPik-Android** under
   Artifacts, extract the artifact zip, and install app-debug.apk on Android.
   This is a test/debug build. A Play Store release needs your own signed
   release keystore; do not commit it. The Android package ID remains
   com.farmpik.app; installation over an older APK requires the same signing key.

### Build in VS Code instead

Use a Flutter SDK compatible with the original lockfile: Flutter >=3.47.0
and Dart >=3.13.7, Java 17, Android SDK. Open the root directory, then:

```powershell
flutter doctor
flutter pub get
flutter test
flutter build apk --debug --dart-define=FARMPik_API_URL=https://farmpik.onrender.com
```

Replace the URL with the actual live origin. The output is
`build/app/outputs/flutter-apk/app-debug.apk`. For USB testing:
`flutter run --dart-define=FARMPik_API_URL=https://farmpik.onrender.com`.

## Local backend testing in VS Code

```powershell
py -3.12 -m venv .venv
.\.venv\Scripts\python.exe -m pip install -r requirements.txt
.\.venv\Scripts\python.exe -m uvicorn backend.main:app --host 127.0.0.1 --port 8080
```

Open http://127.0.0.1:8080 in your PC browser. Local testing uses SQLite when
DATABASE_URL is absent. For Android build, use deployed HTTPS backend, not PC localhost.
To run backend/JS tests:

```powershell
.\.venv\Scripts\python.exe -m unittest discover -s tests -v
node --check app/app.js
node tests/numbers.test.mjs
node tests/intent.test.mjs
node tests/voice-selection.test.mjs
node tests/lot-conversation.test.mjs
```

## Farmer walkthrough

1. Open the refreshed intro and choose English or Marathi. Tap Get Started.
2. Native Home / Markets / Supply Chain / More retain your original design.
3. Open a farmer, buyer or FPO account. Sign in once inside the service workspace.
4. Tap the floating sari-clad Sakhi portrait on the right. Tap the microphone.
   On Android, grant microphone permission and install/enable a speech-recognition
   service that supports Marathi. For full voice conversation, turn Hands-free on.
5. Ask "मला लॉट तयार करायचा आहे" or "Create a crop lot". Sakhi collects
   each field, repeats the details and requests explicit draft confirmation.
   After draft creation she separately asks whether to publish now. No listing is
   visible to buyers until publication is explicitly confirmed.
6. Try "आजच्या कृषी बातम्या सांगा", "हवामान दाखवा", "योजना दाखवा", or
   "Show market prices". Open-ended farm advisory is enabled when AI is configured.
7. Use the original market comparison and route-map screens in the Markets tab.
   The integrated market-trend, scheme, weather and marketplace pages are also available.

## Important scope and validation

- Original market comparison uses live MSAMB and route data when available, and
  a separate integrated market-trend service. Source availability is not guaranteed.
- The included GP model dataset contains archived forecasts, not regenerated
  real-time model output. Current GPS weather is from Open-Meteo and explicitly
  labelled as uncorrected. No trained live downscaling model was included in the
  supplied project, so it is not presented as a live model.
- Scheme matching is preliminary eligibility, not official approval;
  live agriculture news uses a separate RSS-backed API.
- Accounts, lots, offers, reservations and sale statuses are real database
  records. Transport is the original local planning/quote preview; there are no
  live carrier bookings, vehicle verification, trip tracking, or payment transfers.
- English and Marathi are implemented in the intro, native shell, embedded service
  pages and Sakhi. Some original detailed native market/transport screens and
  source-provided scheme/news information remain English or source-language.
- Android is the target for the embedded workspace; other native platforms open
  it in a browser and are not release-tested.
- Automated Python/JavaScript checks have been run; provider calls are mocked
  in automated tests. The Flutter SDK, Android SDK, live Gemini key and usable
  browser binary were not available in the build environment. Therefore the
  compiled APK, device microphone, actual audio sound and screen layout must
  be checked on a phone after building. See docs/VALIDATION.md.
