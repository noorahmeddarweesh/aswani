"""
scripts/seed_recommendation_data.py
────────────────────────────────────
Import the "Aswan Recommendation Knowledge" sheet from final_datasets.xlsx
into the place_recommendation_data table.

Usage:
    cd backend
    python -m scripts.seed_recommendation_data --file ../../DataSets/final_datasets.xlsx

Requires openpyxl: pip install openpyxl
"""
from __future__ import annotations

import argparse
import sys
from uuid import NAMESPACE_URL, uuid5
from pathlib import Path

# Ensure the backend package is importable
sys.path.insert(0, str(Path(__file__).resolve().parent.parent))

import openpyxl
from sqlalchemy import select

from app.db.models import Place, PlaceRecommendationData
from app.db.session import SessionLocal


def _yes_no(val) -> bool:
    if val is None:
        return False
    return str(val).strip().lower() == "yes"


def _parse_tags(val) -> list[str]:
    if not val:
        return []
    return [t.strip() for t in str(val).split(",") if t.strip()]


def _parse_cost(val) -> int:
    if val is None:
        return 0
    try:
        return int(float(val))
    except (ValueError, TypeError):
        return 0


def seed(file_path: str, sheet_name: str = "Aswan Recommendation Knowledge") -> None:
    wb = openpyxl.load_workbook(file_path, read_only=True)
    ws = wb[sheet_name]

    rows = list(ws.iter_rows(values_only=True))
    header = rows[0]
    data_rows = rows[1:]
    print(f"Found {len(data_rows)} rows in '{sheet_name}'")

    col = {name: i for i, name in enumerate(header)}

    db = SessionLocal()
    try:
        navigation = wb["Aswan POIs & Navigation"].values
        keys = next(navigation)
        pois = {poi["poi_place_id"]: poi for values in navigation
                if (poi := dict(zip(keys, values))).get("poi_place_id")}
        existing = {r.google_place_id: r for r in db.scalars(select(PlaceRecommendationData))}
        places = {p.id: p for p in db.scalars(select(Place))}
        seen = set()
        created = 0

        for row in data_rows:
            place_name = str(row[col["place_name"]] or "").strip()
            if not place_name:
                continue

            google_place_id = str(row[col["google_place_id"]] or "").strip() or None

            if not google_place_id or google_place_id in seen:
                raise ValueError(f"Missing or duplicate Google place ID for {place_name}")
            seen.add(google_place_id)
            poi = pois[google_place_id]
            lat, lng = float(poi["poi_latitude"]), float(poi["poi_longitude"])
            if not (-90 <= lat <= 90 and -180 <= lng <= 180):
                raise ValueError(f"Invalid coordinates for {place_name}")
            address = str(poi["address"] or "").strip()[:500]
            rec = existing.get(google_place_id)
            if rec is None:
                rec = PlaceRecommendationData(
                    google_place_id=google_place_id,
                    place_name=place_name,
                    category=str(row[col["category"]] or "").strip(),
                    budget_level=str(row[col["budget_level"]] or "Medium").strip(),
                    estimated_cost=_parse_cost(row[col["estimated_cost"]]),
                    suitable_for_students=_yes_no(row[col["suitable_for_students"]]),
                    suitable_for_family=_yes_no(row[col["suitable_for_family"]]),
                    suitable_for_kids=_yes_no(row[col["suitable_for_kids"]]),
                    suitable_for_elderly=_yes_no(row[col["suitable_for_elderly"]]),
                    wheelchair_accessible=str(row[col["wheelchair_accessible"]] or "No").strip(),
                    recommended_duration=str(row[col["recommended_duration"]] or "1 Hour").strip(),
                    best_visit_time=str(row[col["best_visit_time"]] or "Anytime").strip(),
                    crowd_level=str(row[col["crowd_level"]] or "Medium").strip(),
                    indoor_outdoor=str(row[col["indoor_outdoor"]] or "Both").strip(),
                    requires_ticket=_yes_no(row[col["requires_ticket"]]),
                    historical=_yes_no(row[col["historical"]]),
                    nature=_yes_no(row[col["nature"]]),
                    photography_rating=str(row[col["photography"]] or "Good").strip(),
                    local_recommendation=_yes_no(row[col["local_recommendation"]]),
                    tags=_parse_tags(row[col["tags"]]),
                )
                db.add(rec)
            if rec.latitude is None or rec.longitude is None:
                rec.latitude, rec.longitude = lat, lng
            rec.address = rec.address or address
            if not rec.place_id:
                # Names are not unique. Keep stable IDs across repeated imports.
                place_id = "poi-" + uuid5(NAMESPACE_URL, google_place_id).hex
                if place_id not in places:
                    category = {"Restaurant": "food", "Cafe": "food",
                                "Island": "nature", "Hotel": "hotel"}.get(
                        rec.category, "history" if rec.historical else "nature" if rec.nature else "activities"
                    )
                    place = Place(
                        id=place_id, name_en=rec.place_name, name_ar=rec.place_name,
                        category=category, label_en=rec.category, label_ar=rec.category,
                        location_en=address[:200], location_ar=address[:200],
                    )
                    places[place_id] = place
                    db.add(place)
                    created += 1
                rec.place = places[place_id]

        db.flush()
        print(f"Matched {len(seen)} recommendations, created {created} places")
        db.commit()

    finally:
        db.close()
        wb.close()


if __name__ == "__main__":
    parser = argparse.ArgumentParser(description="Seed recommendation knowledge base")
    parser.add_argument(
        "--file", required=True,
        help="Path to final_datasets.xlsx",
    )
    parser.add_argument(
        "--sheet", default="Aswan Recommendation Knowledge",
        help="Sheet name to read",
    )
    args = parser.parse_args()
    seed(args.file, args.sheet)
