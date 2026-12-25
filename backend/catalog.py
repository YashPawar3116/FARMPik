import json
from functools import lru_cache
from pathlib import Path
ROOT=Path(__file__).resolve().parents[1]
def read(name):return json.loads((ROOT/"data"/name).read_text(encoding="utf-8"))
CROPS=read("crops.json")
CROP_MAP={x["key"]:x for x in CROPS}
WEATHER=read("weather.json")
GP={x["id"]:x for x in WEATHER}
SCHEMES=read("schemes.json")["schemes"]
def scheme_names(item):
    fields={f.get("path"):f.get("value") for block in item.get("scheme_info",{}).get("blocks",[]) for f in block.get("fields",[])}
    return fields.get("scheme_name"),fields.get("scheme_name_marathi")
SCHEME_MAP={s["scheme_id"]:scheme_names(s) for s in SCHEMES}
