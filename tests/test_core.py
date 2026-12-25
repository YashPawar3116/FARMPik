import os,tempfile,unittest,io
from datetime import datetime,timedelta
from zoneinfo import ZoneInfo
from unittest.mock import patch,AsyncMock
from fastapi.testclient import TestClient
from backend.main import app
from backend.news import parse_feed
from backend.matching import match
from PIL import Image

class Core(unittest.TestCase):
    def setUp(self):
        self.dir=tempfile.TemporaryDirectory()
        self.env=patch.dict(os.environ,{"DATABASE_PATH":self.dir.name+"/test.db","DATABASE_URL":""})
        self.env.start()
        self.client=TestClient(app);self.client.__enter__()
    def tearDown(self):
        self.client.__exit__(None,None,None);self.env.stop();self.dir.cleanup()
    def account(self,name,role="farmer"):
        r=self.client.post("/api/auth/register",json={"username":name,"name":name,"password":"TestPass123","role":role})
        self.assertEqual(r.status_code,201,r.text)
        x=r.json();return {"Authorization":"Bearer "+x["token"]},x["user"]
    def lot_data(self,partial=False):
        t=datetime.now(ZoneInfo("Asia/Kolkata")).date()
        d={"crop":"onion","quantity":50,"unit":"quintal","price":2500,"district":"Pune","village":"Baramati","from_date":t.isoformat(),"until":(t+timedelta(days=7)).isoformat(),"partial":partial}
        if partial:d["min_quantity"]=10
        return d
    def test_01_boot(self):
        self.assertEqual(self.client.get("/").status_code,200)
        self.assertEqual(self.client.get("/app.js").status_code,200)
        self.assertEqual(self.client.get("/api/health").json()["architecture"],"standalone")
    def test_02_auth(self):
        h,u=self.account("farmer1")
        self.assertEqual(self.client.get("/api/me",headers=h).json()["username"],"farmer1")
        self.assertEqual(self.client.post("/api/auth/register",json={"username":"farmer1","name":"Duplicate","password":"Another123","role":"farmer"}).status_code,409)
        self.assertEqual(self.client.post("/api/auth/login",json={"username":"farmer1","password":"wrongpass"}).status_code,401)
        self.assertEqual(self.client.patch("/api/me",json={"name":"Yash","district":"Pune"},headers=h).json()["district"],"Pune")
        self.client.post("/api/auth/logout",headers=h)
        self.assertEqual(self.client.get("/api/me",headers=h).status_code,401)
    def test_03_full_marketplace(self):
        hf,f=self.account("farmer1")
        hb,b=self.account("buyer01","buyer")
        hx,x=self.account("other01","farmer")
        lot=self.client.post("/api/lots",headers=hf,json=self.lot_data()).json();lid=lot["id"]
        self.assertEqual(lot["status"],"DRAFT")
        self.assertEqual(self.client.get("/api/lots",headers=hb).json(),[])
        self.assertEqual(self.client.post("/api/lots/"+lid+"/publish",headers=hx).status_code,404)
        self.assertEqual(self.client.post("/api/lots",headers=hb,json=self.lot_data()).status_code,403)
        self.assertEqual(self.client.post("/api/lots/"+lid+"/publish",headers=hf).json()["status"],"ACTIVE")
        item=self.client.get("/api/lots",headers=hb).json()[0]
        self.assertNotIn("lat",item)
        data=self.lot_data();req={k:data[k] for k in ("crop","quantity","unit","price","district","from_date","until")}
        self.assertEqual(self.client.post("/api/requirements",headers=hb,json=req).status_code,201)
        self.assertGreater(self.client.get("/api/matches/"+lid,headers=hf).json()[0]["score"],0)
        o=self.client.post("/api/offers",headers=hb,json={"lot_id":lid,"quantity_kg":5000,"price":2400})
        self.assertEqual(o.status_code,201,o.text);oid=o.json()["id"]
        self.assertEqual(self.client.post("/api/offers/"+oid+"/decision",headers=hx,json={"decision":"accept"}).status_code,403)
        self.assertEqual(self.client.post("/api/offers/"+oid+"/decision",headers=hf,json={"decision":"accept"}).json()["status"],"ACCEPTED")
        self.assertEqual(self.client.post("/api/offers/"+oid+"/decision",headers=hf,json={"decision":"accept"}).status_code,409)
        self.assertEqual(self.client.post("/api/lots/"+lid+"/sold",headers=hf).json()["status"],"SOLD")
        self.assertEqual(self.client.get("/api/offers",headers=hb).json()[0]["status"],"COMPLETED")
    def test_04_partial_and_images(self):
        hf,f=self.account("farmer1");hb,b=self.account("buyer01","buyer")
        lid=self.client.post("/api/lots",headers=hf,json=self.lot_data(True)).json()["id"]
        blob=io.BytesIO();Image.new("RGB",(20,20),"green").save(blob,"PNG")
        img=self.client.post("/api/lots/"+lid+"/evidence",headers=hf,files={"file":("test.png",blob.getvalue(),"image/png")})
        self.assertEqual(img.status_code,201,img.text)
        eid=img.json()["id"];self.assertEqual(self.client.get("/api/evidence/"+eid,headers=hb).status_code,403)
        self.client.post("/api/lots/"+lid+"/publish",headers=hf)
        self.assertEqual(self.client.get("/api/evidence/"+eid,headers=hb).status_code,200)
        oid=self.client.post("/api/offers",headers=hb,json={"lot_id":lid,"quantity_kg":2000,"price":2400}).json()["id"]
        self.client.post("/api/offers/"+oid+"/decision",headers=hf,json={"decision":"accept"})
        self.assertEqual(self.client.post("/api/lots/"+lid+"/sold",headers=hf).json()["status"],"ACTIVE")
        self.assertEqual(self.client.get("/api/lots/mine",headers=hf).json()[0]["quantity_kg"],3000)
        self.assertEqual(self.client.get("/api/lots/mine",headers=hf).json()[0]["quantity"],30)
    def test_05_invalid_lot(self):
        h,_=self.account("farmer1");d=self.lot_data(True);d["min_quantity"]=1000
        self.assertEqual(self.client.post("/api/lots",headers=h,json=d).status_code,422)
        self.assertEqual(self.client.post("/api/lots",json=self.lot_data()).status_code,401)
    def test_06_schemes(self):
        self.assertEqual(len(self.client.get("/api/schemes").json()),127)
        r=self.client.post("/api/schemes/check",json={"district":"Pune","preferred_language":"mr"})
        self.assertEqual(r.status_code,200,r.text);self.assertEqual(r.json()["count"],127)
    def test_07_weather(self):
        g=self.client.get("/api/weather/locations").json();self.assertEqual(len(g),498)
        p=self.client.get("/api/weather/gp/"+g[0]["id"]).json()
        self.assertEqual(len(p["days"]),7)
        current=datetime.now(ZoneInfo("Asia/Kolkata")).date().isoformat()
        self.assertEqual(p["status"],"historical" if max(x["date"] for x in p["days"])<current else "current")
    def test_08_news_and_navigation(self):
        fixture={"items":[{"title":"Fixture headline","source":"Test publisher","url":"https://example.org/news","published_at":None}]}
        with patch("backend.main.get_news",new=AsyncMock(return_value=fixture)):
            self.assertEqual(self.client.get("/api/news?lang=mr").json(),fixture)
            a=self.client.post("/api/assistant",json={"text":"कृषी बातम्या","lang":"mr"}).json()
            self.assertEqual(a["navigate"],"news");self.assertIn("Fixture headline",a["reply"])
        for text,page in [("weather","weather"),("योजना","schemes"),("बाजारभाव","market")]:
            self.assertEqual(self.client.post("/api/assistant",json={"text":text,"lang":"mr"}).json()["navigate"],page)
    def test_09_cors(self):
        r=self.client.options("/api/health",headers={"Origin":"https://appassets.androidplatform.net","Access-Control-Request-Method":"GET"})
        self.assertEqual(r.status_code,200)
    def test_10_rss(self):
        sample=b'<rss><channel><item><title>Test</title><link>https://example.org/test</link><source>Example</source><pubDate>Fri, 25 Dec 2026 10:00:00 GMT</pubDate></item></channel></rss>'
        self.assertEqual(parse_feed(sample)[0]["title"],"Test")
        with self.assertRaises(ValueError):parse_feed(b'<!DOCTYPE rss><rss/>')
