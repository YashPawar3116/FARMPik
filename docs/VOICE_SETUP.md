# Sakhi voice setup

In Render keep GEMINI_API_KEY and (optionally) set AI_PROVIDER=gemini,
GEMINI_MODEL=gemini-3.8-flash, SAKHI_TTS_MODEL=gemini-3.8-flash-lite-tts,
SAKHI_TTS_VOICE=Kore. Deploy latest commit. This uses speech output separate
from the advisory LLM, Gemini Interactions API (stateless), with a fixed named voice
and language-specific style. Docs: https://ai.google.dev/gemini-api/docs/speech-generation

Check /api/assistant/voice/status. This confirms configuration only; actual playback
requires active provider access and network. On an Android phone, grant microphone
permission and use an installed recognizer supporting mr-IN/en-IN. Enable hands-free
if you want it to automatically ask for the next spoken answer. The animation
shows listening, thinking and talking states. If cloud speech is unavailable, a
female-labelled device voice of the same language may be used; otherwise Sakhi
stays text-only, rather than falling back to an arbitrary male voice. Sign in
for dynamic cloud speech; guest greeting and recognized service commands have
limited public speech allowances. See .env.example for daily request quotas.
