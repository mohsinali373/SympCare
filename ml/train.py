"""Train only from supplied CSVs. Missing data produces no fabricated metrics/model."""
import argparse,hashlib,json,sys
from pathlib import Path
sys.path.insert(0,str(Path(__file__).resolve().parent))
from pipeline import load_config,inspect,STATUS
import joblib,numpy as np,sklearn
from sklearn.ensemble import RandomForestClassifier
from sklearn.metrics import accuracy_score,classification_report,confusion_matrix,log_loss

def train(config):
    data=inspect(config)
    a=config['artifact_dir'];a.mkdir(parents=True,exist_ok=True)
    processed=config['processed_dir'];processed.mkdir(parents=True,exist_ok=True)
    (processed/'inspection.json').write_text(json.dumps(data['audit'],indent=2),encoding='utf-8')
    ti,vi=data['train_idx'],data['test_idx'];x,y=data['x'],data['y']
    model=RandomForestClassifier(n_estimators=config['n_estimators'],max_depth=config['max_depth'],class_weight='balanced',random_state=config['random_seed'],n_jobs=1)
    model.fit(x[ti],y[ti]);pred=model.predict(x[vi]);probs=model.predict_proba(x[vi])
    identity={'source_sha256':data['audit']['sha256'],'diseases':config['diseases'],'aliases':data['aliases'],
      'seed':config['random_seed'],'test_fraction':config['test_fraction'],'n_estimators':config['n_estimators'],'max_depth':config['max_depth'],'preprocessor_version':1}
    fingerprint=hashlib.sha256(json.dumps(identity,sort_keys=True).encode()).hexdigest()[:12]
    version='rf-kaggle-provisional-'+fingerprint
    metrics={'dataset_status':STATUS,'model_version':version,'clinical_validation':False,'evaluation_type':'internal held-out unique symptom patterns',
      'accuracy':float(accuracy_score(y[vi],pred)),'classification_report':classification_report(y[vi],pred,output_dict=True,zero_division=0),
      'class_order':model.classes_.tolist(),'confusion_matrix':confusion_matrix(y[vi],pred,labels=model.classes_).tolist(),
      'log_loss':float(log_loss(y[vi],probs,labels=model.classes_)),'calibrated':False,'audit':data['audit']}
    bundle={'schema_version':1,'model':model,'model_version':version,'dataset_status':STATUS,'source_url':config['source_url'],
      'features':data['features'],'knowledge':data['knowledge'],'severity_weights':data['weights'],'aliases':data['aliases'],
      'training_background':x[ti][:200],'sklearn_version':sklearn.__version__,'clinical_validation':False}
    path=a/'model.joblib';joblib.dump(bundle,path)
    manifest={'model_version':version,'dataset_status':STATUS,'model_sha256':hashlib.sha256(path.read_bytes()).hexdigest(),
      'source_sha256':data['audit']['sha256'],'clinical_validation':False,'features':data['features'],'sklearn_version':sklearn.__version__}
    (a/'manifest.json').write_text(json.dumps(manifest,indent=2),encoding='utf-8')
    (a/'evaluation.json').write_text(json.dumps(metrics,indent=2),encoding='utf-8')
    np.savez_compressed(processed/'split.npz',x=x,y=y,train_idx=ti,test_idx=vi,features=np.array(data['features']))
    print(f'Trained {version}: {len(model.classes_)} classes, {len(data["features"])} features. See evaluation.json; internal metrics are not clinical validation.')
    return bundle,metrics
if __name__=='__main__':
    p=argparse.ArgumentParser();p.add_argument('--config');p.add_argument('--inspect-only',action='store_true');args=p.parse_args()
    try:
        config=load_config(args.config)
        if args.inspect_only:
            d=inspect(config);config['processed_dir'].mkdir(parents=True,exist_ok=True)
            (config['processed_dir']/'inspection.json').write_text(json.dumps(d['audit'],indent=2),encoding='utf-8');print(json.dumps(d['audit'],indent=2))
        else:train(config)
    except Exception as e:print(f'No model trained: {e}',file=sys.stderr);sys.exit(1)
