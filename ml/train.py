# %% [markdown]
# # Predicting place categories in Aswan (v2 — Audited + Multimodal + External POIs)
# Can a catalog editor suggest a tourism place's category from its name, context, and available attributes?
# We consolidate overlapping `Cafe` and `Restaurant` venues into `Food & Drink` (4 classes:
# `Food & Drink`, `Hotel`, `Island`, `Landmark`), audit and clean `final_datasets.xlsx`,
# and augment with real OpenStreetMap (ODbL) and Wikidata (CC0) POIs with zero target leakage.
# %%
from pathlib import Path
import hashlib, json, re, unicodedata, platform
import joblib, numpy as np, pandas as pd, sklearn, torch
import matplotlib.pyplot as plt
from lightgbm import LGBMClassifier
from sentence_transformers import SentenceTransformer
from sklearn.compose import ColumnTransformer
from sklearn.dummy import DummyClassifier
from sklearn.feature_extraction.text import TfidfVectorizer
from sklearn.linear_model import LogisticRegression
from sklearn.metrics import (classification_report, accuracy_score, f1_score,
                             ConfusionMatrixDisplay, confusion_matrix)
from sklearn.model_selection import StratifiedGroupKFold, cross_validate
from sklearn.neural_network import MLPClassifier
from sklearn.pipeline import make_pipeline
from sklearn.preprocessing import OneHotEncoder, StandardScaler
from sklearn.svm import LinearSVC

SEED = 42
EMBEDDER_NAME = 'intfloat/multilingual-e5-base'
out = Path('artifacts')
out.mkdir(exist_ok=True)
manifest = json.loads(Path('data/manifest.json').read_text(encoding='utf8'))
csv = Path('data/places.csv')
assert hashlib.sha256(csv.read_bytes()).hexdigest() == manifest['csv_sha256']
df = pd.read_csv(csv)
df['context_text'] = df['context_text'].fillna('').astype(str)
print('Python', platform.python_version(), 'scikit-learn', sklearn.__version__, 'cuda', torch.cuda.is_available())
print(manifest['source'], '| total rows:', len(df), '| taxonomy:', manifest['taxonomy'])
print(df.groupby(['source', 'category']).size().unstack(fill_value=0))
assert df.record_id.is_unique and df[['place_name', 'category']].notna().all().all()
# %% [markdown]
# ## Group before splitting
# Canonicalize case, punctuation, Unicode variants and Arabic vowel marks for grouping.
# Keep repeated names together so no venue name ever crosses between train, validation, and test splits.
# %%
def group_name(name):
    s = unicodedata.normalize('NFKD', str(name).casefold())
    return ''.join(c for c in s if c.isalnum())

df['group'] = df['place_name'].map(group_name)
df = df[df['group'].str.len() > 0].reset_index(drop=True)
groups = df['group']
y = df['category'].to_numpy()
labels = sorted(df['category'].unique())
print('Distinct name groups:', groups.nunique())
print('Groups with conflicting labels:', (df.groupby(groups).category.nunique() > 1).sum())

splitter = StratifiedGroupKFold(5, shuffle=True, random_state=SEED)
train, test = next(splitter.split(df, y, groups))
assert not (set(groups.iloc[train]) & set(groups.iloc[test]))
folds = list(StratifiedGroupKFold(3, shuffle=True, random_state=SEED + 1).split(
    df.iloc[train], y[train], groups.iloc[train]))
splits = df[['record_id', 'source', 'category']].copy()
splits['split'] = 'train'
splits.loc[test, 'split'] = 'test'
splits['validation_fold'] = -1
for k, (a, b) in enumerate(folds):
    assert not (set(groups.iloc[train[a]]) & set(groups.iloc[train[b]]))
    splits.loc[train[b], 'validation_fold'] = k
splits.to_csv(out / 'splits.csv', index=False)
print(pd.crosstab(splits.category, splits.split))
# %% [markdown]
# ## Multilingual semantic embeddings & structured feature schema
# Encode `place_name` and `context_text` once with `intfloat/multilingual-e5-base` (no target leakage).
# Combine with non-leaky structured attributes and geographic coordinates.
# %%
device = 'cuda' if torch.cuda.is_available() else 'cpu'
embedder = SentenceTransformer(EMBEDDER_NAME, device=device)

def encode_texts(frame):
    texts = [
        f"passage: {n} | {c}" if c else f"passage: {n}"
        for n, c in zip(frame['place_name'], frame['context_text'])
    ]
    return embedder.encode(texts, batch_size=128, show_progress_bar=False, normalize_embeddings=True)

X_emb = encode_texts(df)

CAT_COLS = [
    'wheelchair_accessible', 'requires_ticket', 'indoor_outdoor',
    'budget_level', 'suitable_for_students', 'suitable_for_family',
    'suitable_for_kids', 'suitable_for_elderly', 'recommended_duration',
    'best_visit_time', 'crowd_level', 'historical', 'nature',
    'photography', 'local_recommendation',
]
NUM_COLS = ['poi_latitude', 'poi_longitude']

def make_tfidf_tab_pre():
    return ColumnTransformer([
        ('cat', OneHotEncoder(handle_unknown='ignore'), CAT_COLS),
        ('num', StandardScaler(), NUM_COLS),
        ('nc', TfidfVectorizer(analyzer='char_wb', ngram_range=(2, 5), strip_accents='unicode', sublinear_tf=True, min_df=2), 'place_name'),
        ('nw', TfidfVectorizer(ngram_range=(1, 2), sublinear_tf=True, min_df=2, token_pattern=r'(?u)\b\w+\b'), 'place_name'),
        ('cw', TfidfVectorizer(ngram_range=(1, 2), sublinear_tf=True, min_df=2, token_pattern=r'(?u)\b\w+\b'), 'context_text'),
    ])

def make_tab_pre():
    return ColumnTransformer([
        ('cat', OneHotEncoder(handle_unknown='ignore', sparse_output=False), CAT_COLS),
        ('num', StandardScaler(), NUM_COLS),
    ])

# %% [markdown]
# ## Cross-validation comparison on the development partition
# Compare Majority, v1 Name-only LinearSVC, TF-IDF+Tab Logistic, TF-IDF+Tab LightGBM,
# Emb+Tab MLP, and the 3-Model Multimodal Soft-Voting Ensemble across 3 grouped folds.
# %%
scores = []

def record_cv(name, acc_list, f1_list):
    for fold, (acc, f1) in enumerate(zip(acc_list, f1_list)):
        scores.append(dict(model=name, fold=fold, accuracy=float(acc), macro_f1=float(f1)))

# 1. Majority & Name-only LinearSVC
for name, est, col in [
    ('Majority', DummyClassifier(strategy='most_frequent'), 'place_name'),
    ('Name-only LinearSVC', make_pipeline(
        TfidfVectorizer(analyzer='char_wb', ngram_range=(2, 5), strip_accents='unicode', sublinear_tf=True, min_df=2),
        LinearSVC(C=2, class_weight='balanced', random_state=SEED, max_iter=5000)
    ), 'place_name'),
]:
    res = cross_validate(est, df.iloc[train][col], y[train], cv=folds, scoring=['accuracy', 'f1_macro'])
    record_cv(name, res['test_accuracy'], res['test_f1_macro'])

# 2. TF-IDF+Tab Logistic & LightGBM
for name, clf in [
    ('TF-IDF+Tab Logistic', LogisticRegression(C=4.0, max_iter=1500, random_state=SEED)),
    ('TF-IDF+Tab LightGBM', LGBMClassifier(n_estimators=700, learning_rate=0.04, num_leaves=63, random_state=SEED, verbose=-1)),
]:
    est = make_pipeline(make_tfidf_tab_pre(), clf)
    res = cross_validate(est, df.iloc[train], y[train], cv=folds, scoring=['accuracy', 'f1_macro'])
    record_cv(name, res['test_accuracy'], res['test_f1_macro'])

# 3. Emb+Tab MLP & 3-Model Multimodal Ensemble
mlp_acc, mlp_f1, ens_acc, ens_f1 = [], [], [], []
for tr_f, va_f in folds:
    tr_idx, va_idx = train[tr_f], train[va_f]
    y_tr_f, y_va_f = y[tr_idx], y[va_idx]
    pre_tab = make_tab_pre()
    X_tr_dense = np.hstack([X_emb[tr_idx], pre_tab.fit_transform(df.iloc[tr_idx])])
    X_va_dense = np.hstack([X_emb[va_idx], pre_tab.transform(df.iloc[va_idx])])

    mlp = MLPClassifier(hidden_layer_sizes=(256, 128), max_iter=80, early_stopping=True, random_state=SEED).fit(X_tr_dense, y_tr_f)
    lgb_e = LGBMClassifier(n_estimators=700, learning_rate=0.04, num_leaves=63, random_state=SEED, verbose=-1).fit(X_tr_dense, y_tr_f)
    lgb_t = make_pipeline(make_tfidf_tab_pre(), LGBMClassifier(n_estimators=700, learning_rate=0.04, num_leaves=63, random_state=SEED, verbose=-1)).fit(df.iloc[tr_idx], y_tr_f)

    p_mlp = mlp.predict_proba(X_va_dense)
    pred_mlp = mlp.classes_[np.argmax(p_mlp, axis=1)]
    mlp_acc.append(accuracy_score(y_va_f, pred_mlp))
    mlp_f1.append(f1_score(y_va_f, pred_mlp, average='macro'))

    p_ens = (p_mlp + lgb_e.predict_proba(X_va_dense) + lgb_t.predict_proba(df.iloc[va_idx])) / 3.0
    pred_ens = mlp.classes_[np.argmax(p_ens, axis=1)]
    ens_acc.append(accuracy_score(y_va_f, pred_ens))
    ens_f1.append(f1_score(y_va_f, pred_ens, average='macro'))

record_cv('Emb+Tab MLP', mlp_acc, mlp_f1)
record_cv('Multimodal Ensemble', ens_acc, ens_f1)

cv_df = pd.DataFrame(scores)
cv_df.to_csv(out / 'validation.csv', index=False)
summary = cv_df.groupby('model')[['accuracy', 'macro_f1']].agg(['mean', 'std'])
print(summary.round(4))
winner = cv_df.groupby('model').macro_f1.mean().idxmax()
print('Selected:', winner)
# %% [markdown]
# ## Locked holdout evaluation (Overall + Aswan-only slice)
# Fit the final Multimodal Ensemble on the full development partition and evaluate once on the held-out test groups.
# %%
train_df = df.iloc[train].reset_index(drop=True)
test_df = df.iloc[test].reset_index(drop=True)
y_train, truth = y[train], y[test]

pre_tab = make_tab_pre()
X_tr_dense = np.hstack([X_emb[train], pre_tab.fit_transform(train_df)])
X_te_dense = np.hstack([X_emb[test], pre_tab.transform(test_df)])

lgb_emb = LGBMClassifier(n_estimators=700, learning_rate=0.04, num_leaves=63, random_state=SEED, verbose=-1).fit(X_tr_dense, y_train)
mlp_emb = MLPClassifier(hidden_layer_sizes=(256, 128), max_iter=80, early_stopping=True, random_state=SEED).fit(X_tr_dense, y_train)
lgb_tf = make_pipeline(make_tfidf_tab_pre(), LGBMClassifier(n_estimators=700, learning_rate=0.04, num_leaves=63, random_state=SEED, verbose=-1)).fit(train_df, y_train)

def predict_ensemble(frame, emb_vecs):
    X_d = np.hstack([emb_vecs, pre_tab.transform(frame)])
    p = (lgb_emb.predict_proba(X_d) + mlp_emb.predict_proba(X_d) + lgb_tf.predict_proba(frame)) / 3.0
    return lgb_emb.classes_[np.argmax(p, axis=1)], p

pred, probs = predict_ensemble(test_df, X_emb[test])
base = DummyClassifier(strategy='most_frequent').fit(train_df[['place_name']], y_train).predict(test_df[['place_name']])

report = classification_report(truth, pred, labels=labels, output_dict=True, zero_division=0)
print('=== OVERALL HELD-OUT REPORT ===')
print(classification_report(truth, pred, labels=labels, digits=3, zero_division=0))

aswan_mask = (test_df['source'] == 'aswan').to_numpy()
aswan_report = classification_report(truth[aswan_mask], pred[aswan_mask], labels=labels, output_dict=True, zero_division=0)
print(f'=== ASWAN-ONLY HELD-OUT SLICE (n={aswan_mask.sum()}) ===')
print(classification_report(truth[aswan_mask], pred[aswan_mask], labels=labels, digits=3, zero_division=0))

cm = confusion_matrix(truth, pred, labels=labels)
pd.DataFrame(cm, index=labels, columns=labels).to_csv(out / 'confusion.csv')
fig, ax = plt.subplots(figsize=(7.5, 5.2))
ConfusionMatrixDisplay(cm, display_labels=labels).plot(ax=ax, cmap='Blues', colorbar=False)
ax.set_title('Aswani Place Categories (v2) | Held-out Test Set')
fig.tight_layout()
fig.savefig(out / 'confusion.png', dpi=160)
plt.show()
# %% [markdown]
# ## Masked-keyword stress test & grouped bootstrap confidence interval
# Strip explicit category words in English and Arabic from both `place_name` and `context_text` on the held-out set,
# and resample held-out name groups 2,000 times for a 95% accuracy interval.
# %%
words = r'\b(?:caf[eé]s?|coffee|restaurants?|hotels?|resorts?|hostels?|motels?|islands?|landmarks?|museums?|monuments?|مطعم|مطاعم|مقهى|كافيه|كافي|فندق|فنادق|جزيرة|جزر)\b'
masked_df = test_df.copy()
masked_df['place_name'] = masked_df['place_name'].str.replace(words, ' ', regex=True, flags=re.I)
masked_df['context_text'] = masked_df['context_text'].str.replace(words, ' ', regex=True, flags=re.I)
X_emb_masked = encode_texts(masked_df)
masked_pred, _ = predict_ensemble(masked_df, X_emb_masked)

audit = test_df[['record_id', 'source', 'place_name', 'category']].copy()
audit['prediction'] = pred
audit['confidence'] = probs.max(axis=1)
audit['correct'] = truth == pred
audit['masked_prediction'] = masked_pred
audit.to_csv(out / 'predictions.csv', index=False)
audit[~audit.correct].to_csv(out / 'errors.csv', index=False)

by_group = audit.groupby(groups.iloc[test].to_numpy()).correct.agg(['sum', 'size']).to_numpy()
rng = np.random.default_rng(SEED)
samples = by_group[rng.integers(0, len(by_group), (2000, len(by_group)))].sum(axis=1)
bounds = np.quantile(samples[:, 0] / samples[:, 1], [0.025, 0.975])

metrics = dict(
    model=winner,
    seed=SEED,
    rows=len(df),
    train=len(train),
    test=len(test),
    correct=int(sum(truth == pred)),
    baseline_accuracy=float(accuracy_score(truth, base)),
    baseline_macro_f1=float(f1_score(truth, base, average='macro')),
    accuracy=float(accuracy_score(truth, pred)),
    macro_f1=float(f1_score(truth, pred, average='macro')),
    weighted_f1=float(f1_score(truth, pred, average='weighted')),
    accuracy_interval=bounds.tolist(),
    aswan_slice_n=int(aswan_mask.sum()),
    aswan_slice_accuracy=float(accuracy_score(truth[aswan_mask], pred[aswan_mask])),
    aswan_slice_macro_f1=float(f1_score(truth[aswan_mask], pred[aswan_mask], average='macro')),
    aswan_slice_report=aswan_report,
    masked_accuracy=float(accuracy_score(truth, masked_pred)),
    masked_names=int(((masked_df['place_name'] != test_df['place_name']) | (masked_df['context_text'] != test_df['context_text'])).sum()),
    report=report,
)
(out / 'metrics.json').write_text(json.dumps(metrics, indent=2), encoding='utf8')
print({k: v for k, v in metrics.items() if k not in ('report', 'aswan_slice_report')})
print(audit.loc[~audit.correct, ['source', 'place_name', 'category', 'prediction']].head(10).to_string(index=False))
# %% [markdown]
# ## Export and verify
# Save the full ensemble pipeline (`artifacts/place_category.joblib`) and a lightweight linear browser preview
# (`artifacts/browser_preview.joblib`) for `Committee.html`. Reload and assert 100% holdout prediction parity.
# %%
bundle = dict(
    embedder_name=EMBEDDER_NAME,
    classes=lgb_emb.classes_.tolist(),
    cat_cols=CAT_COLS,
    num_cols=NUM_COLS,
    pre_tab=pre_tab,
    lgb_emb=lgb_emb,
    mlp_emb=mlp_emb,
    lgb_tf=lgb_tf,
)
file = out / 'place_category.joblib'
joblib.dump(bundle, file, compress=3)
reloaded = joblib.load(file)
X_d_re = np.hstack([X_emb[test], reloaded['pre_tab'].transform(test_df)])
p_re = (reloaded['lgb_emb'].predict_proba(X_d_re) + reloaded['mlp_emb'].predict_proba(X_d_re) + reloaded['lgb_tf'].predict_proba(test_df)) / 3.0
pred_re = np.array(reloaded['classes'])[np.argmax(p_re, axis=1)]
assert np.array_equal(pred_re, pred)
print('Verified saved pipeline', hashlib.sha256(file.read_bytes()).hexdigest())

browser_pipe = make_pipeline(
    TfidfVectorizer(analyzer='char_wb', ngram_range=(2, 5), strip_accents='unicode', sublinear_tf=True, min_df=2),
    LinearSVC(C=2, class_weight='balanced', random_state=SEED, max_iter=5000),
).fit(train_df['place_name'], y_train)
joblib.dump(browser_pipe, out / 'browser_preview.joblib', compress=3)
print('Browser preview accuracy (name-only):', round(accuracy_score(truth, browser_pipe.predict(test_df['place_name'])), 4))
