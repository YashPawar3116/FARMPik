"""FARMPik one-service backend. No calls to old FARMPik/SEVA/AARTH deployments."""
from __future__ import annotations
import json,os,uuid,re,io,logging,asyncio
from contextlib import asynccontextmanager
from datetime import date,datetime
from typing import Literal
from zoneinfo import ZoneInfo
import httpx
from fastapi import FastAPI,Depends,HTTPException,Header,Query,UploadFile,File
from fastapi.staticfiles import StaticFiles
from fastapi.responses import Response
from fastapi.middleware.cors import CORSMiddleware
from pydantic import BaseModel,Field,model_validator
from . import db,auth
from .catalog import ROOT,CROPS,CROP_MAP,WEATHER,GP,SCHEME_MAP
from .matching import match,kg
from .engines.schemes.adapter import evaluate_profile
from .news import get_news
from . import assistant_ai, voice

log=logging.getLogger("farmpik")
def uid():return uuid.uuid4().hex
def dump(x):return json.dumps(x,ensure_ascii=False,separators=(",",":"))
def ident(row):
    if not row:raise HTTPException(404,"Record not found.")
    return row
def role(u,*roles):
    if u["role"] not in roles:raise HTTPException(403,"Your account cannot perform this action.")
def today():return datetime.now(ZoneInfo("Asia/Kolkata")).date().isoformat()
@asynccontextmanager
async def lifespan(app):
    db.init();yield
app=FastAPI(title="FARMPik",version="3.0.0",lifespan=lifespan)
app.add_middleware(CORSMiddleware,allow_origins=["https://appassets.androidplatform.net","http://localhost:8080","http://127.0.0.1:8080"]+[x.strip() for x in os.getenv("CORS_ORIGINS","").split(",") if x.strip()],allow_methods=["GET","POST","PATCH","DELETE","OPTIONS"],allow_headers=["Authorization","Content-Type"])
@app.get("/api/health")
def health():
    with db.transaction() as d: db.one(d,"SELECT 1 AS ok")
    return {"status":"ok","database":"postgresql" if db.postgres() else "sqlite","schemes":len(SCHEME_MAP),"panchayats":len(WEATHER),"architecture":"standalone"}
@app.get("/api/crops")
def crops():return CROPS

class Credentials(BaseModel):
    username:str=Field(min_length=4,max_length=40,pattern=r"^[A-Za-z0-9_]+$")
    password:str=Field(min_length=8,max_length=128)
class Register(Credentials):
    name:str=Field(min_length=2,max_length=100)
    role:Literal["farmer","buyer","fpo"]="farmer"
@app.post("/api/auth/register",status_code=201)
def register(p:Register):
    username=p.username.lower();id=uid()
    with db.transaction() as d:
        result=db.sql(d,"INSERT INTO accounts(id,username,secret,role,name,created) VALUES(?,?,?,?,?,?) ON CONFLICT(username) DO NOTHING",(id,username,auth.hash_secret(p.password),p.role,p.name.strip(),db.stamp()))
        if result.rowcount!=1:raise HTTPException(409,"Username already exists.")
        u=db.one(d,"SELECT * FROM accounts WHERE id=?",(id,))
        return {"token":auth.issue(d,id),"user":auth.public(u)}
@app.post("/api/auth/login")
def login(p:Credentials):
    with db.transaction() as d:
        u=db.one(d,"SELECT * FROM accounts WHERE username=?",(p.username.lower(),))
        if not u or not auth.check_password(p.password,u["secret"]):raise HTTPException(401,"Incorrect username or password.")
        return {"token":auth.issue(d,u["id"]),"user":auth.public(u)}
@app.post("/api/auth/logout")
def logout(u=Depends(auth.user),authorization:str=Header(default="")):
    with db.transaction() as d:db.sql(d,"DELETE FROM sessions WHERE token_hash=?",(auth.token_digest(authorization[7:]),))
    return {"ok":True}
@app.get("/api/me")
def me(u=Depends(auth.user)):return auth.public(u)
class Profile(BaseModel):
    name:str=Field(min_length=2,max_length=100)
    district:str=Field(max_length=100,default="")
    taluka:str=Field(max_length=100,default="")
    village:str=Field(max_length=120,default="")
@app.patch("/api/me")
def profile(p:Profile,u=Depends(auth.user)):
    with db.transaction() as d:
        db.sql(d,"UPDATE accounts SET name=?,district=?,taluka=?,village=? WHERE id=?",(p.name,p.district,p.taluka,p.village,u["id"]))
        return auth.public(db.one(d,"SELECT * FROM accounts WHERE id=?",(u["id"],)))

class Lot(BaseModel):
    crop:str
    variety:str=Field(default="",max_length=120)
    quantity:float=Field(gt=0,le=1_000_000)
    unit:Literal["kg","quintal","ton"]
    price:float=Field(ge=0,le=10_000_000)
    district:str=Field(min_length=2,max_length=100)
    taluka:str=Field(default="",max_length=100)
    village:str=Field(min_length=2,max_length=120)
    lat:float|None=Field(default=None,ge=-90,le=90)
    lon:float|None=Field(default=None,ge=-180,le=180)
    from_date:date
    until:date
    harvest_min_days:int=Field(default=1,ge=1,le=365)
    harvest_max_days:int=Field(default=1,ge=1,le=365)
    payment_by:date|None=None
    grade:str=Field(default="",max_length=80)
    partial:bool=False
    min_quantity:float|None=Field(default=None,gt=0)
    negotiable:bool=True
    aggregate:bool=False
    @model_validator(mode="after")
    def validate_fields(self):
        if self.crop not in CROP_MAP:raise ValueError("Unsupported crop")
        if self.from_date>self.until:raise ValueError("Availability start must precede end")
        if self.harvest_min_days>self.harvest_max_days:raise ValueError("Harvest window is invalid")
        if self.partial and (self.min_quantity is None or self.min_quantity>self.quantity):raise ValueError("Valid partial-sale minimum required")
        if not self.partial and self.min_quantity is not None:raise ValueError("Minimum applies only to partial sale")
        if (self.lat is None)!=(self.lon is None):raise ValueError("Both GPS coordinates are required together")
        return self

def lot_view(row,private=False):
    p=json.loads(row["payload"])
    if not private:
        p.pop("lat",None);p.pop("lon",None);p.pop("payment_by",None)
    return {**p,"id":row["id"],"owner":row["owner"],"status":row["status"],"quantity_kg":row["quantity_kg"],"created":row["created"],"name":CROP_MAP[p["crop"]]}
def owned(d,id,u):
    return ident(db.one(d,"SELECT * FROM lots WHERE id=? AND owner=?",(id,u["id"])))
@app.post("/api/lots",status_code=201)
def create_lot(p:Lot,u=Depends(auth.user)):
    role(u,"farmer","fpo")
    id=uid();value=p.model_dump(mode="json")
    with db.transaction() as d:
        db.sql(d,"INSERT INTO lots(id,owner,status,crop,quantity_kg,price,district,payload,created) VALUES(?,?,?,?,?,?,?,?,?)",(id,u["id"],"DRAFT",p.crop,kg(p.quantity,p.unit),p.price,p.district,dump(value),db.stamp()))
        return lot_view(owned(d,id,u),True)
@app.get("/api/lots/mine")
def mine(u=Depends(auth.user)):
    with db.transaction() as d:return [lot_view(x,True) for x in db.all_rows(d,"SELECT * FROM lots WHERE owner=? ORDER BY created DESC",(u["id"],))]
@app.get("/api/lots")
def listings(crop:str|None=None,limit:int=Query(100,ge=1,le=200),u=Depends(auth.user)):
    with db.transaction() as d:
        rows=db.all_rows(d,"SELECT * FROM lots WHERE status='ACTIVE'"+(" AND crop=?" if crop else "")+" ORDER BY created DESC LIMIT ?",((crop,limit) if crop else (limit,)))
        return [lot_view(r) for r in rows if json.loads(r["payload"])["until"]>=today()]
@app.post("/api/lots/{id}/publish")
def publish(id:str,u=Depends(auth.user)):
    with db.transaction() as d:
        r=owned(d,id,u)
        if r["status"]!="DRAFT":raise HTTPException(409,"Only draft lots can be published.")
        if json.loads(r["payload"])["until"]<today():raise HTTPException(422,"Availability has expired.")
        if db.sql(d,"UPDATE lots SET status='ACTIVE' WHERE id=? AND status='DRAFT'",(id,)).rowcount!=1:raise HTTPException(409,"Lot changed; reload.")
        return lot_view(owned(d,id,u),True)
@app.post("/api/lots/{id}/close")
def close(id:str,u=Depends(auth.user)):
    with db.transaction() as d:
        owned(d,id,u)
        if db.sql(d,"UPDATE lots SET status='CLOSED' WHERE id=? AND status IN ('DRAFT','ACTIVE')",(id,)).rowcount!=1:raise HTTPException(409,"Reserved or sold lots cannot be closed.")
        db.sql(d,"UPDATE offers SET status='REJECTED' WHERE lot_id=? AND status='PENDING'",(id,))
    return {"ok":True}
@app.post("/api/lots/{id}/sold")
def sold(id:str,u=Depends(auth.user)):
    with db.transaction() as d:
        lot=owned(d,id,u)
        if lot["status"]!="RESERVED":raise HTTPException(409,"Only reserved lots may be marked sold.")
        offer=ident(db.one(d,"SELECT * FROM offers WHERE lot_id=? AND status='ACCEPTED'",(id,)))
        if db.sql(d,"UPDATE offers SET status='COMPLETED' WHERE id=? AND status='ACCEPTED'",(offer["id"],)).rowcount!=1:raise HTTPException(409,"Reservation changed.")
        remaining=max(0.0,lot["quantity_kg"]-offer["quantity_kg"])
        data=json.loads(lot["payload"])
        if remaining>0.000001 and data["partial"] and data["until"]>=today():
            unit_multiplier=kg(1,data["unit"]);data["quantity"]=remaining/unit_multiplier
            data["min_quantity"]=min(data["min_quantity"],data["quantity"])
            next_status="ACTIVE"
        else:
            next_status="SOLD"
        if db.sql(d,"UPDATE lots SET status=?,quantity_kg=?,payload=? WHERE id=? AND status='RESERVED'",(next_status,remaining if next_status=="ACTIVE" else lot["quantity_kg"],dump(data),id)).rowcount!=1:raise HTTPException(409,"Reservation changed.")
    return {"ok":True,"status":next_status}
@app.post("/api/lots/{id}/evidence",status_code=201)
async def add_evidence(id:str,file:UploadFile=File(...),u=Depends(auth.user)):
    # Store compressed actual image bytes in the same durable database.
    from PIL import Image, ImageOps
    raw=await file.read(5_000_001)
    if len(raw)>5_000_000:raise HTTPException(413,"Maximum image size is 5 MB.")
    try:
        image=Image.open(io.BytesIO(raw))
        if image.width*image.height>24_000_000:raise ValueError("Too large")
        image=ImageOps.exif_transpose(image).convert("RGB");image.thumbnail((1400,1400));buf=io.BytesIO();image.save(buf,"JPEG",quality=80)
    except Exception:raise HTTPException(422,"Upload a valid image.")
    with db.transaction() as d:
        r=owned(d,id,u)
        if r["status"] not in ("DRAFT","ACTIVE"):raise HTTPException(409,"Lot is not editable.")
        count=db.one(d,"SELECT COUNT(*) AS n FROM evidence WHERE lot_id=?",(id,))["n"]
        if count>=5:raise HTTPException(409,"Maximum five photos.")
        eid=uid();db.sql(d,"INSERT INTO evidence(id,lot_id,mime,bytes,created) VALUES(?,?,?,?,?)",(eid,id,"image/jpeg",buf.getvalue(),db.stamp()))
    return {"id":eid,"note":"Photo saved; quality is self-declared, not certified."}
@app.get("/api/lots/{id}/evidence")
def images(id:str,u=Depends(auth.user)):
    with db.transaction() as d:
        r=ident(db.one(d,"SELECT * FROM lots WHERE id=?",(id,)))
        if r["owner"]!=u["id"] and r["status"]!="ACTIVE":raise HTTPException(403,"Not available.")
        return db.all_rows(d,"SELECT id,mime,created FROM evidence WHERE lot_id=?",(id,))
@app.get("/api/evidence/{eid}")
def image(eid:str,u=Depends(auth.user)):
    with db.transaction() as d:
        r=ident(db.one(d,"SELECT e.bytes,e.mime,l.owner,l.status FROM evidence e JOIN lots l ON l.id=e.lot_id WHERE e.id=?",(eid,)))
        if r["owner"]!=u["id"] and r["status"]!="ACTIVE":raise HTTPException(403,"Not available.")
        return Response(bytes(r["bytes"]),media_type=r["mime"],headers={"Cache-Control":"private, no-store"})

class Demand(BaseModel):
    crop:str
    variety:str=Field(default="",max_length=120)
    quantity:float=Field(gt=0,le=1_000_000)
    unit:Literal["kg","quintal","ton"]
    price:float=Field(ge=0,le=10_000_000)
    district:str=Field(min_length=2,max_length=100)
    from_date:date
    until:date
    grade:str=Field(default="",max_length=80)
    partial:bool=False
    lat:float|None=Field(default=None,ge=-90,le=90)
    lon:float|None=Field(default=None,ge=-180,le=180)
    @model_validator(mode="after")
    def check(self):
        if self.crop not in CROP_MAP or self.from_date>self.until:raise ValueError("Invalid crop or delivery dates")
        return self
def demand_view(r):
    p=json.loads(r["payload"]);p.pop("lat",None);p.pop("lon",None)
    return {**p,"id":r["id"],"owner":r["owner"],"status":r["status"],"name":CROP_MAP[p["crop"]]}
@app.post("/api/requirements",status_code=201)
def demand(p:Demand,u=Depends(auth.user)):
    role(u,"buyer","fpo");id=uid()
    if p.until.isoformat()<today():raise HTTPException(422,"Delivery date has expired.")
    with db.transaction() as d:
        db.sql(d,"INSERT INTO requirements VALUES(?,?,?,?,?,?)",(id,u["id"],"ACTIVE",p.crop,dump(p.model_dump(mode="json")),db.stamp()))
        return demand_view(db.one(d,"SELECT * FROM requirements WHERE id=?",(id,)))
@app.get("/api/requirements")
def demands(u=Depends(auth.user),mine:bool=False):
    with db.transaction() as d:
        query="SELECT * FROM requirements WHERE "+("owner=?" if mine else "status='ACTIVE'")+" ORDER BY created DESC LIMIT 200"
        return [demand_view(r) for r in db.all_rows(d,query,(u["id"],) if mine else ())]
@app.post("/api/requirements/{id}/close")
def close_req(id:str,u=Depends(auth.user)):
    with db.transaction() as d:
        if db.sql(d,"UPDATE requirements SET status='CLOSED' WHERE id=? AND owner=? AND status='ACTIVE'",(id,u["id"])).rowcount!=1:raise HTTPException(404,"Active request not found.")
    return {"ok":True}
@app.get("/api/matches/{id}")
def matches(id:str,u=Depends(auth.user)):
    # Only the lot owner can inspect matches; no private GPS fields returned.
    with db.transaction() as d:
        row=owned(d,id,u);l=lot_view(row,True);result=[]
        for r in db.all_rows(d,"SELECT * FROM requirements WHERE status='ACTIVE' AND crop=? AND owner<>? LIMIT 200",(l["crop"],u["id"])):
            p={**json.loads(r["payload"]),"status":r["status"]}
            m=match(l,p)
            if m:result.append({"requirement":demand_view(r),**m})
        return sorted(result,key=lambda x:x["score"],reverse=True)
class Offer(BaseModel):
    lot_id:str
    quantity_kg:float=Field(gt=0,le=1_000_000_000)
    price:float=Field(ge=0,le=10_000_000)
@app.post("/api/offers",status_code=201)
def offer(p:Offer,u=Depends(auth.user)):
    role(u,"buyer","fpo");id=uid()
    with db.transaction() as d:
        lot=ident(db.one(d,"SELECT * FROM lots WHERE id=?",(p.lot_id,)))
        data=json.loads(lot["payload"])
        if lot["status"]!="ACTIVE" or lot["owner"]==u["id"] or data["until"]<today():raise HTTPException(409,"Lot unavailable.")
        if p.quantity_kg>lot["quantity_kg"] or (not data["partial"] and p.quantity_kg!=lot["quantity_kg"]) or (data["partial"] and p.quantity_kg<kg(data["min_quantity"],data["unit"])):raise HTTPException(422,"Offer quantity does not meet lot terms.")
        if not data["negotiable"] and p.price!=lot["price"]:raise HTTPException(422,"Asking price is not negotiable.")
        db.sql(d,"INSERT INTO offers VALUES(?,?,?,?,?,?,?)",(id,p.lot_id,u["id"],p.quantity_kg,p.price,"PENDING",db.stamp()))
    return {"id":id,"status":"PENDING"}
@app.get("/api/offers")
def offers(u=Depends(auth.user)):
    with db.transaction() as d:
        return db.all_rows(d,"SELECT o.*,l.owner AS seller,l.crop,a.name AS buyer_name FROM offers o JOIN lots l ON l.id=o.lot_id JOIN accounts a ON a.id=o.buyer WHERE o.buyer=? OR l.owner=? ORDER BY o.created DESC LIMIT 200",(u["id"],u["id"]))
class Decision(BaseModel):
    decision:Literal["accept","reject","withdraw"]
@app.post("/api/offers/{id}/decision")
def decide(id:str,p:Decision,u=Depends(auth.user)):
    with db.transaction() as d:
        r=ident(db.one(d,"SELECT o.*,l.owner,l.status AS lot_status FROM offers o JOIN lots l ON l.id=o.lot_id WHERE o.id=?",(id,)))
        if r["status"]!="PENDING":raise HTTPException(409,"Offer is no longer pending.")
        if p.decision=="withdraw":
            if r["buyer"]!=u["id"]:raise HTTPException(403,"Not your offer.")
            status="WITHDRAWN"
        else:
            if r["owner"]!=u["id"]:raise HTTPException(403,"Not your lot.")
            status="ACCEPTED" if p.decision=="accept" else "REJECTED"
            if status=="ACCEPTED":
                # A lot reservation is atomic; it does not transfer money or split stock.
                if db.sql(d,"UPDATE lots SET status='RESERVED' WHERE id=? AND status='ACTIVE'",(r["lot_id"],)).rowcount!=1:raise HTTPException(409,"Lot already reserved or unavailable.")
        if db.sql(d,"UPDATE offers SET status=? WHERE id=? AND status='PENDING'",(status,id)).rowcount!=1:raise HTTPException(409,"Offer changed.")
        if status=="ACCEPTED":db.sql(d,"UPDATE offers SET status='REJECTED' WHERE lot_id=? AND id<>? AND status='PENDING'",(r["lot_id"],id))
    return {"status":status}

@app.get("/api/schemes")
def schemes():return [{"id":k,"name":v[0] or k,"name_mr":v[1]} for k,v in SCHEME_MAP.items()]
@app.post("/api/schemes/check")
def check_schemes(profile:dict):
    if len(str(profile))>15000:raise HTTPException(413,"Profile too large.")
    try:
        r=evaluate_profile(profile,ROOT/"data/schemes.json")
        for x in r["results"]:x["scheme_name_mr"]=SCHEME_MAP[x["scheme_id"]][1]
        return r
    except (TypeError,ValueError,KeyError):raise HTTPException(422,"Check profile fields.")
@app.get("/api/weather/locations")
def locations():return [{k:g[k] for k in ("id","name","state","district","block","lat","lon")} for g in WEATHER]
@app.get("/api/weather/gp/{id}")
def gp(id:str):
    g=ident(GP.get(id))
    return {**g,"status":"current" if max(x["date"] for x in g["days"])>=today() else "historical","source":"Supplied GP downscaling output"}
@app.get("/api/weather/live")
async def live(lat:float=Query(ge=-90,le=90),lon:float=Query(ge=-180,le=180)):
    try:
        async with httpx.AsyncClient(timeout=15) as c:
            r=await c.get("https://api.open-meteo.com/v1/forecast",params={"latitude":lat,"longitude":lon,"daily":"temperature_2m_max,temperature_2m_min,precipitation_sum,precipitation_probability_max,wind_speed_10m_max","timezone":"Asia/Kolkata","forecast_days":7})
            r.raise_for_status();a=r.json()
            return {"data":a["daily"],"source":"Open-Meteo (not corrected by GP model)"}
    except (httpx.HTTPError,ValueError,KeyError):raise HTTPException(503,"Live forecast source is unavailable.")
@app.get("/api/news")
async def news(lang:Literal["en","mr"]="en",topic:Literal["all","market","schemes","weather"]="all"):
    try:return await get_news(lang,topic)
    except Exception:raise HTTPException(503,"Current agriculture news source is unavailable.")
class Market(BaseModel):
    crop:str
    quantity:float=Field(gt=0,le=1_000_000)
    lat:float=Field(ge=-90,le=90)
    lon:float=Field(ge=-180,le=180)
    rent:float=Field(gt=0,le=10000)
    vehicle:Literal["tractor","pickup","tempo","truck"]="pickup"
@app.post("/api/market/compare")
def market(p:Market):
    try:
        from .engines.market.profit_loss import calculate_net_profit
        frame=calculate_net_profit(p.crop,p.quantity,p.lat,p.lon,p.vehicle,"rented",rent_per_km=p.rent)
        rows=json.loads(frame.head(20).to_json(orient="records",date_format="iso"))
        return {"results":rows,"source":"MSAMB market data + AARTH transport estimator","note":"Net sale proceeds after estimated transport only; excludes growing, storage and other costs."}
    except ValueError as e:raise HTTPException(422,str(e))
    except Exception:
        log.exception("Market provider unavailable")
        raise HTTPException(503,"Live mandi data or route provider is unavailable.")
@app.post("/api/market/trend")
def trend(p:Market):
    try:
        import numpy as np
        import pandas as pd
        from .engines.market.market_trend_analysis import fetch_nearby_market_data
        if p.crop not in CROP_MAP:raise ValueError("Invalid crop")
        f=fetch_nearby_market_data(CROP_MAP[p.crop]["mr"],p.lat,p.lon)
        start=pd.Timestamp.today().normalize()-pd.Timedelta(days=6)
        f=f[f["Date"]>=start]
        daily=f.groupby("Date").agg({"Modal Price":"median","Arrival":"sum"}).sort_index()
        if len(daily)<3:return {"status":"insufficient","days":len(daily)}
        xs=np.arange(len(daily));p_slope=float(np.polyfit(xs,daily["Modal Price"],1)[0]);a_slope=float(np.polyfit(xs,daily["Arrival"],1)[0])
        signal="WAIT / MONITOR" if p_slope>5 and a_slope<0 else "CONSIDER SELLING" if p_slope<-5 and a_slope>0 else "MONITOR"
        return {"status":"ok","days":len(daily),"price_slope":p_slope,"arrival_slope":a_slope,"signal":signal,"series":[{"date":str(i.date()),"price":float(x["Modal Price"]),"arrival":float(x["Arrival"])} for i,x in daily.iterrows()],"note":"Historical signal, not a guaranteed future price."}
    except Exception:raise HTTPException(503,"Historical market prices are unavailable.")

@app.get("/api/assistant/status")
def assistant_status():
    config=assistant_ai.configuration()
    return {"advisory_configured":bool(config),"provider":config[0] if config else None}

@app.post("/api/assistant")
async def assistant(p:assistant_ai.Chat,authorization:str=Header(default="")):
    mr=p.lang=="mr"
    def reply(en,m,**kwargs):return {"reply":m if mr else en,**kwargs}
    route=assistant_ai.route_intent(p.text)
    if route=="news":
        try:
            a=await get_news(p.lang);items=a["items"][:3];titles="; ".join(x["title"] for x in items)
            if not items:return reply("No recent headlines were returned.","अलीकडील बातम्या मिळाल्या नाहीत.",navigate="news",mode="service",items=[])
            return reply("Recent agricultural news: "+titles,"अलीकडील कृषी बातम्या: "+titles,navigate="news",mode="service",items=items)
        except Exception:return reply("News is temporarily unavailable.","कृषी बातम्या सध्या उपलब्ध नाहीत.",navigate="news",mode="service")
    nav={
        "weather":("Opening weather forecasts.","हवामान सेवा उघडते."),
        "schemes":("Opening scheme eligibility.","योजना पात्रता उघडते."),
        "market":("Opening market intelligence.","बाजारभाव सेवा उघडते."),
        "marketplace":("Opening buyer requirements.","खरेदीदारांच्या मागण्या दाखवते."),
        "lots":("Opening your lots.","तुमचे लॉट दाखवते.")}
    if route in nav:return reply(*nav[route],navigate=route,mode="service")
    config=assistant_ai.configuration()
    if not config:
        return reply("Agricultural AI advice is not enabled on this server yet. I can still open weather, lots, buyers, markets, schemes and news.",
            "या सर्व्हरवर कृषी AI सल्ला अजून सुरू केलेला नाही. मी हवामान, लॉट, खरेदीदार, बाजारभाव, योजना आणि बातम्या उघडू शकते.",mode="unconfigured")
    # Public navigation remains available; model calls require a valid account to protect quotas.
    try:user=await asyncio.to_thread(auth.user,authorization)
    except HTTPException:
        return reply("Please sign in to ask me agricultural questions. You can still use navigation without signing in.",
            "कृषी प्रश्न विचारण्यासाठी कृपया लॉग इन करा. इतर सेवा लॉग इनशिवाय उघडता येतात.",mode="signin_required")
    try:
        await asyncio.to_thread(assistant_ai.reserve_request,user["id"])
        result=await assistant_ai.answer(p,config)
        return {"reply":result,"mode":"advisory"}
    except assistant_ai.BudgetExceeded:
        return reply("Today's AI question limit has been reached. Other FARMPik services are still available; please try again tomorrow.",
            "आजच्या AI प्रश्नांची मर्यादा पूर्ण झाली आहे. इतर FARMPik सेवा सुरू आहेत; उद्या पुन्हा प्रयत्न करा.",mode="limit")
    except assistant_ai.ModelUnavailable:
        return reply("The AI service is temporarily unavailable. Please try again later; market, weather, schemes, news and lot creation still work.",
            "AI सेवा सध्या उपलब्ध नाही. नंतर पुन्हा प्रयत्न करा; बाजारभाव, हवामान, योजना, बातम्या आणि लॉट तयार करण्याची सेवा सुरू आहे.",mode="unavailable")

@app.get("/api/assistant/voice/status")
def voice_status():
    return {"configured":voice.configured(),"model":voice.model_name(),"voice":voice.voice_name(),"languages":["en-IN","mr-IN"]}

@app.post("/api/assistant/voice")
async def sakhi_voice(p:voice.VoiceRequest,authorization:str=Header(default="")):
    if not voice.configured():raise HTTPException(503,"Sakhi cloud speech is not configured.")
    u=None
    if authorization:
        try:u=await asyncio.to_thread(auth.user,authorization)
        except HTTPException:raise HTTPException(401,"Sign in again for voice.")
    if not u and not voice.is_public(p):
        raise HTTPException(401,"Sign in for conversational voice.")
    cached=voice.lookup_public(p)
    if cached is not None:return Response(cached,media_type="audio/wav",headers={"Cache-Control":"no-store"})
    try:
        await asyncio.to_thread(voice.reserve,u["id"] if u else None)
        audio_bytes=await voice.synthesize(p)
        voice.save_public(p,audio_bytes)
        return Response(audio_bytes,media_type="audio/wav",headers={"Cache-Control":"no-store"})
    except assistant_ai.BudgetExceeded:raise HTTPException(429,"Sakhi voice daily limit reached.")
    except voice.VoiceUnavailable:raise HTTPException(503,"Sakhi voice is temporarily unavailable.")

from .market_compat import router as native_market_router
app.include_router(native_market_router)
app.mount("/",StaticFiles(directory=ROOT/"app",html=True),name="frontend")
