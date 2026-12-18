"""Generate the desktop index after building the managed native archives."""
from pathlib import Path
import hashlib,json,zipfile
root=Path(__file__).parent
core=root/'core'
def digest(path):
 with path.open('rb') as f:return hashlib.file_digest(f,'sha256').hexdigest()
files=sorted(root.glob('Combat Mission */*/mod.json'))+sorted(root.glob('CMx2/*/mod.json'))
mods=[];ids=set()
with zipfile.ZipFile(core/'coke-mods.zip') as native:
 for file in files:
  m=json.loads(file.read_text(encoding="utf-8-sig"))
  assert m['id']==file.parent.name and m['id'] not in ids,file
  ids.add(m['id'])
  if m['kind']=='native':
   m['sha256']=hashlib.sha256(native.read(m['entry'])).hexdigest()
  if m['kind']=='content':
   zipfile_name=root/'assets'/m['entry']
   if zipfile_name.exists():assert digest(zipfile_name)==m['sha256'],file
  mods.append(m)
(core/'catalog.json').write_text(json.dumps(mods,indent=2,ensure_ascii=False)+'\n',encoding='utf8')
(core/'SHA256SUMS.txt').write_text(''.join(f'{digest(core/name)}  {name}\n' for name in ['catalog.json','PROFILES.zip','coke-mods.zip']),encoding='ascii')
print('Catalog entries:',len(mods))
