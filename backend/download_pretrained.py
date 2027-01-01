"""Fetch exact public research weights locally, never transfer patient images to a model provider."""
import argparse, hashlib, pathlib, urllib.request, concurrent.futures, json
SOURCES={
 'skin_gate':('Xenova/clip-vit-base-patch32','6b7c523703ae26e39be4b03774966f8571c7f523',{
   'onnx/model_quantized.onnx':(153695702,'0898a3facfdb27f0a041e57649b4989cfd094e4a0040d6ae75ed69917dfc7328'),
   'config.json':(4524,None),'preprocessor_config.json':(520,None),'tokenizer.json':(2224119,None),'merges.txt':(524619,None),'special_tokens_map.json':(472,None),'tokenizer_config.json':(775,None),'vocab.json':(862328,None)}),
 'vit':('LaurianeMD/vit-skin-disease','1b4fccab2c8b83bf6964e394c40f0dcdd21b1d1c',{
   'model.safetensors':(343285496,'3d85c0ef41fc65937401ae1fa5cc37a8ec139754ef5e1e21539603417c6ae29c'),'config.json':(1628,None),'preprocessor_config.json':(351,None)}),
 'efficientnet':('smon2006/skin-disease-detection','f5a85ae34b1d537537d24352ffce17d1dc01a826',{
   'efficientnet_b0_skin_disease_74_9_acc.pth':(16452691,'d6772b3b2363e75366c15b4a63585362d568c8e764877358e65018118abac2b6')})
}
def matches(path,size,sha):
 if not path.is_file() or path.stat().st_size!=size:return False
 if sha:
  with path.open('rb') as f:return hashlib.file_digest(f,'sha256').hexdigest()==sha
 return True

def fetch(root,kind):
 repo,rev,files=SOURCES[kind]
 for name,(size,sha) in files.items():
  dest=root/kind/name;dest.parent.mkdir(parents=True,exist_ok=True)
  if matches(dest,size,sha):continue
  temp=dest.with_suffix(dest.suffix+'.partial')
  url=f'https://huggingface.co/{repo}/resolve/{rev}/{name}'
  req=urllib.request.Request(url,headers={'User-Agent':'SkinSight-Academic-Research/3.0'})
  count=0;digest=hashlib.sha256()
  try:
   with urllib.request.urlopen(req,timeout=120) as src,temp.open('wb') as out:
    while True:
     chunk=src.read(1024*1024)
     if not chunk:break
     count+=len(chunk)
     if count>size:raise ValueError('Unexpected size: '+name)
     out.write(chunk);digest.update(chunk)
   if count!=size or (sha and digest.hexdigest()!=sha):raise ValueError('Unexpected size/hash: '+name)
   temp.replace(dest);print(f'{kind}: verified {name} ({count:,} bytes)',flush=True)
  finally:temp.unlink(missing_ok=True)
 return kind

def main():
 p=argparse.ArgumentParser();p.add_argument('--directory',type=pathlib.Path,default=pathlib.Path('pretrained_models'));p.add_argument('--with-efficientnet',action='store_true',help='Research-only checkpoint; publisher has not declared a reuse license. Verify permission before redistribution/commercial use.');a=p.parse_args()
 kinds=['skin_gate','vit']+(['efficientnet'] if a.with_efficientnet else [])
 with concurrent.futures.ThreadPoolExecutor(max_workers=3) as pool:
  jobs={pool.submit(fetch,a.directory,k):k for k in kinds}
  failed=[]
  for fut in concurrent.futures.as_completed(jobs):
   try: print('Ready:',fut.result(),flush=True)
   except Exception as e: failed.append(jobs[fut]); print(f'{jobs[fut]} unavailable: {type(e).__name__}: {e}',flush=True)
  if failed:raise SystemExit(1)
if __name__=='__main__':main()
