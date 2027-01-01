"""Optional local ONNX research adapter. No model, fitted thresholds or validation evidence are bundled."""
import hashlib, json, math
from pathlib import Path
import numpy as np
from PIL import Image, ImageOps
from app import CLASSES, ResearchPrediction

class OnnxResearchEngine:
    def __init__(self, manifest_path: str):
        import onnxruntime as ort
        p=Path(manifest_path).resolve(); d=json.loads(p.read_text()); self.config=d
        if d.get('classes')!=CLASSES or d.get('taxonomy')!='pacificrm-v6-21': raise ValueError('Taxonomy or class order mismatch')
        if not isinstance(d.get('model_version'),str) or not d['model_version'].strip(): raise ValueError('Model version required')
        # Research validation records must be created by the project team, not by the UI.
        if not isinstance(d.get('validation_record'),str) or not d['validation_record'].strip(): raise ValueError('Validation record required')
        for key in ('confidence_min','skin_min','known_min'):
            value=float(d[key]);
            if not math.isfinite(value) or not 0<value<1: raise ValueError('A fitted threshold is required for '+key)
        if not math.isfinite(float(d['temperature'])) or float(d['temperature'])<=0: raise ValueError('Fitted temperature required')
        self.sessions={}
        for key in ('classifier','skin_gate','domain_gate'):
            item=d[key]; f=(p.parent/item['file']).resolve(strict=True)
            if p.parent not in f.parents or f.suffix!='.onnx': raise ValueError('Model file outside bundle')
            with f.open('rb') as stream: digest=hashlib.file_digest(stream,'sha256').hexdigest()
            if digest!=item['sha256']: raise ValueError('Model checksum mismatch')
            side=int(item['size']); mean=np.array(item['mean'],dtype=np.float32); std=np.array(item['std'],dtype=np.float32)
            if not 32<=side<=1024 or mean.shape!=(3,) or std.shape!=(3,) or not np.isfinite(mean).all() or not np.isfinite(std).all() or np.any(std<=0): raise ValueError('Invalid preprocessing')
            if item.get('resize_mode') not in ('stretch','center_crop'): raise ValueError('Explicit resize mode required')
            sess=ort.InferenceSession(str(f),providers=['CPUExecutionProvider']); inputs=sess.get_inputs(); outputs=sess.get_outputs()
            if len(inputs)!=1 or len(outputs)!=1 or inputs[0].type!='tensor(float)': raise ValueError('Expected one float32 input and one output')
            # The contract uses NCHW. Test the graph using a synthetic tensor.
            out=np.asarray(sess.run(None,{inputs[0].name:np.zeros((1,3,side,side),np.float32)})[0])
            expected=(1,21) if key=='classifier' else (1,1)
            if out.shape!=expected or not np.isfinite(out).all(): raise ValueError('Unexpected graph output')
            self.sessions[key]=(sess,inputs[0].name,side,mean,std,item['resize_mode'])
    def _run(self,key,image):
        sess,name,side,mean,std,mode=self.sessions[key]
        im=image.resize((side,side),Image.Resampling.BILINEAR) if mode=='stretch' else ImageOps.fit(image,(side,side),method=Image.Resampling.BILINEAR)
        a=(np.asarray(im,dtype=np.float32)/255-mean)/std
        result=np.asarray(sess.run(None,{name:a.transpose(2,0,1)[None].copy()})[0],dtype=np.float64)
        expected=(1,21) if key=='classifier' else (1,1)
        if result.shape!=expected or not np.isfinite(result).all(): raise ValueError('Invalid output')
        return result[0]
    def predict(self,image):
        skin=float(self._run('skin_gate',image)[0]); known=float(self._run('domain_gate',image)[0]);
        if not (0<=skin<=1 and 0<=known<=1) or skin<float(self.config['skin_min']) or known<float(self.config['known_min']): return None
        logits=self._run('classifier',image)/float(self.config['temperature']); probs=np.exp(logits-max(logits)); probs/=sum(probs)
        index=int(np.argmax(probs)); score=float(probs[index]);
        if score<float(self.config['confidence_min']): return None
        return ResearchPrediction(label=CLASSES[index],confidence=score,model_version=self.config['model_version'],calibrated=True,known_domain=True,skin_verified=True)
