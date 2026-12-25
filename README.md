# FARMPik • Standalone version 2.1

A single independent agricultural services app for Maharashtra. New bilingual interface, new account and marketplace database and a single Python web service. The original AARTH, SEVA and HyperWeather deployments are **not dependencies**.

FARMPik is an independent student project, not an official government application.

## What is included

- **Marketplace:** farmer, buyer and FPO accounts; draft lots, publication, availability, photos, buyer requirements, matching, offers, reservation and sale completion (including partial sale).
- **Market intelligence:** original AARTH MSAMB market rates and transport-cost calculation logic, APMC coordinates, net-return comparison, available historical trend calculation.
- **Hyperlocal weather:** 498 Gram Panchayat archived forecast records from HyperWeather, with model/source distinction and forecast dates; separate current Open-Meteo forecast by GPS or coordinates. A past model result is never presented as a current model prediction.
- **Scheme eligibility:** original SEVA rule/eligibility engine and 127 scheme records; advice is indicative, not an official application or approval.
- **Sakhi:** animated female floating assistant, English and Marathi, voice input, spoken guidance, hands-free option and a guided conversation that creates an actual lot draft after confirmation. A separate publish decision prevents accidental sale listings. Navigation and lot creation work without an LLM. General agricultural questions use a cloud Gemini model (or an optional reachable Ollama instance), with recent conversation context. No model key is embedded in the client.
- **News:** independent `/api/news` service backed by Google News RSS and linked to Sakhi; original publisher links, source and publication time.
- Native Android WebView shell with speech, location and camera permissions. A regular browser version is served by the same backend.

## 1. Run locally (Windows)

Extract this ZIP into a folder. Open PowerShell in the folder containing this README.

```powershell
py -3.12 -m venv .venv
.\.venv\Scripts\python.exe -m pip install -r requirements.txt
.\.venv\Scripts\python.exe -m uvicorn backend.main:app --host 127.0.0.1 --port 8080
```

Open http://127.0.0.1:8080 and create an account. No external account service, old API URLs or database credentials are needed locally. The SQLite database is created under `storage/`. API documentation: http://127.0.0.1:8080/docs.

Linux/macOS:

```bash
python3.12 -m venv .venv
.venv/bin/python -m pip install -r requirements.txt
.venv/bin/python -m uvicorn backend.main:app --host 127.0.0.1 --port 8080
```

## 2. Push to GitHub

Create a new **empty** GitHub repository named FARMPik (do not initialize with a README, license or gitignore). Then, in the extracted project folder:

```bash
git init
git add .
git commit -m "FARMPik v2.1 with Sakhi advisory AI"
git branch -M main
git remote add origin https://github.com/YOUR_USERNAME/FARMPik.git
git push -u origin main
```

Replace YOUR_USERNAME with your own GitHub username. The Test FARMPik workflow runs automatically on push and pull requests.

## 3. Deploy the single backend

Create a new Render Web Service from the GitHub repository. Choose Docker runtime and the repository root. The Dockerfile installs dependencies, creates the database schema on startup, serves the API and hosts the web interface.

- Health check path: `/api/health`
- No previous AARTH, SEVA or HyperWeather URL is needed.
- For persistent shared users and lots, create or connect a PostgreSQL database and set the service environment variable `DATABASE_URL` to its private connection URL. SQLite can alternatively use a properly mounted persistent disk with `DATABASE_PATH`. An ephemeral deploy filesystem is only suitable for testing.
- `render.yaml` is also provided for a Blueprint; supply DATABASE_URL when using that route.
- Wait for a healthy service. Open the generated HTTPS URL in your browser; it is also your web edition. Open `/api/health` at that URL and confirm status is ok.

You need not create a separate Vercel frontend. The real multi-user Android app needs this one deployed HTTPS endpoint to synchronize accounts, lots, offers, news and forecasts.

## 4. Build the Android APK on GitHub

1. Open the FARMPik GitHub repository → Actions.
2. Select **Build FARMPik Android APK** → Run workflow.
3. Enter the actual deployed FARMPik HTTPS URL in the backend_url field, or configure repository Settings → Secrets and variables → Actions → Variables → `PUBLIC_API_URL`.
4. Run workflow and open the completed run.
5. Under Artifacts, download **FARMPik-Android**, unzip it and install app-debug.apk on your Android device.
6. On first use, grant microphone/location/camera only when you want those functions.

This is a debug build for testing and demonstration, not a Play Store release. A phone may ask for permission to install from the file manager. If an earlier FARMPik APK has a different signing key, uninstall the old app before installing (local old session data will be lost). For a public release, configure signing and Android App Bundle builds separately.

Local Android build: install JDK 17 and Android SDK platform 36, set PUBLIC_API_URL to the deployed HTTPS origin, then from android/ execute `./gradlew assembleDebug` (Windows: `gradlew.bat assembleDebug`).

## 5. Enable Sakhi's agricultural conversational AI

The recommended path is hosted Gemini: no additional Render service or Ollama installation is needed.

1. Obtain an API key from [Google AI Studio](https://aistudio.google.com/apikey). Check current API pricing and quotas for your account before enabling it.
2. On the **existing new FARMPik backend** in Render, open Environment and add:

| Variable | Value |
|---|---|
| GEMINI_API_KEY | Your own API key (secret; never paste it in GitHub or the Android source) |
| AI_PROVIDER | gemini (optional; automatically selected when the key is present) |
| GEMINI_MODEL | gemini-3.8-flash (optional; the default; another compatible model may be selected) |

3. Redeploy the service. Open your FARMPik HTTPS URL followed by /api/assistant/status. It should return {"advisory_configured":true,"provider":"gemini"}. This is a **configuration check**, not proof that the credential works.
4. Sign in as a farmer, open Sakhi, and ask “How should I store onions after harvest?” or “कांद्याची साठवणूक कशी करावी?”. Ask a follow-up without naming the crop again. Then ask “today's market prices” or “कृषी बातम्या” and verify it opens the real service rather than producing invented values. Ask “create a lot” and confirm that the existing verbal draft workflow still operates.
5. On success, rebuild the Android APK from GitHub Actions. No model key goes into the APK.

The backend uses the Gemini generateContent endpoint directly, documented at https://ai.google.dev/api/generate-content. The default model code follows the stable Flash model page at https://aistudio.google.com/docs/models/gemini-3.8-flash. Model availability and quotas depend on your account; select a supported model if needed.

### Local development (PowerShell)

Set your key in the shell before starting the server, without committing it:

```powershell
$env:GEMINI_API_KEY = Read-Host -Prompt "Enter your Gemini API key"
$env:AI_PROVIDER = "gemini"
.\.venv\Scripts\python.exe -m uvicorn backend.main:app --host 127.0.0.1 --port 8080
```

Local alternative: install Ollama, download a suitable model, and set AI_PROVIDER=ollama, OLLAMA_URL to a private reachable Ollama server, and OLLAMA_MODEL to its model name (default qwen3:8b). A hosted FARMPik service cannot access your laptop's localhost. Use a trusted private connection. This alternative does not use the Gemini key.

### Safety, privacy and model usage

General advisory questions require sign-in. Per-account and app-wide daily attempt caps default to 20 and 200 respectively (India calendar day), including failed provider requests. Set AI_DAILY_USER_LIMIT and AI_DAILY_GLOBAL_LIMIT on the server if appropriate. Caps are not a guarantee of zero cost; enforce provider billing limits as well. The shared database stores request counters, not conversation transcripts. Recent advisory turns are held in browser/app memory and included in the provider request; they clear on account switch or New chat. The application does not send account details, location, lots or photos automatically to the advisory model. Avoid entering sensitive personal or financial details. The provider's own data policy applies.

Sakhi gives general guidance and cannot confirm personal eligibility, offer exact live figures, diagnose crop diseases conclusively or give verified chemical dosages. Use original data services and local agricultural extension advice. News comes from /api/news, not the language model. New lots still require explicit draft confirmation, and publication stays separate. If model configuration, connectivity or quota fails, the independent FARMPik actions remain available.

## 6. Test the farmer and buyer workflow

1. Register as a farmer, complete your profile, create a lot manually or via Sakhi.
2. Save a draft, review it, optionally attach a photo, then publish.
3. Register a different account as buyer (sign out first or use a separate device/browser). Post a requirement and make an offer on the published lot.
4. Sign back in as farmer, check matching demands and accept the offer.
5. Complete the sale. If quantity is partial, the remainder becomes available again.
6. Tap the Marathi language toggle and Sakhi microphone. Try “Create a lot” or “मला कांदा विकायचा आहे”. Confirm verbally or with the button. Speak separate answers as prompted.
7. Try “Show agricultural news”, “हवामान दाखवा”, “शेतकरी योजना” and market prices.

More details: [Architecture and limitations](docs/ARCHITECTURE.md).
