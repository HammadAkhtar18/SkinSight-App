import io, os, unittest
from unittest.mock import patch
from fastapi.testclient import TestClient
from PIL import Image
import numpy as np
import auth, app as mod

TOKEN='testheader.testpayload.test-signature-123456789'
HEADERS={'Authorization':'Bearer '+TOKEN}
CLAIMS={'uid':'test-firebase-uid','name':'Test Researcher','email':'researcher@example.invalid','firebase':{'sign_in_provider':'password'},'email_verified':False}

class AuthTests(unittest.TestCase):
 def setUp(self):
  self.c=TestClient(mod.app)
  self.cfg=patch.dict(os.environ,{'SKINSIGHT_FIREBASE_PROJECT_ID':'skinsight-test'},clear=True)
  self.cfg.start()
  self.admin=patch('auth.admin_app',return_value=object());self.admin.start()
  self.verify=patch('auth.firebase_auth.verify_id_token',return_value=CLAIMS)
  self.mock_verify=self.verify.start()
 def tearDown(self):
  mod.public_pipeline=None
  self.verify.stop();self.admin.stop();self.cfg.stop()
 def test_verified_identity(self):
  r=self.c.get('/v1/auth/me',headers=HEADERS)
  self.assertEqual(r.status_code,200);self.assertEqual(r.json()['account']['id'],'test-firebase-uid')
  self.assertTrue(self.mock_verify.call_args.kwargs['check_revoked'])
  # Old local auth routes are no longer mounted.
  self.assertEqual(self.c.post('/v1/auth/signup',json={}).status_code,404)
  self.assertEqual(self.c.post('/v1/auth/login',json={}).status_code,404)
 def test_missing_and_bad_token(self):
  self.assertEqual(self.c.get('/v1/auth/me').status_code,401)
  self.assertEqual(self.c.get('/v1/auth/me',headers={'Authorization':'Bearer local-sqlite-token'}).status_code,401)
  self.mock_verify.side_effect=auth.firebase_auth.InvalidIdTokenError('test-only')
  self.assertEqual(self.c.get('/v1/auth/me',headers=HEADERS).status_code,401)
 def test_revoked_or_wrong_provider(self):
  self.mock_verify.side_effect=auth.firebase_auth.RevokedIdTokenError('test-only')
  self.assertEqual(self.c.get('/v1/auth/me',headers=HEADERS).status_code,401)
  self.mock_verify.side_effect=None
  self.mock_verify.return_value={**CLAIMS,'firebase':{'sign_in_provider':'anonymous'}}
  self.assertEqual(self.c.get('/v1/auth/me',headers=HEADERS).status_code,401)
 def test_unconfigured_and_unsafe_emulator_fail_closed(self):
  with patch.dict(os.environ,{},clear=True):
   self.assertEqual(self.c.get('/v1/auth/me',headers=HEADERS).status_code,503)
  with patch.dict(os.environ,{'FIREBASE_AUTH_EMULATOR_HOST':'127.0.0.1:9099'},clear=False):
   self.assertEqual(self.c.get('/v1/auth/me',headers=HEADERS).status_code,503)
  self.mock_verify.assert_not_called()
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
  h.update(HEADERS)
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
