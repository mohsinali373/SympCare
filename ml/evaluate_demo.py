"""Reproduce a synthetic held-out evaluation, never clinical evidence."""
import sys,json
from pathlib import Path
sys.path.insert(0,str(Path(__file__).resolve().parents[1]/'backend'))
from sklearn.metrics import classification_report,confusion_matrix
import joblib
from engine import DemoEngine,SYMPTOMS
root=Path(__file__).resolve().parent
engine=DemoEngine()
x,y=engine.evaluation_data
prediction=engine.model.predict(x)
report={'mode':'synthetic_demo','clinical_validity':False,'seed':42,'train_size':600,'test_size':150,
  'split':'Stratified random 80/20 split of generated examples; no real patient records',
  'limitations':['Synthetic class profiles encode assumptions and do not establish clinical accuracy.','No external validation, subgroup fairness study, calibration or clinician review completed.','Only ten binary symptoms enter the model. Demographics are not model inputs.'],
  'metrics':classification_report(y,prediction,output_dict=True,zero_division=0),
  'class_order':engine.model.classes_.tolist(),'confusion_matrix':confusion_matrix(y,prediction,labels=engine.model.classes_).tolist()}
(root/'synthetic-evaluation.json').write_text(json.dumps(report,indent=2))
joblib.dump({'model':engine.model,'features':[s[0] for s in SYMPTOMS],'mode':'synthetic_demo','version':'rf-synthetic-v1'},root/'synthetic-demo.joblib')
print('Synthetic evaluation and model artifact written. These metrics do not measure medical performance.')
