"""Local, offline category suggestions for catalog editors."""
import sys
from pathlib import Path
import joblib

if len(sys.argv) < 2:
    raise SystemExit('Supply one or more place names in quotes.')
model = joblib.load(Path(__file__).parent / 'artifacts' / 'place_category.joblib')
for name, label in zip(sys.argv[1:], model.predict(sys.argv[1:])):
    print(f'{name} -> {label}')
