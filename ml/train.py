# %% [markdown]
# # Predicting place categories in Aswan
# Can a proposed place name alone suggest the right category for a catalog editor?
# We train a supervised text classifier on existing annotations. It does not predict what a visitor will like.
# The five labels come directly from the team's Aswan Recommendation Knowledge sheet.
# No generated examples, personal profiles, location histories, or external datasets enter this experiment.
# %%
from pathlib import Path
import hashlib, json, re, unicodedata, platform
import joblib, numpy as np, pandas as pd, sklearn
import matplotlib.pyplot as plt
from sklearn.dummy import DummyClassifier
from sklearn.feature_extraction.text import TfidfVectorizer
from sklearn.linear_model import LogisticRegression
from sklearn.svm import LinearSVC
from sklearn.pipeline import make_pipeline
from sklearn.metrics import (classification_report, accuracy_score, f1_score,
                             ConfusionMatrixDisplay, confusion_matrix)
from sklearn.model_selection import StratifiedGroupKFold, cross_validate
from sklearn.base import clone

SEED = 42
out = Path('artifacts')
out.mkdir(exist_ok=True)
manifest = json.loads(Path('data/manifest.json').read_text())
csv = Path('data/places.csv')
assert hashlib.sha256(csv.read_bytes()).hexdigest() == manifest['csv_sha256']
df = pd.read_csv(csv)
print('Python', platform.python_version(), 'scikit-learn', sklearn.__version__)
print(manifest['source'], manifest['selected_sheet'], manifest['sha256'])
print(df.agg(['count','nunique']).to_string())
print(df.category.value_counts().to_string())
assert df.record_id.is_unique and df[['place_name','category']].notna().all().all()
# %% [markdown]
# ## Group before splitting
# Canonicalize case, punctuation, Unicode variants and Arabic vowel marks for grouping.
# Keep repeated names together even if two establishments have different identifiers.
# The learner sees only the original name, lowercased and accent-normalized by its vectorizer.
# Exclude IDs, record order, category-derived tags, prices, and editorial hints from all fitted models.
# %%
def group_name(name):
    s = unicodedata.normalize('NFKD', name.casefold())
    return ''.join(c for c in s if c.isalnum())

groups = df.place_name.map(group_name)
print('Distinct name groups:', groups.nunique())
print('Groups with conflicting labels:', (df.groupby(groups).category.nunique() > 1).sum())
X, y = df.place_name, df.category
splitter = StratifiedGroupKFold(5, shuffle=True, random_state=SEED)
train, test = next(splitter.split(X, y, groups))
assert not set(groups.iloc[train]) & set(groups.iloc[test])
folds = list(StratifiedGroupKFold(4, shuffle=True, random_state=SEED+1).split(
    X.iloc[train], y.iloc[train], groups.iloc[train]))
splits = df[['record_id','category']].copy()
splits['split'] = 'train'
splits.loc[test,'split'] = 'test'
splits['validation_fold'] = -1
for k, (a,b) in enumerate(folds):
    assert not set(groups.iloc[train[a]]) & set(groups.iloc[train[b]])
    splits.loc[train[b],'validation_fold'] = k
splits.to_csv(out/'splits.csv', index=False)
print(pd.crosstab(splits.category, splits.split))
# %% [markdown]
# ## Fit and select on the training partition
# Character fragments two to five characters long capture Arabic and Latin spelling patterns.
# TF-IDF downweights common fragments. Each validation fold fits its own vocabulary and weights.
# Compare the majority rule, balanced logistic regression, and two linear support vector machines.
# Choose the highest mean macro F1 so islands count as much as cafés. C controls the penalty for errors.
# %%
def pipeline(classifier):
    return make_pipeline(TfidfVectorizer(analyzer='char_wb', ngram_range=(2,5),
                         strip_accents='unicode', sublinear_tf=True, min_df=2), classifier)

models = {'Majority': DummyClassifier(strategy='most_frequent'),
          'Logistic': pipeline(LogisticRegression(C=4, class_weight='balanced', max_iter=1500, random_state=SEED)),
          **{f'Linear SVM C={c}': pipeline(LinearSVC(C=c, class_weight='balanced',
             random_state=SEED, max_iter=5000)) for c in (0.5, 2)}}
scores = []
for name, estimator in models.items():
    cv = cross_validate(estimator, X.iloc[train], y.iloc[train], cv=folds,
                        scoring=['accuracy','f1_macro'], error_score='raise')
    for fold, (acc, f1) in enumerate(zip(cv['test_accuracy'], cv['test_f1_macro'])):
        scores.append(dict(model=name, fold=fold, accuracy=acc, macro_f1=f1))
cv = pd.DataFrame(scores)
cv.to_csv(out/'validation.csv', index=False)
summary = cv.groupby('model')[['accuracy','macro_f1']].agg(['mean','std'])
print(summary.round(4))
winner = cv.groupby('model').macro_f1.mean().idxmax()
print('Selected:', winner)
# %% [markdown]
# ## Locked holdout
# Refit the chosen pipeline on all training groups. Evaluate once on the held-out groups.
# Precision asks how often a prediction is right. Recall asks how many real members of a class were found.
# The diagonal of the confusion matrix counts correct predictions.
# %%
model = clone(models[winner]).fit(X.iloc[train], y.iloc[train])
truth = y.iloc[test].to_numpy()
pred = model.predict(X.iloc[test])
base = models['Majority'].fit(X.iloc[train], y.iloc[train]).predict(X.iloc[test])
labels = sorted(y.unique())
report = classification_report(truth, pred, labels=labels, output_dict=True, zero_division=0)
print(classification_report(truth, pred, labels=labels, digits=3, zero_division=0))
cm = confusion_matrix(truth, pred, labels=labels)
pd.DataFrame(cm, index=labels, columns=labels).to_csv(out/'confusion.csv')
fig, ax = plt.subplots(figsize=(8,5))
ConfusionMatrixDisplay(cm, display_labels=labels).plot(ax=ax, cmap='Blues', colorbar=False)
ax.set_title('Aswan place categories | held-out names')
fig.tight_layout()
fig.savefig(out/'confusion.png', dpi=160)
plt.show()
# %% [markdown]
# ## How much does the model rely on obvious words?
# Apply the frozen classifier to the same test names after removing common category words.
# This is a stress test. It does not estimate accuracy on a new population.
# A grouped bootstrap resamples holdout name groups 2,000 times to show uncertainty in accuracy.
# It does not include uncertainty from collecting a new dataset or retraining the model.
# %%
words = r'\b(?:caf[eé]|coffee|restaurant|hotel|island|landmark|مطعم|مقهى|كافيه|فندق|جزيرة)\b'
masked = X.iloc[test].str.replace(words, ' ', regex=True, flags=re.I)
masked_pred = model.predict(masked)
audit = df.iloc[test][['record_id','place_name','category']].copy()
audit['prediction'] = pred
audit['correct'] = truth == pred
audit['masked_prediction'] = masked_pred
audit.to_csv(out/'predictions.csv', index=False)
audit[~audit.correct].to_csv(out/'errors.csv', index=False)
by_group = audit.groupby(groups.iloc[test]).correct.agg(['sum','size']).to_numpy()
rng = np.random.default_rng(SEED)
samples = by_group[rng.integers(0,len(by_group),(2000,len(by_group)))].sum(axis=1)
bounds = np.quantile(samples[:,0]/samples[:,1],[0.025,0.975])
metrics = dict(model=winner, seed=SEED, rows=len(df), train=len(train), test=len(test),
               correct=int(sum(truth==pred)), baseline_accuracy=accuracy_score(truth,base),
               baseline_macro_f1=f1_score(truth,base,average='macro'),
               accuracy=accuracy_score(truth,pred), macro_f1=f1_score(truth,pred,average='macro'),
               accuracy_interval=bounds.tolist(), masked_accuracy=accuracy_score(truth,masked_pred),
               masked_names=int((masked!=X.iloc[test]).sum()), report=report)
(out/'metrics.json').write_text(json.dumps(metrics,indent=2))
print({k:v for k,v in metrics.items() if k!='report'})
print(audit.loc[~audit.correct,['place_name','category','prediction']].head(10).to_string(index=False))
# %% [markdown]
# ## Export and verify
# Save the evaluated pipeline including the vocabulary. No refit on test data.
# The model suggests a category for human review. Unseen or ambiguous names can be misclassified.
# No accuracy claim extends to new cities, recommendations, safety or accessibility.
# %%
file = out/'place_category.joblib'
joblib.dump(model,file,compress=3)
assert np.array_equal(joblib.load(file).predict(X.iloc[test]),pred)
print('Verified saved pipeline', hashlib.sha256(file.read_bytes()).hexdigest())
