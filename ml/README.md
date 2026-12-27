# Aswan place classification | Committee guide

Open **Committee.html** offline to try the model and present its results. Open **Aswan.html** to show the executed analysis without installing anything. **Aswan.ipynb** contains the same experiment with editable cells. Keep the folder together after extracting the ZIP.

## Research question and scope

A contributor enters a place name. Can a catalog editor suggest one of five types before the contributor fills in the remaining fields? This is supervised, five-class, single-label text classification. Each observation is one place. The label comes from the existing team spreadsheet. A human should confirm the suggestion. A restaurant and a café can occupy the same business.

The separate application recommender uses preference signals and Gemini. Its quality would require actual relevance judgments or interaction data, with a user-level or time-based split and ranking metrics such as Recall@K or NDCG@K. The 65.6% result below measures only category classification. The trained pipeline runs in the local demonstration and Python CLI. It has not been deployed to the app or used to rewrite the catalog.

## Source and audit

The supplied workbook `final_datasets.xlsx` has three sheets.

| Sheet | Rows | Decision |
|---|---:|---|
| Aswan POIs & Navigation | 1,930 | Repeated navigation relationships can duplicate a venue. Excluded. |
| Aswan Transit System & Fares | 201 | Transit routes and fare records answer a different question. Excluded. |
| Aswan Recommendation Knowledge | 1,087 | One unique place ID per row with an existing category. Selected. |

The original workbook stays in the team's DataSets folder. Its SHA-256, sheet counts, original fields and missing-value counts are in `data/manifest.json`. The reduced UTF-8 snapshot `data/places.csv` is sufficient to repeat training. It retains record_id for auditing, place_name as the only model input, category as the target and tags for inspection. Exclude tags from training because they may repeat the answer. No raw provider identifiers, chat logs, visitor profiles, or external training datasets are required. Verify redistribution rights before sharing the team data outside the project. The workbook alone does not establish who assigned each label or how each label was checked.

All 1,087 records have a name and category. There are 1,077 distinct raw names and 1,074 groups after Unicode normalization, case folding, and removing punctuation, spaces and combining marks. One normalized group has conflicting labels. Keep the records, since different places can share a name, but prevent any group from crossing a split. This cannot detect every transliteration or alias.

## Method

1. Fix seed 42. Reserve the first of five stratified grouped folds for testing. The resulting partition contains 869 development rows and 218 test rows. See `artifacts/splits.csv`. A validation fold of -1 denotes a test row.
2. On the development set alone, run four stratified grouped validation folds with seed 43. Fit every pipeline from scratch per fold. The vocabulary, document frequencies and class weights never use the validation or test rows for fitting.
3. Convert original names to lowercase, strip Unicode accents and use character sequences of length 2–5 within space-padded words. Character fragments can capture prefixes, suffixes and spelling patterns across scripts. Keep fragments observed in at least two training names. Apply log-scaled term frequency, smoothed inverse document frequency and L2 normalization. A fragment repeated in many names contributes less than a distinctive one.
4. Compare a majority rule, balanced logistic regression (C = 4), and balanced linear support vector machines (C = 0.5 and 2). Class weighting increases the cost of errors on smaller classes. LinearSVC learns one linear decision function per class against the others with L2 regularization and squared hinge loss. A larger C penalizes mistakes more strongly. The highest decision score wins. Scores are not probabilities.
5. Select the highest mean macro F1 on the four validation folds. F1 is the harmonic mean of precision and recall. Macro F1 averages the class scores equally. Refit the selected pipeline on all 869 development names and keep this evaluated model unchanged.

| Candidate | Validation accuracy | Macro F1 ± fold SD |
|---|---:|---:|
| Majority | 41.43% | 0.1172 ± 0.0010 |
| Logistic regression | 71.24% | 0.6333 ± 0.0391 |
| Linear SVM, C = 0.5 | 70.66% | 0.6290 ± 0.0558 |
| Linear SVM, C = 2 | 70.89% | 0.6357 ± 0.0354 |

Logistic regression had slightly higher mean accuracy. The SVM won by the preselected macro F1 rule. The small difference relative to fold variability gives little evidence of a consistent advantage. Fold scores are in `artifacts/validation.csv`.

## Held-out results

The model classified 143 of 218 names correctly, **65.60% accuracy**. Always choosing Café gets 91 correct (41.74%). The absolute gain is 52 correct names, or 23.85 percentage points before rounding. Macro F1 was 0.608 and weighted F1 was 0.654. Resampling held-out name groups with replacement 2,000 times produced a 95% percentile accuracy interval of 59.36–71.82%. This describes variation among the observed test groups with a fixed model. It excludes training variation and differences in future populations.

| Class | Train | Test | Correct | Precision | Recall | F1 |
|---|---:|---:|---:|---:|---:|---:|
| Cafe | 360 | 91 | 60 | .723 | .659 | .690 |
| Hotel | 193 | 48 | 32 | .667 | .667 | .667 |
| Island | 24 | 6 | 5 | .556 | .833 | .667 |
| Landmark | 49 | 13 | 4 | .444 | .308 | .364 |
| Restaurant | 243 | 60 | 42 | .609 | .700 | .651 |

Read the confusion matrix by row for the actual category and column for the prediction. Twenty cafés became restaurants and eleven restaurants became cafés. The name “Makani Restaurant” suggests Restaurant while the source labels it Cafe. Audit such cases with the team before correcting any labels. Only six islands reached the test set. A single error there changes recall by 16.7 percentage points.

The frozen model scored 52.75% when the experiment removed common explicit category words in English and Arabic from 96 of the 218 names. This stress test indicates reliance on useful but sometimes misleading words. The masking list is incomplete. Never force a category for an unknown business. More independently verified examples of landmarks, islands, Arabic spellings and ambiguous mixed-use venues are the priority before production use.

## Reproduce locally

Use Windows, Python 3.11.9, and a clean virtual environment. Package versions are pinned in `requirements.txt`. Node is only needed to rebuild and check the offline demo. The provided HTML files can be opened directly. Run these commands from this directory.

```powershell
py -3.11 -m venv .venv
$py = ".\.venv\Scripts\python.exe"
& $py -m pip install -r requirements.txt
# Optional when replacing the included snapshot from the source workbook
# & $py prepare.py "..\..\DataSets\final_datasets.xlsx"
& $py build_notebook.py
& $py predict.py "Nile View Hotel" "مطعم النيل"
& $py build_demo.py
```

The notebook builder converts the marked sections of `train.py` to notebook cells, runs them, and exports HTML. Run `Aswan.ipynb` with a Python kernel from the same environment if you prefer interactive work. The notebook assumes its working directory contains `data`. Keep edits to the training source in `train.py` to retain them across rebuilds. The printed SHA-256 identifies the saved model. A refit can produce different file bytes with equivalent predictions.

## Evidence and live demo

- `artifacts/place_category.joblib` contains preprocessing and fitted weights. Only load trusted files. The notebook reloads this pipeline and asserts prediction equality.
- `artifacts/metrics.json`, `confusion.png`, `confusion.csv`, `predictions.csv` and `errors.csv` record metrics, all 218 decisions, and all 75 mistakes. Use record_id to trace examples back to the workbook.
- `build_demo.py` exports the actual vocabulary, IDF values, coefficients and intercepts. It verifies that the JavaScript in `demo.js` agrees with Python on the top class for all 1,087 original names. This is a software parity check. The held-out accuracy still uses 218 examples.
- The committee page summarizes this experiment. Revisit its written interpretation and static validation table if retraining on different data.

## Three-minute presentation

1. **0:00–0:35** Explain that the editor receives only a name. Show the source counts and why you excluded IDs, tags and navigation duplicates.
2. **0:35–1:15** Demonstrate how the name becomes letter fragments. Explain group isolation and why islands count equally under macro F1.
3. **1:15–2:00** Compare 143 correct with 91 from the baseline. Point to the café and restaurant errors and the small island test set.
4. **2:00–2:40** Enter an Arabic name and an English name in Committee.html. Remove a category word. Show a failure honestly.
5. **2:40–3:00** Explain why human confirmation remains important and what data would be needed to evaluate personalization separately.
