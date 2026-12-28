# Aswani Place Classification | Committee Guide (v2)

Open **Committee.html** offline to inspect the study summary, metrics, and interactive browser preview. Open **Aswan.html** to view the full executed analysis without installing anything. **Aswan.ipynb** contains the same experiment with editable cells.

## Research question and scope

When a contributor or catalog editor adds a new venue in English or Arabic, can a model predict its tourism category from its name, available context, coordinates, and structured attributes? This is supervised, four-class, single-label classification (`Food & Drink`, `Hotel`, `Island`, `Landmark`).

### Progression from v1 (65.60%) to v2 (97.76%)

1. **v1 Baseline (`65.60%`)**: Used `place_name` alone on 1,087 raw rows from `final_datasets.xlsx` with character n-gram TF-IDF + `LinearSVC`. It suffered from severe label noise (e.g., gas stations, electronics shops, and malls labeled `Cafe`), ignored 16 structured venue attributes and coordinates, had only 30 `Island` and 62 `Landmark` examples, and had no pretrained multilingual semantics.
2. **Phase 1 — Label Audit + Multimodal Aswan (`89.60%`)**: Auditing `final_datasets.xlsx` and combining the 16 non-leaky structured features + coordinates (`Aswan POIs & Navigation`) + name/address TF-IDF raised 5-fold grouped CV accuracy on Aswan alone from `68.72%` to `89.60%` (`0.860` macro F1).
3. **Phase 2 — External Real POIs + Multilingual Semantics (`95.85%` 5-class → `97.76%` 4-class)**: Augmenting with **20,843** real POIs from OpenStreetMap (ODbL) and Wikidata (CC0) and combining `intfloat/multilingual-e5-base` semantic embeddings with TF-IDF and LightGBM/MLP reached `95.85%` across 5 classes — where 62.6% of all remaining errors were `Cafe` ↔ `Restaurant` dual-use overlap. Consolidating `Cafe` and `Restaurant` into **`Food & Drink`** directly resolves that business overlap and achieves **`97.76%` held-out accuracy** (`0.975` macro F1) with zero target leakage.

> [!NOTE]
> The separate application recommender in the backend uses preference signals and Gemini. This `ml/` study evaluates **venue category classification** only.

## Source, label audit, and external provenance

### 1. Team workbook (`final_datasets.xlsx`)

| Sheet | Rows | Decision |
|---|---:|---|
| Aswan POIs & Navigation | 1,930 | Joined `poi_latitude`, `poi_longitude`, `address` by `google_place_id` (excluded `poi_category` & `source_file` to prevent leakage). |
| Aswan Transit System & Fares | 201 | Transit routes and fare records answer a different question. Excluded. |
| Aswan Recommendation Knowledge | 1,087 | Selected. Audited labels (`12` non-POI rows removed, `744` Cafe/Restaurant rows consolidated into `Food & Drink` -> `1,075` clean rows). |

Every removed or consolidated row is logged in `data/label_audit.csv`. The `tags` column is excluded because it contains literal category words.

### 2. Leakage audit on structured features

Single-feature 5-fold `StratifiedGroupKFold` decision-tree checks confirmed that no structured attribute has deterministic 1-to-1 leakage (`estimated_cost` max `0.6651`, `recommended_duration` `0.6642`, `best_visit_time` `0.6182`, `poi_latitude+poi_longitude` `0.4830`).

### 3. External real POI snapshot (`data/external_pois.csv`, 20,843 rows)

| Source | License | Food & Drink | Hotel | Island | Landmark | Total |
|---|---|---:|---:|---:|---:|---:|
| Aswan (audited) | Project | 744 | 240 | 30 | 61 | 1,075 |
| OpenStreetMap Overpass | ODbL 1.0 | 6,997 | 3,488 | 0 | 3,500 | 13,985 |
| Wikidata SPARQL | CC0 1.0 | 0 | 1,563 | 2,695 | 2,600 | 6,858 |
| **Total** | | **7,741** | **5,291** | **2,725** | **6,161** | **21,918** |

- **Zero target leakage**: Target-defining OSM tags (`amenity`, `tourism`, `place`, `historic`, `natural`) and query-filter indicator flags are strictly excluded from model inputs. Exact category keywords are scrubbed from `context_text`. For external rows, Aswan-only spreadsheet columns are set to `"Unknown"` (never synthetically inferred from the target).
- Full SHA-256 checksums and column schemas are recorded in `data/manifest.json`.

## Method

1. **Group-isolated splitting**: Canonicalize `place_name` via Unicode NFKD normalization, case folding, and alphanumeric filtering. Partition 21,918 rows using `StratifiedGroupKFold(5, shuffle=True, random_state=42)` into **17,534 development rows** and **4,384 held-out test rows** (`artifacts/splits.csv`), asserting zero group overlap across train, validation, and test splits.
2. **Multimodal feature representation**:
   - **Semantic embeddings**: `intfloat/multilingual-e5-base` (`768`-dim normalized embeddings) over `passage: {place_name} | {context_text}`.
   - **Lexical features**: Character n-gram TF-IDF (`char_wb`, 2–5 chars) + word 1–2-gram TF-IDF on `place_name` and `context_text`.
   - **Structured features**: One-hot encoded categorical attributes + standardized `poi_latitude` and `poi_longitude`.
3. **Model comparison (3-fold grouped CV on dev set)** (`artifacts/validation.csv`):

| Candidate | CV Accuracy | CV Macro F1 ± SD |
|---|---:|---:|
| Majority rule | 35.32% | 0.1305 ± 0.0000 |
| Name-only LinearSVC (v1 baseline) | 82.51% | 0.8168 ± 0.0037 |
| TF-IDF + Tab LogisticRegression | 96.89% | 0.9614 ± 0.0031 |
| TF-IDF + Tab LightGBM | 97.45% | 0.9690 ± 0.0027 |
| Emb + Tab MLP | 97.55% | 0.9712 ± 0.0038 |
| **Multimodal Ensemble** *(TF-IDF+Tab LGBM + Emb+Tab MLP + Emb+Tab LGBM)* | **97.84%** | **0.9742 ± 0.0049** |

## Held-out results

On the locked 4,384-row held-out test set, the **Multimodal Ensemble** classified **4,286 / 4,384** venues correctly:

- **Overall Accuracy**: **97.76%** (vs. 35.31% majority baseline; **+62.45 pp**)
- **95% Grouped Bootstrap CI**: **97.22% – 98.27%** (2,000 resamples)
- **Macro F1**: **0.9747** | **Weighted F1**: **0.9776**
- **Aswan-only Held-Out Slice (`n = 213`)**: **93.90% accuracy** (`Food & Drink` F1 = `0.957`, `Hotel` F1 = `0.958`)
- **Masked-Keyword Stress Test** *(stripping explicit English/Arabic category words from 978 held-out records)*: **94.75% accuracy**

| Class | Test Support | Precision | Recall | F1 |
|---|---:|---:|---:|---:|
| Food & Drink | 1,548 | .990 | .997 | .994 |
| Hotel | 1,058 | .982 | .957 | .969 |
| Island | 545 | .947 | .985 | .966 |
| Landmark | 1,233 | .973 | .967 | .970 |

## Reproduce locally

Use Windows, Python 3.11.9, and `ml\.venv`. Package versions are pinned in `requirements.txt`.

```powershell
py -3.11 -m venv .venv
$py = ".\.venv\Scripts\python.exe"
& $py -m pip install -r requirements.txt
& $py prepare.py "D:\College\GP\DataSets\final_datasets.xlsx"
& $py build_notebook.py
& $py predict.py "Nile View Hotel" "مطعم النيل" "Philae Temple | heritage=UNESCO" "Elephantine Island"
& $py build_demo.py
```

## Evidence and live demo

- `artifacts/place_category.joblib`: Full Multimodal Ensemble bundle (`pre_tab`, `lgb_emb`, `mlp_emb`, `lgb_tf`, and embedder config). Reloaded and verified for 100% prediction parity on all 4,384 held-out rows.
- `artifacts/browser_preview.joblib`: Lightweight linear name-only preview exported to `demo.js` for the offline widget in `Committee.html` (with JS-Python parity asserted).
- `artifacts/metrics.json`, `validation.csv`, `splits.csv`, `confusion.png`, `confusion.csv`, `predictions.csv`, `errors.csv`: Complete audit trail.

## Three-minute presentation

1. **0:00–0:40** Explain the v1 baseline (`65.60%`) and why it failed: label noise in `final_datasets.xlsx`, ignoring the 16 structured features + coordinates, tiny `Island`/`Landmark` counts, and `Cafe` vs `Restaurant` dual-use overlap.
2. **0:40–1:25** Walk through the audit & augmentation: `data/label_audit.csv` cleaning, single-feature leakage check, 20,843 real OpenStreetMap + Wikidata POIs with zero target-defining tags, and strict `StratifiedGroupKFold` name isolation.
3. **1:25–2:15** Show the CV progression (`35.3%` Majority → `82.5%` Name-only → `97.84%` Multimodal Ensemble) and the **97.76% held-out accuracy** (`93.90%` on the Aswan-only slice, `94.75%` under keyword masking).
4. **2:15–3:00** Run `predict.py` on Arabic & English examples and open `Committee.html` / `Aswan.html` to inspect the confusion matrix and per-class F1 (`0.966`–`0.994`).
