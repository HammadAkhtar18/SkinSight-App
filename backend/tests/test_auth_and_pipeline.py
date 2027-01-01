import tempfile,unittest,sqlite3
from pathlib import Path
from fastapi.testclient import TestClient
from PIL import Image
import numpy as np, io
import auth,app as mod

class AuthTests(unittest.TestCase):
 def setUp(self):
  self.temp=tempfile.TemporaryDirectory();auth.DB=Path(self.temp.name)/'accounts.sqlite';auth._requests.clear();self.c=TestClient(mod.app)
 def tearDown(self):
  mod.public_pipeline=None;self.temp.cleanup()
 def signup(self):return self.c.post('/v1/auth/signup',json={'name':'Test Researcher','email':'test@example.invalid','password':'long-passphrase-example'})
 def test_signup_login_logout(self):
  r=self.signup();self.assertEqual(r.status_code,201);t=r.json()['access_token'];headers={'Authorization':'Bearer '+t};self.assertEqual(self.c.get('/v1/auth/me',headers=headers).json()['account']['name'],'Test Researcher')
  with sqlite3.connect(auth.DB) as db:
   self.assertNotIn(b'long-passphrase-example',db.execute('SELECT password_hash FROM accounts').fetchone());self.assertNotEqual(db.execute('SELECT token_hash FROM sessions').fetchone()[0],t)
  self.assertEqual(self.c.post('/v1/auth/login',json={'email':'test@example.invalid','password':'wrong'}).status_code,401)
  self.assertEqual(self.c.post('/v1/auth/login',json={'email':'test@example.invalid','password':'long-passphrase-example'}).status_code,200)
  self.assertEqual(self.c.post('/v1/auth/logout',headers=headers).status_code,200);self.assertEqual(self.c.get('/v1/auth/me',headers=headers).status_code,401)
 def test_validation(self):
  self.assertEqual(self.c.post('/v1/auth/signup',json={'name':'Test','email':'test@example.invalid','password':'weak'}).status_code,422)
  self.assertEqual(self.signup().status_code,201);self.assertEqual(self.signup().status_code,409)
 def test_experimental_requires_account_and_explicit_consent(self):
  class Fake:
   model_names=['gate','classifier']
   calls=0
   def analyze(self,img):
    self.calls+=1;return {'status':'research_gate_rejected','message':'Rejected','pipeline_stages':[{'name':'Skin relevance','state':'stopped','detail':'test'}]}
  mod.public_pipeline=Fake()
  y,x=np.indices((320,320));b=io.BytesIO();Image.fromarray(np.uint8(100+60*((x//8+y//8)%2))).save(b,format='PNG');raw=b.getvalue()
  h={'Content-Type':'image/png','X-Research-Consent':'academic-only'}
  self.assertEqual(self.c.post('/v1/assess',content=raw,headers=h).status_code,401)
  resp=self.c.post('/v1/assess',content=raw,headers={'Content-Type':'image/png'});self.assertEqual(resp.json()['status'],'unavailable');self.assertEqual(mod.public_pipeline.calls,0)
  t=self.signup().json()['access_token'];h['Authorization']='Bearer '+t
  d=self.c.post('/v1/assess',content=raw,headers=h).json();self.assertEqual(d['status'],'research_gate_rejected');self.assertIsNone(d['prediction']);self.assertIsNone(d['confidence']);self.assertEqual(mod.public_pipeline.calls,1)
 def test_pipeline_stops_before_disease_if_gate_fails(self):
  # No model dependencies needed for this control-order unit test.
  from pretrained_pipeline import PublicResearchPipeline
  p=PublicResearchPipeline.__new__(PublicResearchPipeline);p.relevance=lambda image:(0.01,-.8)
  def must_not_run(_):raise AssertionError('Disease classifier invoked for rejected input')
  p.classifier_outputs=must_not_run
  d=p._run(Image.new('RGB',(320,320)));self.assertEqual(d['status'],'research_gate_rejected')
 def test_unknown_or_disagreement_no_forced_label(self):
  from pretrained_pipeline import PublicResearchPipeline
  p=PublicResearchPipeline.__new__(PublicResearchPipeline);p.relevance=lambda _:(.9,.8)
  a=np.zeros(22);a[17]=1;p.classifier_outputs=lambda _: [('ViT',a)]
  self.assertEqual(p._run(Image.new('RGB',(320,320)))['status'],'unknown')
  b=np.zeros(22);b[0]=1;c=np.zeros(22);c[6]=1;p.classifier_outputs=lambda _: [('ViT',b),('EffNet',c)]
  self.assertEqual(p._run(Image.new('RGB',(320,320)))['status'],'unknown')

 def test_consistent_raw_scores_stay_experimental(self):
  from pretrained_pipeline import PublicResearchPipeline
  p=PublicResearchPipeline.__new__(PublicResearchPipeline);p.relevance=lambda _:(.9,.8)
  a=np.zeros(22);a[0]=.9;a[1]=.1
  p.classifier_outputs=lambda _: [('ViT',a),('EffNet',a)]
  r=p._run(Image.new('RGB',(320,320)))
  self.assertEqual(r['status'],'research_unvalidated');self.assertEqual(len(r['model_observations']),2);self.assertNotIn('confidence',r);self.assertNotIn('prediction',r)
