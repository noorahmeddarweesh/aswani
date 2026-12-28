"""Local, offline category suggestions for catalog editors using the v2 Multimodal Ensemble."""
from __future__ import annotations

import sys
from pathlib import Path

import joblib
import numpy as np
import pandas as pd
import torch
from sentence_transformers import SentenceTransformer

if len(sys.argv) < 2:
    raise SystemExit('Supply one or more place names in quotes (optionally "name | context").')

bundle = joblib.load(Path(__file__).parent / "artifacts" / "place_category.joblib")
device = "cuda" if torch.cuda.is_available() else "cpu"
embedder = SentenceTransformer(bundle["embedder_name"], device=device)

rows = []
texts = []
raw_inputs = sys.argv[1:]
for item in raw_inputs:
    if "|" in item:
        name, ctx = [p.strip() for p in item.split("|", 1)]
    else:
        name, ctx = item.strip(), ""
    row = {
        "place_name": name,
        "context_text": ctx,
        "poi_latitude": 24.0908,
        "poi_longitude": 32.8998,
    }
    for col in bundle["cat_cols"]:
        row[col] = "Unknown"
    rows.append(row)
    texts.append(f"passage: {name} | {ctx}" if ctx else f"passage: {name}")

frame = pd.DataFrame(rows)
emb = embedder.encode(texts, batch_size=32, show_progress_bar=False, normalize_embeddings=True)
X_d = np.hstack([emb, bundle["pre_tab"].transform(frame)])
probs = (
    bundle["lgb_emb"].predict_proba(X_d)
    + bundle["mlp_emb"].predict_proba(X_d)
    + bundle["lgb_tf"].predict_proba(frame)
) / 3.0
preds = np.array(bundle["classes"])[np.argmax(probs, axis=1)]

for item, label, prob in zip(raw_inputs, preds, probs.max(axis=1)):
    print(f"{item} -> {label} ({prob:.1%})")
