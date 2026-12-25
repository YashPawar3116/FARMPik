# Architecture and verification

## Reference mapping

| Original project | Incorporated in FARMPik | Reimplemented or not migrated |
|---|---|---|
| AARTH | Lot and requirement concepts, crop vocabulary, APMC list and live market/transport scripts | New database, accounts, offer lifecycle, simpler weighted matching, independent web/Android interface; no old Supabase users, payments, logistics or admin workflow |
| SEVA | Scheme eligibility evaluator and scheme catalog (127 records) | New questionnaire, result UI and API; source texts retained, not all scheme descriptions are translated |
| HyperWeather | 498 GP source/model forecast records, raw and corrected values, location and date data | New map-free locator and weather UI, separate current Open-Meteo source feed; no trained downscaling weights or scheduled inference pipeline bundled |
| FARMPik requirements | Floating Sakhi, EN/MR interface, verbal creation and agricultural news | Native speech bridge plus deterministic multilingual state machine; CSS animation, not phoneme lip-sync or a real-time 3D presenter |

## Layout

- app/: shared responsive web UI, including the animated avatar and guided assistant.
- android/: native Android application; packages the same UI as trusted local assets.
- backend/: FastAPI service, auth, database and feature endpoints.
- backend/engines/: original agricultural engine adaptations, called inside the service, not via old deployments.
- data/: source datasets, crops, GP forecast snapshots, eligibility catalog.
- tests/: end-to-end API checks and spoken-number parser tests.
- .github/workflows/: CI and manual Android APK build.

Android and browser clients call one backend. Routes are documented by the automatic OpenAPI page /docs. Sessions are random opaque tokens stored as hashes server-side. Passwords are salted and scrypt-hashed. Lot interests and evidence are access controlled. Evidence images are converted to JPEG; metadata is removed; photos are not independently verified.

## What was verified in the creation environment

- Nineteen backend and model-adapter tests (ten original plus nine for advisory AI). Original integration checks: health/static assets, registration/login, farmer/buyer permissions, lot publication, buyer requirement and matching, offer/reservation/sale, partial quantities and image evidence, input validation, scheme evaluation, archived weather, assistant/navigation, CORS and RSS parsing.
- Six spoken-number parser checks (English, Arabic digits and Marathi/Devanagari utterances) and thirteen action-intent checks.
- JavaScript syntax check.
- ZIP integrity check before delivery.

Tests use SQLite and local fixtures. The Android SDK and physical device were not available; CI builds the Android APK, and the actual APK should be tested afterward. PostgreSQL integration, live MSAMB/route calculations, Google News RSS, Open-Meteo, external model availability, and the phone's Marathi speech service require deployment/device verification. Live data depends on upstream availability; requests report errors rather than inventing readings. An empty or insufficient historical market series does not constitute a price forecast.

## Production limitations and next steps

- This is an independent prototype/source release, not a claim of production certification. Public use should follow a security review, add rate limiting, account recovery/verification, privacy consent, backups and monitoring.
- SQLite is intended for local work or a properly persistent single instance. Configure persistent PostgreSQL for a shared service and test database concurrency.
- Users must register anew. Historic accounts, lots and transactions from the three old projects are not migrated.
- Real-time model-corrected forecasting requires the original HyperWeather model/inference pipeline to be rebuilt and scheduled. Archived values are explicitly labeled, and current Open-Meteo readings are not HyperWeather predictions.
- No financial transaction, payment settlement, logistics booking, grievance workflow, verification of buyer/FPO identity or government approval is implemented.
- News is aggregated from a live RSS service; headlines and supporting data can be unavailable.
- Marathi interface and instructions are included, but source scheme/news/market content may retain its source language. Indian voice availability depends on installed speech services and network.
- Sakhi's action workflow executes through validated endpoints rather than allowing an LLM to issue arbitrary write commands. The user must confirm a draft and separately publish. General conversational mode is wired to Gemini or Ollama; navigational assistance is independent of it. The server-only model adapter accepts only bounded user/assistant history; it has no tool access or database-write authority. Persistent daily quotas limit model attempts. A configuration check does not verify live provider credentials. Provider requests were tested with deterministic HTTP fixtures, not a real credential.

## Version 2.1 advisory mode

The server now supports hosted Gemini by API key and existing private Ollama installations. General advice is distinguished from live service intents; recent question-answer pairs provide follow-up context in EN/MR. Raw model replies are only rendered as text or spoken. A model cannot execute or modify marketplace actions. The same news endpoint supplies current headlines, independently of the model. The previous architecture limitations still apply.
