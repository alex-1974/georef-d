from pathlib import Path
import subprocess, tarfile, io, json, hashlib, random
from fractions import Fraction
root=Path('/tmp/georef-compiler-independent-review')
repo=Path('/home/alexander/Dokumente/ChatGPT/georef-controlled-compilers')
base='e12aa193e9661ae95eb841708535d2b6a1cfb233'
head=subprocess.check_output(['git','rev-parse','HEAD'],cwd=repo,text=True).strip()
assert head=='d0fe422c2b6fa26f10aa59f4a5149606c18d36a8'
identity={'base':base,'head':head,'branch':subprocess.check_output(['git','branch','--show-current'],cwd=repo,text=True).strip(),'status_before':subprocess.check_output(['git','status','--porcelain=v1'],cwd=repo,text=True),'platform':subprocess.check_output(['uname','-a'],text=True).strip()}
for label,rev in [('base',base),('head',head)]:
    dest=root/label; dest.mkdir(exist_ok=True)
    data=subprocess.check_output(['git','archive',rev,'source'],cwd=repo)
    with tarfile.open(fileobj=io.BytesIO(data)) as archive: archive.extractall(dest,filter='data')
    identity[label+'_source_sha256']={str(p.relative_to(dest)):hashlib.sha256(p.read_bytes()).hexdigest() for p in sorted(dest.rglob('*.d'))}
(root/'identity.json').write_text(json.dumps(identity,indent=2)+'\n')
(root/'production.diff').write_bytes(subprocess.check_output(['git','diff',base,head,'--','source'],cwd=repo))
policies={}
for p in (repo/'.workspace').glob('*.md'):
    policies[str(p)]={'sha256':hashlib.sha256(p.read_bytes()).hexdigest()}
(root/'policy-identity.json').write_text(json.dumps(policies,indent=2)+'\n')
# Independent 2D scalar arithmetic with exact rational oracle; no library calls.
rng=random.Random(92154)
cases=[]
while len(cases)<64:
    a=[[rng.randint(-4,4) for _ in range(2)] for _ in range(2)]
    det=a[0][0]*a[1][1]-a[0][1]*a[1][0]
    if det not in (-8,-4,-2,-1,1,2,4,8): continue
    b=[[rng.randint(-4,4) for _ in range(2)] for _ in range(2)]
    u=[rng.randint(-8,8) for _ in range(2)]; v=[rng.randint(-8,8) for _ in range(2)]; p=[rng.randint(-8,8) for _ in range(2)]
    ap=[a[0][0]*p[0]+a[0][1]*p[1]+u[0],a[1][0]*p[0]+a[1][1]*p[1]+u[1]]
    bp=[b[0][0]*ap[0]+b[0][1]*ap[1]+v[0],b[1][0]*ap[0]+b[1][1]*ap[1]+v[1]]
    product=[[b[r][0]*a[0][c]+b[r][1]*a[1][c] for c in range(2)] for r in range(2)]
    off=[b[r][0]*u[0]+b[r][1]*u[1]+v[r] for r in range(2)]
    inverse=[[Fraction(a[1][1],det),Fraction(-a[0][1],det)],[Fraction(-a[1][0],det),Fraction(a[0][0],det)]]
    inv_off=[-(inverse[r][0]*u[0]+inverse[r][1]*u[1]) for r in range(2)]
    cases.append(dict(a=a,b=b,u=u,v=v,p=p,ap=ap,bp=bp,product=product,off=off,inverse=inverse,inv_off=inv_off))
def lit(x):
    if isinstance(x,list): return '['+','.join(lit(y) for y in x)+']'
    return str(float(x))
fields=['a','b','u','v','p','ap','bp','product','off','inverse','inv_off']
text='module fixtures;\nstruct Case { double[2][2] a,b; double[2] u,v,p,ap,bp; double[2][2] product; double[2] off; double[2][2] inverse; double[2] inv_off; }\nenum Case[] cases = [\n'
text+=',\n'.join('Case('+','.join(lit(c[k]) for k in fields)+')' for c in cases)+'\n];\n'
(root/'fixtures.d').write_text(text)
(root/'oracle.json').write_text(json.dumps(cases,default=str,indent=2)+'\n')
print('Exported exact committed sources; generated 64 independent rational-oracle 2D cases.')
