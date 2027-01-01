"""Explicit opt-in entry point for a locally verified research model bundle."""
import os
import app as api
from onnx_engine import OnnxResearchEngine
manifest=os.environ.get('SKINSIGHT_RESEARCH_MANIFEST')
if not manifest: raise RuntimeError('Provide independently evaluated research bundle manifest; otherwise run app:app for quality-only mode.')
api.engine=OnnxResearchEngine(manifest)
app=api.app
