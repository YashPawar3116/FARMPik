"""HTTP adapter for the existing ProfitLoss calculation engine.

Run from the repository root: uvicorn backend.api:app --host 0.0.0.0 --port 8000
"""
from __future__ import annotations

import asyncio
import logging
from datetime import datetime, timezone
from math import isfinite

from fastapi import APIRouter, HTTPException
from pydantic import BaseModel, Field


logger = logging.getLogger(__name__)


class LocationCoverageRequest(BaseModel):
    latitude: float = Field(ge=-90, le=90)
    longitude: float = Field(ge=-180, le=180)


class CompareRequest(BaseModel):
    crop: str
    quantity_quintals: float = Field(gt=0, le=10000)
    latitude: float = Field(ge=-90, le=90)
    longitude: float = Field(ge=-180, le=180)
    vehicle_type: str
    ownership: str
    mileage_kmpl: float | None = Field(default=None, gt=0)
    fuel_type: str | None = "diesel"
    rent_per_km: float | None = Field(default=None, gt=0)


router = APIRouter()

@router.get("/health")
def legacy_health():
    return {"status": "ok", "service": "FARMPik API"}

@router.post("/api/v1/markets/location-check")
def check_market_location(request: LocationCoverageRequest):
    try:
        from .ProfitLoss.travel_expense import haversine, load_apmc_data
        apmcs = load_apmc_data()
        distances = apmcs.apply(
            lambda row: haversine(
                request.latitude,
                request.longitude,
                row["latitude"],
                row["longitude"],
            ),
            axis=1,
        )
        nearest_index = distances.idxmin()
        nearest_distance = float(distances.loc[nearest_index])
        nearest_name = str(apmcs.loc[nearest_index, "apmc_name"])
    except Exception as exc:
        raise HTTPException(
            status_code=503,
            detail="Could not verify this location against the market data.",
        ) from exc

    if nearest_distance > 180:
        raise HTTPException(
            status_code=422,
            detail=(
                "Device location is outside the supported Maharashtra market "
                "region. The previous farm location was kept."
            ),
        )
    return {"nearest_apmc": nearest_name, "distance_km": nearest_distance}


@router.post("/api/v1/markets/compare")
async def compare_markets(request: CompareRequest):
    try:
        from .ProfitLoss.profit_loss import calculate_net_profit
        from .ProfitLoss.travel_expense import get_road_route
        result = await asyncio.to_thread(
            calculate_net_profit,
            crop_en=request.crop,
            quantity_quintal=request.quantity_quintals,
            farmer_lat=request.latitude,
            farmer_lon=request.longitude,
            vehicle_type=request.vehicle_type,
            ownership=request.ownership,
            mileage_kmpl=request.mileage_kmpl,
            fuel_type=request.fuel_type,
            rent_per_km=request.rent_per_km,
            include_route_geometry=False,
        )
        records = result.to_dict(orient="records")
        route_semaphore = asyncio.Semaphore(2)
        route_indices = []
        if records:
            nearest_index = min(
                range(len(records)),
                key=lambda index: float(
                    records[index].get("distance_km", float("inf"))
                ),
            )
            for index in (0, nearest_index, *range(len(records))):
                if index not in route_indices:
                    route_indices.append(index)
                if len(route_indices) == 3:
                    break

        async def route_geometry(row):
            async with route_semaphore:
                route = await asyncio.to_thread(
                    get_road_route,
                    request.latitude,
                    request.longitude,
                    float(row["latitude"]),
                    float(row["longitude"]),
                )
            path = route.get("path_latlng", []) if route else []
            if not path:
                logger.warning(
                    "Road geometry unavailable for APMC %s",
                    row.get("apmc_code", row.get("apmc_name")),
                )
            return path

        selected_paths = await asyncio.gather(
            *(route_geometry(records[index]) for index in route_indices)
        )
        route_paths = [[] for _ in records]
        for index, path in zip(route_indices, selected_paths):
            route_paths[index] = path
    except (ValueError, RuntimeError) as exc:
        raise HTTPException(status_code=422, detail=str(exc)) from exc
    except Exception as exc:
        raise HTTPException(status_code=503, detail="Live market service is temporarily unavailable.") from exc

    markets = []
    for row, route_path in zip(records, route_paths):
        row["route_path"] = route_path

        def json_value(value):
            if hasattr(value, "item"):
                value = value.item()
            if isinstance(value, dict):
                return {key: json_value(item) for key, item in value.items()}
            if isinstance(value, list):
                return [json_value(item) for item in value]
            return value

        clean = {key: json_value(value) for key, value in row.items()}
        if all(not isinstance(value, float) or isfinite(value) for value in clean.values()):
            markets.append(clean)
    if not markets:
        raise HTTPException(status_code=422, detail="No live price data was returned for this selection.")
    return {"markets": markets, "fetched_at": datetime.now(timezone.utc).isoformat()}
