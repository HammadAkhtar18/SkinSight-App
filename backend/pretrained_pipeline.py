"""Local experimental pipeline: quality gate is in app.py; CLIP relevance gate then PacificRM classifiers.
No clinical claims. These public checkpoints and provisional gates require independent calibration.
"""
import threading, math, json
from pathlib import Path
import numpy as np
from PIL import Image
from download_pretrained import SOURCES,matches
from app import CLASSES

# Exact order confirmed from LaurianeMD config and smon2006's inference source.
LABELS22=['Acne','Actinic Keratosis','Benign Tumors','Bullous','Candidiasis','Drug Eruption','Eczema','Infestations / Bites','Lichen','Lupus','Moles','Psoriasis','Rosacea','Seborrheic Keratoses','Skin Cancer','Sun / Sunlight Damage','Tinea','Unknown / Normal','Vascular Tumors','Vasculitis','Vitiligo','Warts']
PROMPTS=[
 'a close-up clinical photograph showing the surface of human skin',
 'a smartphone close-up photograph of a patch of human skin',
 'a dermatology photograph of a human skin region',
 'a photograph of a plant, leaf, flower, or tree',
 'a photograph of an animal or pet',
 'a photograph of food, household object, vehicle, or landscape',
 'a screenshot, document, drawing, text, or computer display',
 'a photograph of clothing, furniture, fabric, or material texture',
 'a distant portrait or scene with no clearly visible skin region',
]
# These are deliberately conservative *demo heuristics*, NOT fitted probabilities.
SKIN_MARGIN=0.18
SKIN_SCORE=0.66
DISEASE_SCORE=0.60

class PublicResearchPipeline:
 def __init__(self,model_root,with_efficientnet=False):
  import torch, onnxruntime as ort
  from transformers import CLIPProcessor, AutoImageProcessor, AutoModelForImageClassification
  root=Path(model_root).resolve();self.lock=threading.Lock();self.torch=torch;torch.set_num_threads(2)
  self.device=torch.device('cuda' if torch.cuda.is_available() else 'cpu')
  for key in ['skin_gate','vit']+(['efficientnet'] if with_efficientnet else []):
   for file,(size,sha) in SOURCES[key][2].items():
    if not matches(root/key/file,size,sha):raise RuntimeError(f'{key}/{file} missing or checksum mismatch; run download_pretrained.py')
  self.gate_processor=CLIPProcessor.from_pretrained(root/'skin_gate',local_files_only=True)
  opts=ort.SessionOptions();opts.intra_op_num_threads=2;opts.inter_op_num_threads=1
  self.gate=ort.InferenceSession(str(root/'skin_gate/onnx/model_quantized.onnx'),sess_options=opts,providers=['CPUExecutionProvider'])
  self.vit_processor=AutoImageProcessor.from_pretrained(root/'vit',local_files_only=True)
  self.vit=AutoModelForImageClassification.from_pretrained(root/'vit',local_files_only=True,use_safetensors=True,trust_remote_code=False).to(self.device).eval()
  keys=[self.vit.config.id2label[i] for i in range(22)]
  normalized=lambda x: ''.join(c for c in x.lower() if c.isalnum())
  # The published mapping uses 'Seborrh Keratoses' rather than 'Seborrheic Keratoses'.
  expected=['Acne','Actinic Keratosis','Benign Tumors','Bullous','Candidiasis','Drug Eruption','Eczema','Infestations Bites','Lichen','Lupus','Moles','Psoriasis','Rosacea','Seborrh Keratoses','Skin Cancer','Sun Sunlight Damage','Tinea','Unknown Normal','Vascular Tumors','Vasculitis','Vitiligo','Warts']
  if list(map(normalized,keys))!=list(map(normalized,expected)):raise ValueError('ViT label order mismatch')
  self.efficient=None;self.model_names=['CLIP experimental skin relevance gate','PacificRM ViT-Base']
  if with_efficientnet:
   from torchvision import models,transforms
   from torch import nn
   model=models.efficientnet_b0(weights=None);model.classifier=nn.Sequential(nn.Dropout(.4,inplace=True),nn.Linear(model.classifier[1].in_features,22))
   # Explicitly restrict pickle to weights-only loading and verify SHA-256 above.
   model.load_state_dict(torch.load(root/'efficientnet/efficientnet_b0_skin_disease_74_9_acc.pth',map_location='cpu',weights_only=True),strict=True)
   self.efficient=model.to(self.device).eval();self.efficient_transform=transforms.Compose([transforms.Resize((300,300)),transforms.ToTensor(),transforms.Normalize([.485,.456,.406],[.229,.224,.225])]);self.model_names.append('PacificRM EfficientNet-B0')
 def relevance(self,im):
  input_batch=self.gate_processor(text=PROMPTS,images=im,padding=True,return_tensors='np')
  allowed={i.name:i for i in self.gate.get_inputs()};feed={}
  for k in allowed:
   if k not in input_batch:raise RuntimeError('Gate input mismatch: '+k)
   val=np.asarray(input_batch[k]);typ=allowed[k].type
   feed[k]=val.astype(np.float32 if typ=='tensor(float)' else np.int64)
  output={o.name:v for o,v in zip(self.gate.get_outputs(),self.gate.run(None,feed))}
  raw=np.asarray(output['logits_per_image'],dtype=np.float64).reshape(-1)
  if raw.size!=len(PROMPTS) or not np.isfinite(raw).all():raise RuntimeError('Invalid gate logits')
  p=np.exp(raw-max(raw));p/=sum(p);skin=float(sum(p[:3]));strong=float(max(p[:3]));negative=float(max(p[3:]));return skin,strong-negative
 def classifier_outputs(self,im):
  torch=self.torch;out=[]
  with torch.inference_mode():
   b=self.vit_processor(images=im,return_tensors='pt');logits=self.vit(**{k:v.to(self.device) for k,v in b.items()}).logits
   out.append(('PacificRM ViT-Base',torch.softmax(logits,dim=-1)[0].cpu().numpy()))
   if self.efficient is not None:
    logits=self.efficient(self.efficient_transform(im).unsqueeze(0).to(self.device));out.append(('PacificRM EfficientNet-B0',torch.softmax(logits,dim=-1)[0].cpu().numpy()))
  for name,p in out:
   if p.shape!=(22,) or not np.isfinite(p).all() or abs(float(sum(p))-1)>.01:raise RuntimeError('Invalid classifier output: '+name)
  return out
 def analyze(self,im):
  with self.lock:
   return self._run(im)
 def _run(self,im):
  skin,margin=self.relevance(im)
  stages=[{'name':'Image quality','state':'passed','detail':'Photographic thresholds passed.'}]
  if skin<SKIN_SCORE or margin<SKIN_MARGIN:
   stages += [{'name':'Skin relevance','state':'stopped','detail':'Experimental CLIP gate did not establish skin-image relevance.'},{'name':'Disease classifiers','state':'skipped','detail':'Classification not run.'}]
   return {'status':'research_gate_rejected','message':'Unable to establish that this is an appropriate skin research image. Disease classification was skipped. This does not confirm that skin is absent.','pipeline_stages':stages,'skin_presence':'unverified'}
  stages.append({'name':'Skin relevance','state':'provisional','detail':'Experimental gate passed; not clinically verified.'})
  raw=self.classifier_outputs(im)
  top=[(name,int(np.argmax(p)),float(np.max(p))) for name,p in raw]
  uncertain=any(i==17 or score<DISEASE_SCORE for _,i,score in top) or len({i for _,i,_ in top})!=1
  stages.append({'name':'Disease classifiers','state':'stopped' if uncertain else 'experimental','detail':'Unknown label, weak score, or model disagreement.' if uncertain else 'Raw model scores computed; not calibrated or a diagnosis.'})
  if uncertain:return {'status':'unknown','message':'Experimental classifiers did not produce a consistent supported research category. No disease label is displayed.','pipeline_stages':stages,'skin_presence':'experimental_gate_passed'}
  obs=[{'model':name,'label':LABELS22[i],'raw_score':score} for name,i,score in top]
  return {'status':'research_unvalidated','message':'Experimental dataset-label outputs only. These public models and relevance thresholds have not been independently validated for patient assessment.','pipeline_stages':stages,'skin_presence':'experimental_gate_passed','model_observations':obs}
