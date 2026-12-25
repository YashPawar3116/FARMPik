"""Agricultural news: a distinct, read-only API with fresh source links."""
from datetime import datetime, timezone
from email.utils import parsedate_to_datetime
import re
import time
import xml.etree.ElementTree as ET
from urllib.parse import urlparse
import httpx

_CACHE = {}
TOPICS = {"all": ("India agriculture farming Maharashtra", "महाराष्ट्र शेती कृषी शेतकरी"),
          "market": ("India agricultural mandi crop prices", "महाराष्ट्र बाजारभाव शेतमाल"),
          "schemes": ("India agriculture farmer government schemes", "शेतकरी योजना महाराष्ट्र"),
          "weather": ("India agriculture monsoon crop weather", "महाराष्ट्र शेती पाऊस हवामान")}

def parse_feed(content):
    if len(content) > 2_000_000 or b"<!DOCTYPE" in content.upper() or b"<!ENTITY" in content.upper():
        raise ValueError("Invalid news feed")
    items = []
    for item in ET.fromstring(content).findall("./channel/item"):
        title = (item.findtext("title") or "").strip()
        url = (item.findtext("link") or "").strip()
        if not title or urlparse(url).scheme != "https":
            continue
        published = item.findtext("pubDate")
        try:
            published = parsedate_to_datetime(published).astimezone(timezone.utc).isoformat()
        except (TypeError, ValueError, OverflowError):
            published = None
        items.append({"title": title, "url": url, "source": item.findtext("source") or "News publisher",
                      "published_at": published})
    unique = {c["url"]: c for c in items}
    return sorted(unique.values(), key=lambda x: x["published_at"] or "", reverse=True)[:15]

async def get_news(lang="en", topic="all"):
    key = (lang, topic)
    if key in _CACHE and time.monotonic() - _CACHE[key][0] < 600:
        return _CACHE[key][1]
    phrase = TOPICS[topic][int(lang == "mr")]
    async with httpx.AsyncClient(timeout=12, follow_redirects=True) as client:
        response = await client.get("https://news.google.com/rss/search", params={
            "q": phrase + " when:7d", "hl": "mr-IN" if lang == "mr" else "en-IN",
            "gl": "IN", "ceid": "IN:mr" if lang == "mr" else "IN:en"})
        response.raise_for_status()
    result = {"items": parse_feed(response.content), "provider": "Google News RSS",
              "retrieved_at": datetime.now(timezone.utc).isoformat()}
    _CACHE[key] = (time.monotonic(), result)
    return result
