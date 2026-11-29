"""CSV adapter and reproducible preprocessing, independent of API/UI/database."""
import csv,hashlib,json,os,re,unicodedata
from collections import Counter,defaultdict
from pathlib import Path
import numpy as np
from sklearn.model_selection import train_test_split

ROOT=Path(__file__).resolve().parents[1]
STATUS='Provisional — Pending Supervisor Approval'
def load_config(path=None):
    p=Path(path or os.getenv('SYMPC_DATASET_CONFIG',ROOT/'dataset'/'config.json')).resolve()
    config=json.loads(p.read_text(encoding='utf-8-sig'))
    for key in ['raw_dir','processed_dir','artifact_dir']:
        value=Path(config[key]);config[key]=value if value.is_absolute() else ROOT/value
    return config
def normalize(value):
    value=unicodedata.normalize('NFKC',str(value)).strip().lower()
    return re.sub(r'_+','_',re.sub(r'[^a-z0-9]+','_',value)).strip('_')
def aliases():return json.loads((ROOT/'dataset'/'aliases.json').read_text(encoding='utf-8'))
def symptom(value,alias_map=None):
    value=normalize(value)
    return (alias_map if alias_map is not None else aliases()).get(value,value)
def read_csv(path):
    with path.open(encoding='utf-8-sig',newline='') as f:
        reader=csv.DictReader(f)
        if not reader.fieldnames:raise ValueError(f'Empty CSV: {path.name}')
        if len(reader.fieldnames)!=len(set(x.strip() for x in reader.fieldnames)):raise ValueError(f'Duplicate columns: {path.name}')
        fields=[x.strip() for x in reader.fieldnames]
        rows=[]
        for row in reader:
            if None in row:raise ValueError(f'Malformed row: {path.name}')
            rows.append({str(k).strip():(v or '').strip() for k,v in row.items()})
    return fields,rows
def inspect(config):
    raw=config['raw_dir']; files={p.name.lower():p for p in raw.glob('*.csv')}
    expected=['dataset.csv','symptom_description.csv','symptom_precaution.csv','symptom-severity.csv']
    missing=[x for x in expected if x not in files]
    if missing:raise FileNotFoundError('Missing provisional dataset CSVs: '+', '.join(missing)+'. Run dataset/download.py or import the official Kaggle ZIP.')
    loaded={k:read_csv(files[k]) for k in expected}
    hashes={k:hashlib.sha256(files[k].read_bytes()).hexdigest() for k in expected}
    fields,rows=loaded['dataset.csv']
    cols=[x for x in fields if re.fullmatch(r'Symptom_\d+',x)]
    if 'Disease' not in fields or not cols:raise ValueError('dataset.csv requires Disease and Symptom_N columns')
    amap=aliases(); scope={normalize(s) for s in config['diseases']} if config['diseases'] else None
    labels={}; patterns={}; duplicate_count=0; ignored=0
    for row in rows:
        label=row['Disease'].strip();key=normalize(label)
        if not key:raise ValueError('Missing disease label')
        labels.setdefault(key,label)
        if scope is not None and key not in scope:ignored+=1;continue
        keys=tuple(sorted({symptom(row[x],amap) for x in cols if row[x].strip()}))
        if not keys:raise ValueError(f'Empty symptom vector for {label}')
        if keys in patterns:
            if normalize(patterns[keys])!=key:raise ValueError('Identical symptom pattern has conflicting labels; review data before training')
            duplicate_count+=1
        else:patterns[keys]=label
    if scope and scope-set(labels):raise ValueError('Configured diseases absent from dataset: '+', '.join(sorted(scope-set(labels))))
    if len(set(patterns.values()))<2:raise ValueError('Classifier needs at least two supported classes. One disease without verified negative examples is not a valid disease classifier.')
    counts=Counter(patterns.values())
    if min(counts.values())<config['min_unique_patterns_per_class']:raise ValueError('Insufficient unique patterns per class after deduplication: '+str(dict(counts)))
    features=sorted({s for keys in patterns for s in keys});feature_index={k:i for i,k in enumerate(features)}
    matrix=np.zeros((len(patterns),len(features)),dtype=np.uint8)
    y=[];signatures=[]
    for i,(keys,label) in enumerate(sorted(patterns.items())):
        matrix[i,[feature_index[k] for k in keys]]=1;y.append(label);signatures.append('|'.join(keys))
    # No exact symptom-vector duplicate can cross the split; removed before splitting.
    train_idx,test_idx=train_test_split(np.arange(len(y)),test_size=config['test_fraction'],random_state=config['random_seed'],stratify=y)
    if set(np.array(y)[train_idx])!=set(y) or set(np.array(y)[test_idx])!=set(y):raise ValueError('Split must represent every class in both train and test')
    knowledge={label:{'description':'','precautions':[]} for label in set(y)}
    for filename,required in [('symptom_description.csv',['Disease','Description']),('symptom_precaution.csv',['Disease','Precaution_1']),('symptom-severity.csv',['Symptom','weight'])]:
        if not set(required)<=set(loaded[filename][0]):raise ValueError(f'{filename}: missing columns {required}')
    by_name={normalize(k):k for k in knowledge}
    for row in loaded['symptom_description.csv'][1]:
        if normalize(row['Disease']) in by_name:knowledge[by_name[normalize(row['Disease'])]]['description']=row['Description']
    for row in loaded['symptom_precaution.csv'][1]:
        if normalize(row['Disease']) in by_name:
            knowledge[by_name[normalize(row['Disease'])]]['precautions']=[v for k,v in row.items() if k.startswith('Precaution_') and v]
    if any(not v['description'] or not v['precautions'] for v in knowledge.values()):raise ValueError('Description or precaution coverage is missing for a scoped disease')
    weights={}
    for row in loaded['symptom-severity.csv'][1]:
        try:weight=int(row['weight'])
        except ValueError:raise ValueError('Invalid symptom severity weight')
        if not 1<=weight<=10:raise ValueError('Unexpected severity weight range; review source')
        weights[symptom(row['Symptom'],amap)]=weight
    audit={'dataset_status':STATUS,'source_url':config['source_url'],'sha256':hashes,'raw_rows':len(rows),
      'raw_class_counts':dict(Counter(r['Disease'] for r in rows)),'scope':sorted(counts),'excluded_scope_rows':ignored,
      'duplicate_patterns_removed':duplicate_count,'unique_patterns':len(y),'unique_counts':dict(counts),'feature_count':len(features),
      'supporting_csv_rows':{k:len(v[1]) for k,v in loaded.items()},'missing_severity_weights':[k for k in features if k not in weights],
      'train_rows':len(train_idx),'test_rows':len(test_idx),'split':'stratified unique symptom vectors; exact duplicates removed before split',
      'limitations':['No verified patient identifiers, independent clinical validation or healthy control class.','Related templates can still cause optimistic estimates despite exact deduplication.','Absent selected symptoms are encoded as 0; unreported is not equivalent to clinically absent.','Dataset precautions are unreviewed source content, not approved care instructions.']}
    return dict(x=matrix,y=np.array(y),features=features,knowledge=knowledge,weights=weights,train_idx=train_idx,test_idx=test_idx,audit=audit,aliases=amap,signatures=signatures)
