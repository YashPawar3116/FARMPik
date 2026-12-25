"""New account-independent, transparent matching based on AARTH's crop/date/quantity/price constraints."""
from datetime import datetime
from zoneinfo import ZoneInfo
from math import sin,cos,asin,sqrt,radians
UNIT={"kg":1,"quintal":100,"ton":1000}
def kg(q,unit):return q*UNIT[unit]
def distance(a,b):
    if any(x is None for x in (a.get("lat"),a.get("lon"),b.get("lat"),b.get("lon"))):return None
    x,y,u,v=map(radians,[a["lat"],a["lon"],b["lat"],b["lon"]])
    return 6371*2*asin(min(1,sqrt(sin((u-x)/2)**2+cos(x)*cos(u)*sin((v-y)/2)**2)))
def match(lot,req):
    if lot["crop"]!=req["crop"] or lot["status"]!="ACTIVE" or req["status"]!="ACTIVE":return None
    if lot.get("variety") and req.get("variety") and lot["variety"].casefold()!=req["variety"].casefold():return None
    if lot["until"]<req["from_date"] or req["until"]<lot["from_date"]:return None
    if lot["until"]<datetime.now(ZoneInfo("Asia/Kolkata")).date().isoformat() or req["until"]<datetime.now(ZoneInfo("Asia/Kolkata")).date().isoformat():return None
    available=lot["quantity_kg"];wanted=kg(req["quantity"],req["unit"])
    if wanted>available and not req.get("partial"):return None
    if available>wanted and not lot.get("partial"):return None
    if lot.get("min_quantity") and min(available,wanted)<kg(lot["min_quantity"],lot["unit"]):return None
    if lot["price"]>req["price"] and not lot.get("negotiable"):return None
    d=distance(lot,req);q=min(available,wanted)/max(available,wanted)
    price=min(1,req["price"]/max(lot["price"],1));loc=1/(1+d/50) if d is not None else (.7 if lot["district"].casefold()==req["district"].casefold() else .35)
    grade=1 if req.get("grade") and lot.get("grade")==req.get("grade") else .55 if req.get("grade") else 1
    score=100*(.35*price+.25*q+.2*loc+.1*grade+.1*(1 if not req.get("variety") or lot.get("variety") else .5))
    return {"score":round(score,1),"distance_km":round(d,1) if d is not None else None,"quantity_kg":min(available,wanted),"price_compatible":lot["price"]<=req["price"],"quantity_fit":round(q*100,1)}
