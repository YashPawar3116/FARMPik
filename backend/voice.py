"""Dedicated Sakhi speech synthesis. Credentials and voice selection stay server-side."""
from __future__ import annotations
from collections import OrderedDict
import base64, binascii, hashlib, io, logging, os, re, threading, wave
from datetime import datetime, timedelta
from zoneinfo import ZoneInfo
from typing import Literal
from urllib.parse import quote
import httpx
from pydantic import BaseModel, Field, field_validator
from . import db, assistant_ai

log = logging.getLogger("farmpik.voice")
MODEL = "gemini-3.8-flash-lite-tts"
VOICE = "Kore"  # Named preset instead of the device's default voice.
MAX_AUDIO_BYTES = 12 * 1024 * 1024
CACHE_MAX_BYTES = 8 * 1024 * 1024
_cache: OrderedDict[str, bytes] = OrderedDict()
_cache_bytes = 0
_lock = threading.Lock()

class VoiceRequest(BaseModel):
    text: str = Field(min_length=1, max_length=2500)
    lang: Literal["en", "mr"] = "en"

    @field_validator("text")
    @classmethod
    def clean(cls, value):
        value = value.strip()
        if not value: raise ValueError("Speech text is empty.")
        return value

# Only known non-sensitive phrases can be synthesized by a guest.
# Dynamic speech, including crop-lot conversations and advisory replies, requires sign-in.
PUBLIC_PHRASES = {
    "en": {
        "Namaskar! I am Sakhi. Ask me about your crop, irrigation, pests or storage. I can also help you create lots, find market prices, weather, schemes and news.",
        "English selected. How can I help?",
        "Please sign in first, then ask me to create a lot.",
        "Please sign in to ask me agricultural questions. You can still use navigation without signing in.",
        "Opening weather forecasts.", "Opening scheme eligibility.", "Opening market intelligence.",
        "Opening buyer requirements.", "Opening your lots.",
        "News is temporarily unavailable.", "No recent headlines were returned.",
    },
    "mr": {
        "नमस्कार! मी सखी. पीक, सिंचन, कीड किंवा साठवणुकीबद्दल विचारा. लॉट तयार करणे, बाजारभाव, हवामान, योजना आणि बातम्यांसाठीही मी मदत करेन.",
        "मराठी निवडली. मी कशी मदत करू?",
        "आधी लॉग इन करा, नंतर लॉट तयार करायला सांगा.",
        "कृषी प्रश्न विचारण्यासाठी कृपया लॉग इन करा. इतर सेवा लॉग इनशिवाय उघडता येतात.",
        "हवामान सेवा उघडते.", "योजना पात्रता उघडते.", "बाजारभाव सेवा उघडते.",
        "खरेदीदारांच्या मागण्या दाखवते.", "तुमचे लॉट दाखवते.",
        "कृषी बातम्या सध्या उपलब्ध नाहीत.", "अलीकडील बातम्या मिळाल्या नाहीत.",
    },
}
class VoiceUnavailable(Exception): pass

def configured():
    return bool(os.getenv("GEMINI_API_KEY", "").strip())

def model_name():
    return os.getenv("SAKHI_TTS_MODEL", MODEL).strip() or MODEL

def voice_name():
    return os.getenv("SAKHI_TTS_VOICE", VOICE).strip() or VOICE

def is_public(p):
    return p.text in PUBLIC_PHRASES[p.lang]

def public_cache_key(p):
    return hashlib.sha256((model_name()+"\0"+voice_name()+"\0"+p.lang+"\0"+p.text).encode()).hexdigest()

def lookup_public(p):
    if not is_public(p): return None
    key=public_cache_key(p)
    with _lock:
        data=_cache.get(key)
        if data is not None: _cache.move_to_end(key)
        return data

def save_public(p,data):
    global _cache_bytes
    if not is_public(p) or len(data) > CACHE_MAX_BYTES: return
    key=public_cache_key(p)
    with _lock:
        if key in _cache: _cache_bytes-=len(_cache.pop(key))
        while _cache and (_cache_bytes+len(data)>CACHE_MAX_BYTES or len(_cache)>=24):
            _,old=_cache.popitem(last=False); _cache_bytes-=len(old)
        _cache[key]=data; _cache_bytes+=len(data)

def reserve(user_id):
    # Reuse the persistent request-counter table with separate speech scopes.
    day=datetime.now(ZoneInfo("Asia/Kolkata")).date()
    with db.transaction() as con:
        db.sql(con,"DELETE FROM ai_usage WHERE day<?",((day-timedelta(days=7)).isoformat(),))
        scopes=[("voice:global",assistant_ai.limit("SAKHI_TTS_DAILY_GLOBAL_LIMIT",250,100000))]
        scopes.append(("voice:user:"+user_id,assistant_ai.limit("SAKHI_TTS_DAILY_USER_LIMIT",60,10000)) if user_id else
                      ("voice:public",assistant_ai.limit("SAKHI_TTS_DAILY_GUEST_LIMIT",24,1000)))
        for scope,cap in scopes:
            result=db.sql(con,"""INSERT INTO ai_usage(day,scope,requests) VALUES(?,?,1)
                ON CONFLICT(day,scope) DO UPDATE SET requests=ai_usage.requests+1
                WHERE ai_usage.requests<?""",(day.isoformat(),scope,cap))
            if result.rowcount!=1:raise assistant_ai.BudgetExceeded()

def to_wav(raw,mime):
    if not raw or len(raw)>MAX_AUDIO_BYTES: raise VoiceUnavailable()
    if raw[:4]==b"RIFF" and raw[8:12]==b"WAVE":
        try:
            with wave.open(io.BytesIO(raw),"rb") as f:
                if not f.getnframes() or f.getsampwidth()!=2 or f.getnchannels()!=1:raise VoiceUnavailable()
                if not (8000<=f.getframerate()<=48000):raise VoiceUnavailable()
                samples=f.readframes(f.getnframes())
                if len(samples)!=f.getnframes()*2 or not any(samples):raise VoiceUnavailable()
        except (wave.Error,EOFError):raise VoiceUnavailable() from None
        return raw
    # Older Gemini TTS models can return headerless 16-bit little-endian PCM.
    if mime.lower().startswith(("audio/l16","audio/pcm")) and len(raw)%2==0 and any(raw):
        m=re.search(r"rate\s*=\s*(\d+)",mime,re.I)
        rate=int(m.group(1)) if m else 24000
        if not 8000<=rate<=48000:raise VoiceUnavailable()
        buf=io.BytesIO()
        with wave.open(buf,"wb") as f:
            f.setnchannels(1);f.setsampwidth(2);f.setframerate(rate);f.writeframes(raw)
        return buf.getvalue()
    raise VoiceUnavailable()

async def synthesize(p: VoiceRequest, *, transport=None):
    """Request a named multilingual preset; never read credentials from the client."""
    if not configured():raise VoiceUnavailable()
    # Prevent markup/vocal tags from becoming unintended content; the transcript is plain text.
    spoken=re.sub(r"<[^>]{0,120}>"," ",p.text).strip()
    if not spoken:raise VoiceUnavailable()
    try:
        async with httpx.AsyncClient(timeout=httpx.Timeout(43,connect=8),follow_redirects=False,transport=transport) as c:
            # Gemini 3.8 TTS uses the documented stateless Interactions API.
            # Language is detected from the verbatim transcript, with a style hint
            # specifying the speaker's language, warmth and clear Indian pronunciation.
            locale = "natural Marathi from Maharashtra" if p.lang == "mr" else "clear Indian English"
            style = f"Warm, friendly adult female agricultural companion; speak in {locale}, at a comfortable conversational pace."
            if model_name().startswith("gemini-3.8-"):
                r=await c.post("https://generativelanguage.googleapis.com/v1beta/interactions",
                    headers={"x-goog-api-key":os.environ["GEMINI_API_KEY"].strip()},
                    json={"model":model_name(),"store":False,"input":[{"type":"user_input","content":[{
                        "type":"text","text":spoken,"annotations":[{"type":"speech_metadata","style":style}]}]}],
                        "response_format":{"type":"audio","mime_type":"audio/wav"},
                        "generation_config":{"speech_config":[{"voice":voice_name()}]}})
                r.raise_for_status()
                blocks=[block for step in r.json().get("steps",[]) if step.get("type")=="model_output"
                        for block in step.get("content",[]) if block.get("type")=="audio" and block.get("data")]
                if not blocks:raise VoiceUnavailable()
                data=blocks[-1]
                if len(data["data"])>MAX_AUDIO_BYTES*4//3+8:raise VoiceUnavailable()
                return to_wav(base64.b64decode(data["data"],validate=True),data.get("mime_type","audio/wav"))
            # Explicitly configured older TTS models use original generateContent.
            url="https://generativelanguage.googleapis.com/v1beta/models/"+quote(model_name(),safe="-._")+":generateContent"
            r=await c.post(url,headers={"x-goog-api-key":os.environ["GEMINI_API_KEY"].strip()},
                json={"contents":[{"role":"user","parts":[{"text":spoken}]}],
                      "generationConfig":{"responseModalities":["AUDIO"],
                          "speechConfig":{"voiceConfig":{"prebuiltVoiceConfig":{"voiceName":voice_name()}}}}})
            r.raise_for_status()
            candidate=r.json()["candidates"][0]
            if candidate.get("finishReason") not in (None,"STOP","MAX_TOKENS"):raise VoiceUnavailable()
            for part in candidate["content"]["parts"]:
                if not part.get("inlineData"):continue
                data=part["inlineData"]
                if len(data["data"])>MAX_AUDIO_BYTES*4//3+8:raise VoiceUnavailable()
                return to_wav(base64.b64decode(data["data"],validate=True),data.get("mimeType",""))
            raise VoiceUnavailable()
    except VoiceUnavailable:raise
    except (httpx.HTTPError,KeyError,IndexError,ValueError,TypeError,binascii.Error) as exc:
        log.warning("Sakhi voice request failed: type=%s status=%s",type(exc).__name__,getattr(getattr(exc,"response",None),"status_code",None))
        raise VoiceUnavailable() from None
