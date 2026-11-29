"""Download data only from the selected official endpoint; never execute archive content."""
import argparse, hashlib, json, sys, zipfile
from pathlib import Path
from urllib.request import Request,urlopen

MAX_BYTES=50*1024*1024
ALLOWED={'dataset.csv','symptom_description.csv','symptom_precaution.csv','symptom-severity.csv'}
def extract(archive,target):
    target.mkdir(parents=True,exist_ok=True)
    with zipfile.ZipFile(archive) as z:
        chosen={}
        for member in z.infolist():
            name=Path(member.filename.replace('\\','/')).name.lower()
            if name not in ALLOWED: continue
            if name in chosen: raise ValueError('Ambiguous duplicate CSV name in archive')
            if member.file_size>MAX_BYTES: raise ValueError('CSV exceeds size limit')
            chosen[name]=member
        if set(chosen)!=ALLOWED: raise ValueError('Expected four supporting CSV files were not all found; inspect archive manually')
        if sum(m.file_size for m in chosen.values())>MAX_BYTES: raise ValueError('Archive exceeds uncompressed size limit')
        for name,member in chosen.items():
            data=z.read(member)
            if b'<html' in data[:1000].lower(): raise ValueError('Server returned HTML, not CSV')
            dest=target/name
            if dest.exists() and dest.read_bytes()!=data: raise FileExistsError(f'Preserve/rename existing CSV before replacement: {dest}')
            dest.write_bytes(data)

def main():
    root=Path(__file__).resolve().parent
    parser=argparse.ArgumentParser()
    parser.add_argument('--archive',type=Path,help='Official Kaggle ZIP already downloaded by user')
    args=parser.parse_args()
    raw=root/'raw';raw.mkdir(exist_ok=True)
    archive=args.archive
    if archive is None:
        archive=raw/'kaggle-source.zip'
        if archive.exists(): raise FileExistsError('An archive already exists; use --archive to inspect it or retain it under another name')
        url='https://www.kaggle.com/api/v1/datasets/download/itachi9604/disease-symptom-description-dataset'
        req=Request(url,headers={'User-Agent':'SympCare-FYP-development/0.2'})
        with urlopen(req,timeout=60) as response:
            data=response.read(MAX_BYTES+1)
        if len(data)>MAX_BYTES: raise ValueError('Download exceeds 50 MB limit')
        if not data.startswith(b'PK'): raise ValueError('No ZIP received; Kaggle may require account sign-in. Download from its website instead.')
        archive.write_bytes(data)
    extract(archive,raw)
    status={'status':'Provisional — Pending Supervisor Approval','downloaded':True,'inspected':False,'license_verified':False,
      'archive_sha256':hashlib.sha256(archive.read_bytes()).hexdigest(),'source_url':'https://www.kaggle.com/datasets/itachi9604/disease-symptom-description-dataset'}
    (root/'DOWNLOAD_STATUS.json').write_text(json.dumps(status,indent=2),encoding='utf-8')
    print('Four CSV files extracted. Run ml/train.py to validate and inspect them. License/supervisor review remains pending.')
if __name__=='__main__':
    try: main()
    except Exception as e: print(f'Download/import failed: {e}',file=sys.stderr);sys.exit(1)
