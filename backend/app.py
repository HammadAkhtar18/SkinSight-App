"""SkinSight academic API: bounded uploads, quality analysis and fail-closed inference."""
import io, os, warnings, math
from typing import Protocol
from datetime import datetime, timezone
from uuid import uuid4
import numpy as np
from PIL import Image, ImageOps, UnidentifiedImageError
from fastapi import FastAPI, Request, HTTPException
from fastapi.middleware.cors import CORSMiddleware
from pydantic import BaseModel, Field, ConfigDict
from auth import router as auth_router,current_user
from starlette.concurrency import run_in_threadpool

CLASSES = ['Acne','Actinic Keratosis','Benign Tumors','Bullous','Candidiasis','Drug Eruption','Eczema','Infestations / Bites','Lichen','Lupus','Moles','Psoriasis','Rosacea','Seborrheic Keratoses','Skin Cancer','Sun / Sunlight Damage','Tinea','Vascular Tumors','Vasculitis','Vitiligo','Warts']
DISCLAIMER = 'Academic research prototype. It cannot diagnose, confirm or exclude a condition. Consult a qualified dermatologist for assessment.'
MAX_BYTES = 8 * 1024 * 1024
MAX_PIXELS = 16_000_000
Image.MAX_IMAGE_PIXELS = MAX_PIXELS

class Quality(BaseModel):
    decision: str
    width: int
    height: int
    brightness: float
    contrast: float
    sharpness: float
    noise_proxy: float
    warnings: list[str]
    skin_presence: str = 'unverified'

class ResearchPrediction(BaseModel):
    """Only a separately validated research bundle can supply this contract."""
    model_config = ConfigDict(extra='forbid')
    label: str
    confidence: float = Field(ge=0, le=1, allow_inf_nan=False)
    model_version: str
    calibrated: bool
    known_domain: bool
    skin_verified: bool

class ResearchEngine(Protocol):
    def predict(self, image: Image.Image) -> ResearchPrediction | None: ...

# Intentionally no diagnosis-capable weights are shipped. Supply an independently
# evaluated implementation in a local integration, never an uncalibrated argmax.
engine: ResearchEngine | None = None
public_pipeline = None  # explicitly loaded by serve_pretrained.py
app = FastAPI(title='SkinSight Academic API',version='1.0.0')
origins = [x.strip() for x in os.getenv('SKINSIGHT_CORS_ORIGINS', 'http://localhost:8080,http://127.0.0.1:8080').split(',') if x.strip()]
if '*' in origins: raise ValueError('Explicit CORS origins required.')
app.add_middleware(CORSMiddleware,allow_origins=origins,allow_credentials=False,allow_methods=['GET','POST'],allow_headers=['Content-Type','Authorization','X-Research-Consent'])
app.include_router(auth_router)

@app.middleware('http')
async def no_cache(request, call_next):
    response = await call_next(request)
    response.headers['Cache-Control'] = 'no-store'
    response.headers['X-Content-Type-Options'] = 'nosniff'
    return response

@app.get('/v1/health')
def health():
    return {'status':'ok','mode':'research-prototype','model_ready': engine is not None, 'pretrained_ready': public_pipeline is not None, 'pretrained_models': public_pipeline.model_names if public_pipeline else [], 'class_count':len(CLASSES),'image_retention':'none','authentication':'firebase'}

@app.get('/v1/classes')
def classes():
    return {'taxonomy':'pacificrm-v6-21','classes':CLASSES,'disclaimer':DISCLAIMER}

def decode_image(raw: bytes) -> Image.Image:
    try:
        with warnings.catch_warnings():
            warnings.simplefilter('error',Image.DecompressionBombWarning)
            with Image.open(io.BytesIO(raw)) as source:
                if source.format not in ('JPEG','PNG','WEBP') or getattr(source,'is_animated',False):
                    raise ValueError('unsupported format')
                if source.width*source.height>MAX_PIXELS: raise ValueError('too many pixels')
                source.verify()
            with Image.open(io.BytesIO(raw)) as source:
                # EXIF handled, original metadata discarded from downstream input.
                return ImageOps.exif_transpose(source).convert('RGB').copy()
    except (ValueError, OSError, SyntaxError, UnidentifiedImageError, Image.DecompressionBombError, Image.DecompressionBombWarning):
        raise HTTPException(422,'Invalid or unsupported still image. Use JPEG, PNG or WebP.')

def assess(im: Image.Image) -> Quality:
    w,h = im.size
    g=np.asarray(im.convert('L').resize((256,256)),dtype=np.float32)
    brightness=float(g.mean()); contrast=float(g.std())
    center=g[1:-1,1:-1]; lap=g[:-2,1:-1]+g[2:,1:-1]+g[1:-1,:-2]+g[1:-1,2:]-4*center
    sharp=float(lap.var()); noise=float(np.median(np.abs(lap-np.median(lap))))
    severe=[]; caution=[]
    if min(w,h)<224: severe.append('Image resolution is too low. Use at least 224 pixels on each side.')
    if max(w,h)/min(w,h)>5: severe.append('Image is unusually narrow or wide. Retake a closer photo.')
    if min(brightness,255-brightness)<20: severe.append('Extreme exposure. Retake in even lighting.')
    if float((g<6).mean())>0.45 or float((g>249).mean())>0.45: severe.append('Large clipped dark or bright areas.')
    if sharp<12: severe.append('Image appears very blurry or lacks visible detail.')
    if not severe:
        if brightness<45 or brightness>215: caution.append('Lighting may be uneven. Retake with even lighting.')
        if contrast<18: caution.append('Low contrast. Retake without strong shadows or glare.')
        if noise>45: caution.append('High texture/noise proxy. Retake a clear photo.')
    return Quality(decision='reject' if severe else 'warn' if caution else 'pass',width=w,height=h,brightness=round(brightness,2),contrast=round(contrast,2),sharpness=round(sharp,2),noise_proxy=round(noise,2),warnings=severe+caution)

def report(raw:bytes, experimental=False):
    im=decode_image(raw); q=assess(im)
    base={'id':str(uuid4()),'created_at':datetime.now(timezone.utc).isoformat(),'quality':q.model_dump(),'prediction':None,'confidence':None,'disclaimer':DISCLAIMER,'model_version':None,'research_only':True}
    if q.decision=='reject': return dict(base,status='rejected',message='Retake the image before analysis.',pipeline_stages=[{'name':'Image quality','state':'stopped','detail':'Photographic quality gate rejected input.'},{'name':'Skin relevance','state':'skipped','detail':'Image must pass quality first.'},{'name':'Disease classifiers','state':'skipped','detail':'Classification not run.'}])
    if q.decision=='warn': return dict(base,status='retake',message='Image quality needs improvement. No prediction was made.',pipeline_stages=[{'name':'Image quality','state':'stopped','detail':'Retake advised before inference.'},{'name':'Skin relevance','state':'skipped','detail':'Image must pass quality first.'},{'name':'Disease classifiers','state':'skipped','detail':'Classification not run.'}])
    if experimental and public_pipeline is not None:
        try:
            observation=public_pipeline.analyze(im)
            base['pipeline_stages']=observation['pipeline_stages']
            base['quality']['skin_presence']=observation.get('skin_presence','unverified')
            return dict(base,status=observation['status'],message=observation['message'],model_observations=observation.get('model_observations',[]))
        except Exception:
            return dict(base,status='unavailable',message='The experimental research models could not complete the assessment.')
    if not experimental or engine is None: return dict(base,status='unavailable',message='Image quality checks passed. Sign in and enable research comparison to run an available research classifier.' if not experimental else 'Image quality checks passed. No validated research classifier is connected.')
    try: p=engine.predict(im)
    except Exception: return dict(base,status='unavailable',message='The research model could not complete the assessment.')
    if p is None or not (p.calibrated and p.known_domain and p.skin_verified and p.label in CLASSES and math.isfinite(p.confidence)):
        return dict(base,status='unknown',message='Unable to identify a supported category reliably.')
    base['quality']['skin_presence']='verified_by_research_engine'
    return dict(base,status='research_result',prediction=p.label,confidence=p.confidence,model_version=p.model_version,message='Experimental category estimate only. Professional assessment is recommended.')

@app.post('/v1/assess')
async def analyze(request: Request):
    if request.headers.get('content-type','').split(';')[0].lower() not in ('image/jpeg','image/png','image/webp','application/octet-stream'):
        raise HTTPException(415,'Send JPEG, PNG or WebP image bytes.')
    length=request.headers.get('content-length')
    if length:
        try: n=int(length)
        except ValueError: raise HTTPException(400,'Invalid length.')
        if n<0: raise HTTPException(400,'Invalid length.')
        if n>MAX_BYTES: raise HTTPException(413,'Image exceeds 8 MB.')
    experimental=request.headers.get('x-research-consent')=='academic-only'
    if experimental:
        # Reject unauthorized research requests before reading or decoding images.
        await run_in_threadpool(current_user,request)
    raw=bytearray()
    async for chunk in request.stream():
        if len(raw)+len(chunk)>MAX_BYTES: raise HTTPException(413,'Image exceeds 8 MB.')
        raw.extend(chunk)
    if not raw: raise HTTPException(400,'Image is empty.')
    return await run_in_threadpool(report,bytes(raw),experimental)
