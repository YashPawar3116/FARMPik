"""Integration contract for Saee and Yash's original native market screens."""
import os, sys, tempfile, types, unittest
from unittest.mock import patch
import pandas as pd
from fastapi.testclient import TestClient
from backend.main import app

class NativeMarketContract(unittest.TestCase):
    def setUp(self):
        self.temp=tempfile.TemporaryDirectory()
        self.env=patch.dict(os.environ,{"DATABASE_URL":"","DATABASE_PATH":self.temp.name+"/test.db"})
        self.env.start()
        self.client=TestClient(app)
        self.client.__enter__()
    def tearDown(self):
        self.client.__exit__(None,None,None)
        self.env.stop()
        self.temp.cleanup()
    def test_health_and_workspace(self):
        self.assertEqual(self.client.get("/health").json()["status"],"ok")
        self.assertEqual(self.client.get("/api/health").json()["status"],"ok")
        self.assertEqual(self.client.get("/?module=assistant&lang=mr").status_code,200)
        self.assertEqual(self.client.get("/brand/crops/onion.webp").status_code,200)
    def test_location_coverage(self):
        travel=types.ModuleType("backend.ProfitLoss.travel_expense")
        travel.load_apmc_data=lambda:pd.DataFrame([{"latitude":18.52,"longitude":73.85,"apmc_name":"Pune"}])
        travel.haversine=lambda *args: 3.79 if args[0]==18.52 else 200
        with patch.dict(sys.modules,{travel.__name__:travel}):
            r=self.client.post("/api/v1/markets/location-check",json={"latitude":18.52,"longitude":73.85})
            self.assertEqual(r.status_code,200);self.assertEqual(r.json()["nearest_apmc"],"Pune")
            self.assertEqual(self.client.post("/api/v1/markets/location-check",json={"latitude":10,"longitude":73.85}).status_code,422)
    def test_original_market_response(self):
        profit=types.ModuleType("backend.ProfitLoss.profit_loss")
        travel=types.ModuleType("backend.ProfitLoss.travel_expense")
        def calculate(**kwargs):
            self.assertEqual(kwargs["crop_en"],"Onion")
            self.assertEqual(kwargs["quantity_quintal"],50)
            return pd.DataFrame([{"apmc_name":"Pune","district":"Pune","latitude":18.52,"longitude":73.85,"distance_km":5.2,
                "route_duration_min":15,"price_per_quintal_rs":2000,"transport_cost_avg_rs":1000,"net_profit_avg_rs":99000}])
        profit.calculate_net_profit=calculate
        travel.get_road_route=lambda *args:{"path_latlng":[[18.51,73.84],[18.52,73.85]]}
        with patch.dict(sys.modules,{travel.__name__:travel,profit.__name__:profit}):
            r=self.client.post("/api/v1/markets/compare",json={"crop":"Onion","quantity_quintals":50,"latitude":18.51,
                "longitude":73.84,"vehicle_type":"Tractor","ownership":"Own","mileage_kmpl":5})
            self.assertEqual(r.status_code,200);self.assertEqual(r.json()["markets"][0]["net_profit_avg_rs"],99000)
            self.assertEqual(len(r.json()["markets"][0]["route_path"]),2)
            self.assertTrue(r.json()["fetched_at"])
