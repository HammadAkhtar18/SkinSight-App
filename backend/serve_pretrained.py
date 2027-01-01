"""Explicit opt-in for local academic inference. Never deploy as medical diagnosis."""
import os
import app as api
from pretrained_pipeline import PublicResearchPipeline
api.public_pipeline=PublicResearchPipeline(os.getenv('SKINSIGHT_PRETRAINED_DIR','pretrained_models'),with_efficientnet=os.getenv('SKINSIGHT_WITH_EFFICIENTNET','0')=='1')
app=api.app
