"""Tiny generated CSV fixtures test software only, never Kaggle accuracy."""
import csv,hashlib,json,sys
from pathlib import Path
import numpy as np
import pytest
sys.path.insert(0,str(Path(__file__).resolve().parents[2]/'ml'))
sys.path.insert(0,str(Path(__file__).resolve().parents[1]))
from pipeline import inspect,normalize,symptom,STATUS
from train import train

def write(path,fields,rows):
    with path.open('w',encoding='utf-8',newline='') as f:
        w=csv.DictWriter(f,fieldnames=fields);w.writeheader();w.writerows(rows)
@pytest.fixture
def fixture_config(tmp_path):
    raw=tmp_path/'raw';raw.mkdir()
    rows=[]
    for label,signal in [('Fixture A','fixture_alpha'),('Fixture B','fixture_beta')]:
        for i in range(8):rows.append({'Disease':label,'Symptom_1':' '+signal,'Symptom_2':f'fixture_variant_{i}'})
    rows+=rows[:3]
    write(raw/'dataset.csv',['Disease','Symptom_1','Symptom_2'],rows)
    write(raw/'symptom_Description.csv',['Disease','Description'],[{'Disease':d,'Description':'Software test fixture only.'} for d in ['Fixture A','Fixture B']])
    write(raw/'symptom_precaution.csv',['Disease','Precaution_1'],[{'Disease':d,'Precaution_1':'Not medical guidance; test fixture.'} for d in ['Fixture A','Fixture B']])
    write(raw/'Symptom-severity.csv',['Symptom','weight'],[{'Symptom':s,'weight':1} for s in ['fixture_alpha','fixture_beta']+[f'fixture_variant_{i}' for i in range(8)]])
    return {'raw_dir':raw,'processed_dir':tmp_path/'processed','artifact_dir':tmp_path/'artifacts','diseases':['Fixture A','Fixture B'],
      'source_url':'https://example.invalid/software-test-fixtures','random_seed':42,'test_fraction':.25,'min_unique_patterns_per_class':4,'n_estimators':16,'max_depth':6}
def test_normalize_aliases_and_deduplicated_split(fixture_config):
    assert normalize('  Foul__smell of urine  ')=='foul_smell_of_urine'
    assert symptom('diarrhea')=='diarrhoea'
    d=inspect(fixture_config)
    assert d['audit']['raw_rows']==19 and d['audit']['duplicate_patterns_removed']==3
    assert d['audit']['unique_patterns']==16 and len(d['features'])==10
    train_s={d['signatures'][i] for i in d['train_idx']};test_s={d['signatures'][i] for i in d['test_idx']}
    assert not train_s&test_s
def test_missing_scope_and_no_negative_class_fail(fixture_config):
    fixture_config['diseases']=['Absent Disease']
    with pytest.raises(ValueError,match='absent'):inspect(fixture_config)
    fixture_config['diseases']=['Fixture A']
    with pytest.raises(ValueError,match='at least two'):inspect(fixture_config)
def test_missing_files_never_train(tmp_path,fixture_config):
    fixture_config['raw_dir']=tmp_path/'does-not-exist'
    with pytest.raises(FileNotFoundError):train(fixture_config)
    assert not fixture_config['artifact_dir'].exists()
def test_conflicting_labels_fail(fixture_config):
    path=fixture_config['raw_dir']/'dataset.csv'
    with path.open('a',encoding='utf-8') as f:f.write('Fixture B,fixture_alpha,fixture_variant_0\n')
    with pytest.raises(ValueError,match='conflicting'):inspect(fixture_config)
def test_real_shap_adapter_on_software_fixture(fixture_config):
    from provisional import ProvisionalEngine
    bundle,metrics=train(fixture_config)
    engine=ProvisionalEngine(fixture_config['artifact_dir'])
    r=engine.assess(['fixture_alpha','fixture_variant_1'],1,2)
    assert r['mode']=='provisional_dataset' and r['dataset_status']==STATUS
    assert r['dataset_knowledge'][0]['description']=='Software test fixture only.'
    assert abs(r['base_value']+sum(e['contribution'] for e in r['explanations'])-r['predictions'][0]['classifier_score'])<.001
    assert metrics['clinical_validation'] is False and not metrics['calibrated']
    urgent=engine.assess(['chest_pain'],1,2)
    assert urgent['triage']=='urgent' and not urgent['predictions'] and not urgent['dataset_knowledge']
    assert engine.assess(['unmodeled'],1,1)['abstained']
    model=fixture_config['artifact_dir']/'model.joblib';model.write_bytes(model.read_bytes()+b'changed')
    with pytest.raises(ValueError,match='checksum'):ProvisionalEngine(fixture_config['artifact_dir'])
def test_provisional_database_catalog_integration(fixture_config,tmp_path,monkeypatch):
    train(fixture_config)
    configfile=tmp_path/'config.json'
    configfile.write_text(json.dumps({k:str(v) if isinstance(v,Path) else v for k,v in fixture_config.items()}))
    monkeypatch.setenv('SYMPC_DATASET_CONFIG',str(configfile));monkeypatch.setenv('SYMPC_DATABASE',str(tmp_path/'api.sqlite3'))
    import importlib,app
    a=importlib.reload(app)
    assert a.model_status()['mode']=='provisional_dataset'
    auth=a.register(a.Register(name='Fixture',email='fixture@example.test',password='Fixture12345!'))
    u=a.current('Bearer '+auth['token'])
    catalog=a.symptoms(u)
    assert any(s['id']=='fixture_alpha' for s in catalog)
    assert len(a.diseases(u))==2
    r=a.assess(a.Assessment(symptoms=['fixture_alpha'],consent=True),u)
    assert r['dataset_status']==STATUS and len(r['dataset_knowledge'])==2
    with a.db() as c:
        assert c.execute('SELECT count(*) FROM diseases').fetchone()[0]==2
        assert c.execute('SELECT count(*) FROM model_registry').fetchone()[0]==1
    # Restore module configuration immediately; fixtures never activate the default app.
    monkeypatch.delenv('SYMPC_DATASET_CONFIG');monkeypatch.setenv('SYMPC_DATABASE',str(tmp_path/'restored.sqlite3'))
    importlib.reload(app)
