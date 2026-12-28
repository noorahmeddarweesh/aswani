"""Build and run the notebook using the current environment's Python kernel."""
import os, re, sys
from pathlib import Path
import nbformat as nb
from nbclient import NotebookClient
from nbconvert import HTMLExporter

os.chdir(Path(__file__).parent)
os.environ['PATH'] = str(Path(sys.executable).parent) + os.pathsep + os.environ['PATH']
os.environ['OPENBLAS_NUM_THREADS'] = '1'
os.environ['OMP_NUM_THREADS'] = '1'
notebook = nb.v4.new_notebook()
notebook.metadata.kernelspec = dict(name='python3', display_name='Python 3', language='python')
for section in re.split(r'^# %%', Path('train.py').read_text(encoding='utf8'), flags=re.M)[1:]:
    if section.startswith(' [markdown]'):
        cell = nb.v4.new_markdown_cell('\n'.join(s.removeprefix('# ') for s in section.splitlines()[1:]))
    else:
        cell = nb.v4.new_code_cell(section.strip())
    notebook.cells.append(cell)
nb.write(notebook, 'Aswan.ipynb')
NotebookClient(notebook, timeout=1200, kernel_name="python3").execute()
nb.write(notebook,'Aswan.ipynb')
html, _ = HTMLExporter().from_notebook_node(notebook)
Path('Aswan.html').write_text(html, encoding='utf8')
print('Notebook executed and exported')
