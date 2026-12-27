"""Extract only the fields required for the local classification study."""
from pathlib import Path
import sys, json, hashlib
import pandas as pd

source = Path(sys.argv[1])
target = Path(__file__).parent / 'data'
target.mkdir(exist_ok=True)
sheet = 'Aswan Recommendation Knowledge'
book = pd.ExcelFile(source)
frame = pd.read_excel(book, sheet_name=sheet)
assert frame.google_place_id.is_unique and frame.record_id.is_unique
cols = ['record_id', 'place_name', 'category', 'tags']
out = target / 'places.csv'
frame[cols].to_csv(out, index=False, lineterminator='\n')
manifest = dict(source=source.name, sha256=hashlib.sha256(source.read_bytes()).hexdigest(),
                sheets={name: len(pd.read_excel(book, sheet_name=name)) for name in book.sheet_names},
                selected_sheet=sheet, all_columns=list(frame.columns), columns_used=cols,
                missing=frame.isna().sum().to_dict(), unique_place_ids=int(frame.google_place_id.nunique()),
                csv_sha256=hashlib.sha256(out.read_bytes()).hexdigest())
(target/'manifest.json').write_text(json.dumps(manifest, indent=2), encoding='utf8')
print(manifest['sheets'])
