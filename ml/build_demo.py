"""Export the evaluated pipeline as a self-contained, offline committee demonstration."""
import json, os, subprocess, base64
from pathlib import Path
import joblib
import pandas as pd

os.chdir(Path(__file__).parent)
out = Path('artifacts')
pipe = joblib.load(out/'place_category.joblib')
vec, clf = pipe.steps[0][1], pipe.steps[1][1]
model = dict(vocab={k:int(v) for k,v in vec.vocabulary_.items()}, idf=vec.idf_.tolist(),
             classes=clf.classes_.tolist(), weights=clf.coef_.tolist(), intercept=clf.intercept_.tolist())
names = pd.read_csv('data/places.csv').place_name.tolist()
check = """const data=JSON.parse(require('fs').readFileSync(0,'utf8'));
const predict=require('./demo.js');
console.log(JSON.stringify(data.names.map(n=>predict(n,data.model).scores[0].label)))"""
actual = subprocess.check_output(['node','-e',check],input=json.dumps(dict(names=names, model=model)).encode())
expected = pipe.predict(names).tolist()
assert json.loads(actual) == expected
print('Browser predictor agrees with Python on',len(names),'names.')
metrics = json.loads((out/'metrics.json').read_text())
data = json.dumps(dict(model=model,m=metrics),ensure_ascii=True).replace('<',r'\u003c')
image = base64.b64encode((out/'confusion.png').read_bytes()).decode()
page = Path('report.template').read_text(encoding='utf8')
page = page.replace('/*PREDICT*/',Path('demo.js').read_text()).replace('/*DATA*/',data)
Path('Committee.html').write_text(page.replace('PNGDATA',image),encoding='utf8')
