import os

import pandas as pd
from fastapi import FastAPI, HTTPException

VERSION = "1.4.0"

# loaded once at startup; the API cannot run without this file
CITIES = pd.read_csv("data/cities.csv")

app = FastAPI(title="City lookup API")


@app.get("/health")
def health():
    return {
        "status": "ok",
        "version": VERSION,
        "cities": len(CITIES),
        "maps_key_set": bool(os.environ.get("MAPS_API_KEY")),
    }


@app.get("/cities/{name}")
def city(name: str):
    rows = CITIES[CITIES["name"].str.lower() == name.lower()]
    if rows.empty:
        raise HTTPException(status_code=404, detail="city not found")
    return rows.iloc[0].to_dict()
