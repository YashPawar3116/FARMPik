import base64,io,json,os,tempfile,unittest,wave
from unittest.mock import AsyncMock,patch
import httpx
from fastapi.testclient import TestClient
from backend.main import app
from backend import voice

KEY="TEST-VOICE-KEY-NOT-A-REAL-SECRET"
def sample_wav():
    b=io.BytesIO()
    with wave.open(b,"wb") as f:
        f.setnchannels(1);f.setsampwidth(2);f.setframerate(24000);f.writeframes(b"\x01\x00"*2400)
    return b.getvalue()

class VoiceAPI(unittest.TestCase):
    def setUp(self):
        self.temp=tempfile.TemporaryDirectory()
        self.env=patch.dict(os.environ,{"DATABASE_PATH":self.temp.name+"/test.db","DATABASE_URL":"","GEMINI_API_KEY":KEY,
            "SAKHI_TTS_MODEL":"gemini-3.8-flash-lite-tts","SAKHI_TTS_VOICE":"Kore",
            "SAKHI_TTS_DAILY_USER_LIMIT":"2","SAKHI_TTS_DAILY_GLOBAL_LIMIT":"3","SAKHI_TTS_DAILY_GUEST_LIMIT":"1"})
        self.env.start();self.client=TestClient(app);self.client.__enter__()
        # Avoid sharing cached public fixtures between independent test cases.
        with voice._lock:voice._cache.clear();voice._cache_bytes=0
    def tearDown(self):
        self.client.__exit__(None,None,None);self.env.stop();self.temp.cleanup()
    def account(self,user):
        r=self.client.post("/api/auth/register",json={"username":user,"password":"TestPassword123","name":"Test Farmer","role":"farmer"})
        self.assertEqual(r.status_code,201)
        return {"Authorization":"Bearer "+r.json()["token"]}
    def speech(self,text="नमस्कार",lang="mr",headers=None):
        return self.client.post("/api/assistant/voice",json={"text":text,"lang":lang},headers=headers)
    def test_status(self):
        status=self.client.get("/api/assistant/voice/status").json()
        self.assertTrue(status["configured"]);self.assertEqual(status["voice"],"Kore");self.assertEqual(status["languages"],["en-IN","mr-IN"])
        self.assertNotIn(KEY,str(status))
    def test_both_languages_and_auth(self):
        h=self.account("farmer_test")
        with patch("backend.voice.synthesize",new=AsyncMock(return_value=sample_wav())) as t:
            for txt,lang in [("नमस्कार, तुमचे पीक कोणते?","mr"),("Hello, what crop are you growing?","en")]:
                r=self.speech(txt,lang,h);self.assertEqual(r.status_code,200);self.assertEqual(r.headers["content-type"],"audio/wav");self.assertEqual(r.content,sample_wav())
                self.assertEqual(t.await_args.args[0].lang,lang)
                self.assertEqual(r.headers["cache-control"],"no-store")
            self.assertEqual(self.speech().status_code,401)
            self.assertEqual(self.speech(headers={"Authorization":"Bearer fake"}).status_code,401)
            self.assertEqual(t.await_count,2)
    def test_guest_presets_and_public_cache(self):
        public="मराठी निवडली. मी कशी मदत करू?"
        with patch("backend.voice.synthesize",new=AsyncMock(return_value=sample_wav())) as t:
            self.assertEqual(self.speech(public).status_code,200)
            self.assertEqual(self.speech(public).status_code,200)
            self.assertEqual(self.speech("हवामान सेवा उघडते.").status_code,429)
            self.assertEqual(self.speech("arbitrary message").status_code,401)
            self.assertEqual(t.await_count,1)
    def test_voice_budget_independent_of_advice(self):
        h=self.account("farmer_test")
        h2=self.account("other_farmer")
        with patch("backend.voice.synthesize",new=AsyncMock(return_value=sample_wav())) as t:
            for _ in range(2):self.assertEqual(self.speech(headers=h).status_code,200)
            self.assertEqual(self.speech(headers=h).status_code,429)
            self.assertEqual(self.speech(headers=h2).status_code,200)
            self.assertEqual(self.speech(headers=h2).status_code,429)
            self.assertEqual(t.await_count,3)
        with patch("backend.assistant_ai.answer",new=AsyncMock(return_value="Crop advice")):
            self.assertEqual(self.client.post("/api/assistant",json={"text":"Explain crop rotation","lang":"en"},headers=h).json()["mode"],"advisory")
    def test_failure_and_validation(self):
        h=self.account("farmer_test")
        self.assertEqual(self.speech("","mr",h).status_code,422)
        self.assertEqual(self.speech("a"*2501,"en",h).status_code,422)
        self.assertEqual(self.speech("hi","fr",h).status_code,422)
        with patch("backend.voice.synthesize",new=AsyncMock(side_effect=voice.VoiceUnavailable)):
            self.assertEqual(self.speech(headers=h).status_code,503)
        with patch.dict(os.environ,{"GEMINI_API_KEY":""}):
            self.assertEqual(self.speech(headers=h).status_code,503)

class VoiceProvider(unittest.IsolatedAsyncioTestCase):
    async def test_gemini_wav_request(self):
        for txt,lang,locale in [("नमस्कार","mr","mr-IN"),("Namaskar","en","en-IN")]:
            def respond(req):
                self.assertEqual(req.url.host,"generativelanguage.googleapis.com")
                self.assertEqual(req.headers["x-goog-api-key"],KEY)
                payload=json.loads(req.content)
                self.assertEqual(req.url.path,"/v1beta/interactions")
                self.assertEqual(payload["response_format"],{"type":"audio","mime_type":"audio/wav"})
                self.assertFalse(payload["store"])
                self.assertEqual(payload["generation_config"]["speech_config"],[{"voice":"Kore"}])
                content=payload["input"][0]["content"][0]
                self.assertEqual(content["text"],txt)
                self.assertIn("Marathi" if lang=="mr" else "Indian English",content["annotations"][0]["style"])
                return httpx.Response(200,json={"steps":[{"type":"model_output","content":[
                    {"type":"audio","mime_type":"audio/wav","data":base64.b64encode(sample_wav()).decode()}]}]})
            with patch.dict(os.environ,{"GEMINI_API_KEY":KEY,"SAKHI_TTS_MODEL":voice.MODEL,"SAKHI_TTS_VOICE":voice.VOICE}):
                output=await voice.synthesize(voice.VoiceRequest(text=txt,lang=lang),transport=httpx.MockTransport(respond))
                self.assertEqual(output,sample_wav())
    async def test_legacy_pcm(self):
        raw=b"\x01\x00"*100
        def respond(req):return httpx.Response(200,json={"candidates":[{"content":{"parts":[{"inlineData":{"mimeType":"audio/L16;rate=24000","data":base64.b64encode(raw).decode()}}]}}]})
        with patch.dict(os.environ,{"GEMINI_API_KEY":KEY,"SAKHI_TTS_MODEL":"gemini-3.1-flash-tts-preview"}):
            output=await voice.synthesize(voice.VoiceRequest(text="नमस्कार",lang="mr"),transport=httpx.MockTransport(respond))
        with wave.open(io.BytesIO(output),"rb") as f:
            self.assertEqual(f.getframerate(),24000);self.assertEqual(f.readframes(100),raw)
    async def test_provider_failure_no_secret(self):
        def respond(req):return httpx.Response(429,json={"error":{"message":KEY}})
        with patch.dict(os.environ,{"GEMINI_API_KEY":KEY}):
            with self.assertRaises(voice.VoiceUnavailable) as e:
                await voice.synthesize(voice.VoiceRequest(text="नमस्कार",lang="mr"),transport=httpx.MockTransport(respond))
            self.assertNotIn(KEY,str(e.exception))
    def test_invalid_or_silent_audio(self):
        for raw,mime in [(b"not audio","audio/wav"),(b"\x00\x00"*100,"audio/l16"),(b"\x01","audio/l16"),(b"","audio/wav")]:
            with self.assertRaises(voice.VoiceUnavailable):voice.to_wav(raw,mime)
