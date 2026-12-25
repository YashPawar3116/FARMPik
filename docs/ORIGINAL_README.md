# FARMPik

FARMPik is a Flutter app for comparing agricultural markets and estimating selling returns. The Android application ID is `com.farmpik.app`; the current version is `1.0.0+1`.

## Getting started

```sh
flutter pub get
flutter run
```

### Live market backend

```sh
python -m pip install -r backend/requirements.txt
uvicorn backend.api:app --host 0.0.0.0 --port 8000
```

Debug and release builds use the deployed service at
`https://farmpik.onrender.com` by default. To test against a local API, start
the backend and pass an explicit URL. Android emulators use `10.0.2.2` to reach
the development computer:

```sh
flutter run --dart-define=FARMPik_API_URL=http://10.0.2.2:8000
```

For local testing on a physical phone, use the computer's LAN address instead.
Set `FARMPik_API_URL` with `--dart-define` to override the deployed default.

### Deploying the live API to Render

The live service is available at `https://farmpik.onrender.com`. To deploy
backend updates:

1. Push this repository to GitHub and create a Render account.
2. In Render, choose **New → Blueprint**, select this repository, and deploy
   the included `render.yaml`.
3. Wait for the service health check to pass, then copy its HTTPS service URL.
   Verify that opening `<service-url>/health` returns `{"status":"ok"}`.
4. Build the Android release with that URL:

   ```powershell
   flutter build apk --release --dart-define=FARMPik_API_URL=https://farmpik.onrender.com
   ```

The Render free plan may suspend the service while idle, so the first request
after a quiet period can take longer. Use a continuously running plan for
production availability. Release builds point to the deployed service by
default; use `--dart-define=FARMPik_API_URL=...` when building for another host.

Compare Markets renders only values returned by ProfitLoss/MSAMB; it shows an
error instead of fallback or dummy market data when the live service is down.

### Road route planning

The route screen is opened from a live market result and uses that response's
verified APMC coordinates. It renders OpenFreeMap's Liberty vector style with
OpenStreetMap/OpenMapTiles attribution. Driving routes are requested separately
from Valhalla; they are not the approximate travel estimates used by the market
comparison backend.

Configure a self-hosted Valhalla endpoint at build/run time. Supply either the
service base URL or its `/route` URL:

```powershell
flutter run --dart-define=FARMPik_API_URL=https://farmpik.onrender.com --dart-define=VALHALLA_API_URL=https://YOUR-OWN-VALHALLA-HOST/route
```

Do not use a public demonstration server for production. Without
`VALHALLA_API_URL`, the screen still shows the real map and verified markers,
but displays a routing configuration message rather than inventing a route.
Fuel-cost defaults match the backend configuration (diesel ₹95/L, CNG ₹75/L)
and use the selected vehicle mileage; toll cost remains “Not available”
because no verified toll source is configured. The initial Pune farm
coordinate is labeled as sample data until replaced with manual or device GPS
coordinates.

Run static checks and the dashboard widget test with:

```sh
flutter analyze
flutter test
```

## Release APK

Build an installable APK with:

```powershell
flutter build apk --release
```

The output is `build/app/outputs/flutter-apk/app-release.apk`. The release
default is the deployed FARMPik API. To override it, specify:

```powershell
flutter build apk --release --dart-define=FARMPik_API_URL=https://farmpik.onrender.com
```

For durable releases, create a private upload key with `keytool` and keep a
backup:

```powershell
keytool -genkeypair -v -keystore android/farmpik-upload-key.jks -keyalg RSA -keysize 2048 -validity 10000 -alias upload
```

Put its values in the ignored `android/key.properties` file:

```properties
storeFile=farmpik-upload-key.jks
storePassword=YOUR_KEYSTORE_PASSWORD
keyAlias=upload
keyPassword=YOUR_KEY_PASSWORD
```

Gradle uses this key when all fields are set. Without it, the release uses the
debug key, which is installable for evaluation but is not suitable for a
durable release channel. The APK built here uses that debug key; if you later
switch to a different upload key, uninstall this APK before installing the new
one. Never commit the keystore or `key.properties`.
Subsequent APK updates must keep the same application ID and signing key.

The current version in `pubspec.yaml` is `1.0.0+1`. Increment the number after
`+` for every distributed APK (for example `1.0.0+2`); update the semantic
version for user-facing releases. Keep `com.farmpik.app` stable after sharing
builds, and confirm the ID is available before publishing to an app store.

## Private Tester Distribution

Firebase App Distribution is optional and does not require adding Firebase SDK
code. No Firebase project is configured here. To use it, create or select a
Firebase project, register an Android app with ID `com.farmpik.app`, enable App
Distribution, add tester emails or a group, then upload an APK with Firebase
CLI:

```powershell
firebase appdistribution:distribute build/app/outputs/flutter-apk/app-release.apk --app YOUR_FIREBASE_ANDROID_APP_ID --groups YOUR_TESTER_GROUP --release-notes "FARMPik 1.0.0+2"
```

The CLI requires `firebase login` and the Firebase App ID shown in the console.
This repository does not upload APKs or invite testers. You can also send the
APK directly; recipients may need to allow installs from their download source.

Flutter UI or Android changes require a new APK. Backend code/data-source
changes become available through the hosted API without reinstalling. This
project currently has no shared application database to update.

## Project structure

```text
lib/
├── main.dart
├── config/       # Map and routing configuration
├── controllers/  # Route selection and loading state
├── map/widgets/  # MapLibre route annotations and route details
├── models/       # Market, vehicle, and renderer-independent route data
├── screens/      # Home, market comparison, and route map screens
├── services/     # Market API, GPS, Valhalla, and cost services
├── utils/        # Theme and shared constants
└── widgets/      # Shared navigation, buttons, and cards
```

The Flutter app calls the FastAPI service in `backend/api.py`. It fetches
market prices from MSAMB; the backend's market-comparison estimate uses OSRM,
while the interactive route screen independently uses the configured Valhalla
service. Market data is requested when a user compares markets; there is no
realtime market stream or polling. The backend caches market rates for 15
minutes and its travel estimates for 30 minutes. There is no application
database, user authentication, or user-created data synchronization. Multiple
devices can request the same market sources through one hosted API, but they do
not share accounts or saved records.

## Architecture

![FARMPik system architecture](docs/farmpik_architecture.png)

The editable diagram source is [docs/farmpik_architecture.svg](docs/farmpik_architecture.svg). To regenerate the PNG on Windows, run `python docs/render_architecture.py`.
