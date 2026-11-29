"""Trusted locally trained Kaggle bundle adapter; no automatic remote model loading."""
import hashlib,json,sys,re
from pathlib import Path
import joblib,numpy as np,shap,sklearn
sys.path.insert(0,str(Path(__file__).resolve().parents[1]/'ml'))
from pipeline import load_config,STATUS

class ProvisionalEngine:
    def __init__(self,artifact_dir):
        artifact_dir=Path(artifact_dir)
        self.manifest=json.loads((artifact_dir/'manifest.json').read_text(encoding='utf-8'))
        path=artifact_dir/'model.joblib'
        if hashlib.sha256(path.read_bytes()).hexdigest()!=self.manifest['model_sha256']:raise ValueError('Model checksum mismatch. Retrain from inspected CSVs.')
        # joblib is pickle-based: only our own train.py output is accepted operationally.
        # The checksum detects accidental changes, not a malicious replacement of both files.
        self.bundle=joblib.load(path)
        if self.bundle['schema_version']!=1 or self.bundle['clinical_validation'] is not False:raise ValueError('Unsupported model metadata')
        if self.bundle['sklearn_version']!=sklearn.__version__:raise ValueError('scikit-learn version changed. Retrain the provisional model.')
        self.model=self.bundle['model'];self.features=self.bundle['features']
        if self.model.n_features_in_!=len(self.features):raise ValueError('Feature ordering mismatch')
        self.explainer=shap.TreeExplainer(self.model)
        self.catalog=[]
        for key in sorted(set(self.features)|{'chest_pain','breathlessness'}):
            extra=[k.replace('_',' ') for k,v in self.bundle['aliases'].items() if v==key]
            self.catalog.append((key,key.replace('_',' ').capitalize(),'|'.join([key.replace('_',' '),*extra])))
    def metadata(self):
        return {'mode':'provisional_dataset','model_version':self.bundle['model_version'],'dataset_status':STATUS,'trained':True,
          'clinical_validation':False,'source_url':self.bundle['source_url'],'classes':self.model.classes_.tolist()}
    def assess(self,keys,duration,severity):
        urgent=bool({'chest_pain','breathlessness'}&set(keys))
        base=self.metadata()|{'notice':STATUS+'. Research prototype: scores are uncalibrated classifier outputs, not validated disease risks or diagnoses.',
          'triage':'urgent' if urgent else ('review' if duration>=7 or severity>=4 else 'routine'),
          'guidance_status':'Dataset text is unreviewed; clinician review pending','diet':[], 'precautions':[],
          'message':'Only the configured disease classes are compared. Other conditions and healthy controls are not modeled.',
          'predictions':[],'explanations':[],'dataset_knowledge':[]}
        if urgent:return base|{'message':'Chest pain or difficulty breathing may need urgent care. Contact local emergency services now; do not wait for this prototype.'}
        known=set(keys)&set(self.features)
        if not known:return base|{'message':'No supported model symptoms selected. No classifier result is available.','abstained':True}
        row=np.array([[int(k in keys) for k in self.features]],dtype=np.uint8)
        probs=self.model.predict_proba(row)[0];best=int(np.argmax(probs))
        values=self.explainer.shap_values(row)[0,:,best]
        predictions=sorted([{'label':str(c),'classifier_score':round(float(p),5),'demo_score':round(float(p),5)} for c,p in zip(self.model.classes_,probs)],key=lambda z:-z['classifier_score'])
        return base|{'predictions':predictions,'explanation_method':'Tree SHAP','base_value':float(self.explainer.expected_value[best]),
          'explanations':[{'symptom':k.replace('_',' ').capitalize(),'contribution':round(float(v),6),'present':k in keys} for k,v in sorted(zip(self.features,values),key=lambda z:-abs(z[1]))],
          'dataset_knowledge':[{'disease':p['label'],**self.bundle['knowledge'][p['label']], 'source_url':self.bundle['source_url'],'review_status':'Unreviewed dataset text — not approved medical advice'} for p in predictions[:3]]}
    def lime(self,keys):
        try:from lime.lime_tabular import LimeTabularExplainer
        except ImportError:raise RuntimeError('LIME is optional and not installed. Tree SHAP remains available.')
        row=np.array([int(k in keys) for k in self.features],dtype=float)
        explainer=LimeTabularExplainer(np.asarray(self.bundle['training_background'],dtype=float),feature_names=self.features,
          class_names=self.model.classes_.tolist(),categorical_features=list(range(len(self.features))),discretize_continuous=False,random_state=42,mode='classification')
        label=int(np.argmax(self.model.predict_proba(row.reshape(1,-1))[0]))
        explanation=explainer.explain_instance(row,self.model.predict_proba,labels=(label,),num_features=min(10,len(self.features)),num_samples=1000)
        return {'method':'LIME','class':str(self.model.classes_[label]),'factors':explanation.as_list(label=label),'local_fidelity_r2':float(explanation.score),
          'notice':'Local surrogate approximation; neither causal explanation nor clinical validation.','dataset_status':STATUS}

def load_active_engine():
    config=load_config();directory=config['artifact_dir']
    if (directory/'manifest.json').exists():return ProvisionalEngine(directory)
    return None
