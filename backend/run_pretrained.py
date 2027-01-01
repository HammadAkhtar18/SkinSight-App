"""Download verified model assets and run the local educational service."""
import argparse, os, subprocess, sys
from pathlib import Path
p=argparse.ArgumentParser(description=__doc__);p.add_argument('--with-efficientnet',action='store_true');p.add_argument('--model-dir',type=Path,default=Path('pretrained_models'));a=p.parse_args()
base=Path(__file__).resolve().parent;target=a.model_dir.resolve();args=[sys.executable,str(base/'download_pretrained.py'),'--directory',str(target)]
if a.with_efficientnet:args.append('--with-efficientnet')
subprocess.run(args,check=True,cwd=base)
os.environ['SKINSIGHT_PRETRAINED_DIR']=str(target);os.environ['SKINSIGHT_WITH_EFFICIENTNET']='1' if a.with_efficientnet else '0'
os.chdir(base)
import uvicorn
uvicorn.run('serve_pretrained:app',host='127.0.0.1',port=8000)
