# Validation and release checklist

Executed in source workspace:
- 31 Python tests, including authentication, real draft/listing/offer transitions in
  temporary SQLite, original native market endpoint contract (mocked engine),
  scheme/weather data loading, news and AI routing, voice config, both language
  speech request payloads, invalid audio rejection and quotas.
- 25 existing JS number/intent/voice-selection checks.
- Production Marathi conversation functions exercised in a JS VM: collect lot
  fields, no API mutation before confirmation, create draft and separate publication.
- JS syntax check, Python syntax check, ZIP integrity and asset reference verification.

Not tested live: actual Flutter/Gradle build, Android permission dialogs, rendered
native UI, live provider response quality or recognition. Flutter/Android SDK and a
usable Chromium executable were not available in the environment. Provider requests
were mocked; no production API key was accessed. The supplied APK workflow runs
Flutter unit tests and builds on GitHub; legacy widget tests for the former mock
flows have been saved to docs/legacy-tests instead of being misrepresented as passing.

After deploying: open /api/health, sign in as farmer, choose Marathi, test Sakhi
microphone and named voice, create/test-publish a lot, sign in as buyer, make offer,
accept and mark sold, try real market routes and scheme checks, check live forecast
timestamp, open a source news article. Check from an Android phone. If installing
over an older signed build fails, back up any local data before uninstalling.
