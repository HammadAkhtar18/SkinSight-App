import io, unittest
import numpy as np
from PIL import Image
from fastapi.testclient import TestClient
import app as mod

client=TestClient(mod.app)
def png(a):
    f=io.BytesIO(); Image.fromarray(a.astype('uint8')).save(f,format='PNG'); return f.getvalue()
def sample():
    y,x=np.indices((320,320)); return png(100+60*((x//8+y//8)%2))
def send(data): return client.post('/v1/assess',content=data,headers={'Content-Type':'image/png'})
class ApiTests(unittest.TestCase):
    def tearDown(self): mod.engine=None
    def test_contract(self):
        self.assertEqual(len(client.get('/v1/classes').json()['classes']),21)
        self.assertFalse(client.get('/v1/health').json()['model_ready'])
    def test_dark(self):
        r=send(png(np.zeros((320,320)))); self.assertEqual(r.status_code,200); self.assertEqual(r.json()['status'],'rejected'); self.assertIsNone(r.json()['prediction'])
    def test_image_quality_ok_but_no_model(self):
        r=send(sample()); self.assertEqual(r.json()['status'],'unavailable'); self.assertIsNone(r.json()['prediction']); self.assertIsNone(r.json()['confidence']); self.assertEqual(r.headers['cache-control'],'no-store')
    def test_invalid(self): self.assertEqual(send(b'bad').status_code,422)
    def test_empty(self): self.assertEqual(send(b'').status_code,400)
    def test_oversize(self): self.assertEqual(send(b'a'*(mod.MAX_BYTES+1)).status_code,413)
    def test_nonimage(self): self.assertEqual(client.post('/v1/assess',json={}).status_code,415)
    def test_guest_cannot_reach_research_engine(self):
        class Fake:
            def predict(self, im): raise AssertionError('guest reached research engine')
        mod.engine=Fake()
        self.assertEqual(send(sample()).json()['status'],'unavailable')
    def test_unverified_engine_abstains(self):
        class Fake:
            def predict(self,im): return mod.ResearchPrediction(label='Acne',confidence=.99,model_version='test-only',calibrated=False,known_domain=True,skin_verified=True)
        mod.engine=Fake(); self.assertEqual(mod.report(sample(),experimental=True)['status'],'unknown')
    def test_unsupported_engine_label_abstains(self):
        class Fake:
            def predict(self,im): return mod.ResearchPrediction(label='Unsupported',confidence=.99,model_version='test-only',calibrated=True,known_domain=True,skin_verified=True)
        mod.engine=Fake(); self.assertEqual(mod.report(sample(),experimental=True)['status'],'unknown')
    def test_engine_exception_abstains(self):
        class Fake:
            def predict(self,im): raise RuntimeError('private detail')
        mod.engine=Fake(); r=mod.report(sample(),experimental=True); self.assertIsNone(r['prediction']); self.assertNotIn('private detail',str(r))
