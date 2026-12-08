from pathlib import Path
import subprocess, json, hashlib, platform
root=Path(__file__).resolve().parent
repo=Path('/home/alexander/Dokumente/ChatGPT/georef-controlled-compilers')
identity=json.loads((root/'identity.json').read_text())
results=json.loads((root/'results.json').read_text())
assert len(results)==14
head=[r for r in results if r['revision']=='head']; base=[r for r in results if r['revision']=='base']
assert len(head)==4 and all(r['compile_exit']==0 and r['run_exit']==0 for r in head)
assert len(base)==10
for r in base:
    if r['features'][0] in ('Affine','Dynamic'): assert r['compile_exit']==0 and r['run_exit']!=0
    else: assert r['compile_exit']!=0 and 'run_exit' not in r
now_head=subprocess.check_output(['git','rev-parse','HEAD'],cwd=repo,text=True).strip()
now_status=subprocess.check_output(['git','status','--porcelain=v1'],cwd=repo,text=True)
assert now_head==identity['head']
assert now_status==identity['status_before']
subprocess.run(['git','diff','--exit-code','HEAD','--','source'],cwd=repo,check=True)
for revision in ['head','base']:
    for relative,digest in identity[revision+'_source_sha256'].items():
        assert hashlib.sha256((root/revision/relative).read_bytes()).hexdigest()==digest
compilers={name:Path(path) for name,path in [('dmd-2.111.0','/home/alexander/dlang/dmd-2.111.0/linux/bin64/dmd'),('ldc-1.43.0','/home/alexander/dlang/ldc-1.43.0/bin/ldc2')]}
verification=dict(head=now_head,branch=subprocess.check_output(['git','branch','--show-current'],cwd=repo,text=True).strip(),status_after=now_status,status_preserved=True,tracked_source_clean=True,exported_source_hashes_verified=True,head_builds_passed=4,base_expected_failures=10,platform=platform.platform(),compilers={name:{'path':str(path),'sha256':hashlib.sha256(path.read_bytes()).hexdigest()} for name,path in compilers.items()})
(root/'verification.json').write_text(json.dumps(verification,indent=2)+'\n')
manifest={str(p.relative_to(root)):hashlib.sha256(p.read_bytes()).hexdigest() for p in root.rglob('*') if p.is_file() and 'bin' not in p.parts and p.name!='manifest.json'}
(root/'manifest.json').write_text(json.dumps(manifest,indent=2)+'\n')
print('VERIFIED: four head consumer builds pass; ten expected base failures reproduced; exact head, source hashes and checkout status preserved.')
