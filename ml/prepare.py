"""Prepare the audited Aswan + external POI dataset for place-category classification."""
from __future__ import annotations

import hashlib
import json
import re
import sys
from pathlib import Path

import pandas as pd

DEFAULT_WORKBOOK = Path(r"D:\College\GP\DataSets\final_datasets.xlsx")
TARGET_DIR = Path(__file__).parent / "data"

NON_POI_PATTERN = re.compile(
    r"gas station|watania|توكيل\s*سمسونج|مول\s*بلازا|عطارة|ستور\b|gaming|بوشينكي|"
    r"pharmacy|supermarket|hospital|school|محطة\s*مياه|لصيانة\s*الهواتف|malek'?s\s*bike",
    re.IGNORECASE,
)

CATEGORY_MAP = {
    "Cafe": "Food & Drink",
    "Restaurant": "Food & Drink",
    "Hotel": "Hotel",
    "Island": "Island",
    "Landmark": "Landmark",
}

ASWAN_STRUCTURED_COLS = [
    "budget_level", "suitable_for_students", "suitable_for_family", "suitable_for_kids",
    "suitable_for_elderly", "recommended_duration", "best_visit_time", "crowd_level",
    "historical", "nature", "photography", "local_recommendation",
]

OUTPUT_COLS = [
    "record_id", "place_name", "category", "context_text",
    "poi_latitude", "poi_longitude",
    "wheelchair_accessible", "requires_ticket", "indoor_outdoor",
    *ASWAN_STRUCTURED_COLS,
    "source",
]


def main() -> None:
    source = Path(sys.argv[1]) if len(sys.argv) > 1 else DEFAULT_WORKBOOK
    TARGET_DIR.mkdir(exist_ok=True)
    ext_path = TARGET_DIR / "external_pois.csv"
    if not ext_path.exists():
        raise FileNotFoundError(f"Missing frozen external snapshot: {ext_path}")

    sheet = "Aswan Recommendation Knowledge"
    book = pd.ExcelFile(source)
    rec = pd.read_excel(book, sheet_name=sheet)
    assert rec.google_place_id.is_unique and rec.record_id.is_unique

    poi_nav = (
        pd.read_excel(book, sheet_name="Aswan POIs & Navigation")
        .drop_duplicates("poi_place_id")[["poi_place_id", "poi_latitude", "poi_longitude", "address"]]
    )
    aswan = rec.merge(poi_nav, left_on="google_place_id", right_on="poi_place_id", how="left")
    aswan["address"] = aswan["address"].fillna("")

    audit_rows = []
    keep_indices = []
    for idx, row in aswan.iterrows():
        name = str(row["place_name"]).strip()
        orig_cat = row["category"]
        if NON_POI_PATTERN.search(name):
            audit_rows.append((row["record_id"], name, orig_cat, "REMOVED", "Non-tourism / non-POI entity"))
            continue
        new_cat = CATEGORY_MAP[orig_cat]
        if new_cat != orig_cat:
            audit_rows.append((row["record_id"], name, f"{orig_cat} -> {new_cat}", "CONSOLIDATED", "Merged Cafe & Restaurant into Food & Drink"))
        aswan.at[idx, "category"] = new_cat
        keep_indices.append(idx)

    audit_df = pd.DataFrame(audit_rows, columns=["record_id", "place_name", "change", "action", "reason"])
    audit_path = TARGET_DIR / "label_audit.csv"
    audit_df.to_csv(audit_path, index=False, lineterminator="\n")

    aswan_clean = aswan.loc[keep_indices].copy().reset_index(drop=True)
    aswan_clean["record_id"] = "aswan_" + aswan_clean["record_id"].astype(str)
    aswan_clean["context_text"] = aswan_clean["address"].astype(str)
    aswan_clean["source"] = "aswan"

    ext = pd.read_csv(ext_path)
    ext["category"] = ext["category"].map(CATEGORY_MAP)
    ext["context_text"] = ext["context_text"].fillna("")
    for col in ASWAN_STRUCTURED_COLS:
        ext[col] = "Unknown"

    combined = pd.concat([aswan_clean[OUTPUT_COLS], ext[OUTPUT_COLS]], ignore_index=True)
    combined["place_name"] = combined["place_name"].astype(str).str.strip()
    combined["context_text"] = combined["context_text"].fillna("").astype(str)
    combined = combined[combined["place_name"].str.len() > 0].reset_index(drop=True)

    out_path = TARGET_DIR / "places.csv"
    combined.to_csv(out_path, index=False, lineterminator="\n")

    manifest = {
        "source": source.name,
        "sha256": hashlib.sha256(source.read_bytes()).hexdigest(),
        "sheets": {name: len(pd.read_excel(book, sheet_name=name)) for name in book.sheet_names},
        "selected_sheet": sheet,
        "aswan_raw_rows": int(len(rec)),
        "aswan_removed_rows": int((audit_df["action"] == "REMOVED").sum()),
        "aswan_clean_rows": int(len(aswan_clean)),
        "external_snapshot": ext_path.name,
        "external_sha256": hashlib.sha256(ext_path.read_bytes()).hexdigest(),
        "external_rows": int(len(ext)),
        "external_provenance": {
            "OpenStreetMap Overpass API": "ODbL 1.0 (Egypt, MENA, Mediterranean POIs with non-target attributes)",
            "Wikidata SPARQL": "CC0 1.0 (Islands, Museums, Monuments, Hotels with coordinates & country)",
        },
        "taxonomy": sorted(combined["category"].unique().tolist()),
        "counts_by_source": combined.groupby(["source", "category"]).size().unstack(fill_value=0).to_dict(),
        "total_rows": int(len(combined)),
        "columns_used": OUTPUT_COLS,
        "missing": combined.isna().sum().to_dict(),
        "csv_sha256": hashlib.sha256(out_path.read_bytes()).hexdigest(),
        "audit_sha256": hashlib.sha256(audit_path.read_bytes()).hexdigest(),
    }
    (TARGET_DIR / "manifest.json").write_text(json.dumps(manifest, indent=2), encoding="utf8")
    print(f"Prepared {len(combined)} total rows ({len(aswan_clean)} Aswan + {len(ext)} External)")
    print(combined.groupby(["source", "category"]).size().unstack(fill_value=0))


if __name__ == "__main__":
    main()
