from pathlib import Path
import subprocess, json, hashlib, os
root=Path(__file__).resolve().parent
compilers={'dmd-2.111.0':Path('/home/alexander/dlang/dmd-2.111.0/linux/bin64/dmd'),'ldc-1.43.0':Path('/home/alexander/dlang/ldc-1.43.0/bin/ldc2')}
(root/'logs').mkdir(exist_ok=True); (root/'bin').mkdir(exist_ok=True)
results=[]
def run(name,cmd):
    p=subprocess.run([str(x) for x in cmd],cwd=root,text=True,stdout=subprocess.PIPE,stderr=subprocess.STDOUT,timeout=90,env={k:v for k,v in os.environ.items() if k not in ('DFLAGS','DUB_BUILD_TYPE')})
    (root/'logs'/f'{name}.log').write_text('cwd: '+str(root)+'\ncommand: '+json.dumps([str(x) for x in cmd])+'\n'+p.stdout+'\nexit_code: '+str(p.returncode)+'\n')
    return p.returncode,p.stdout
for name,compiler in compilers.items():
    run(name+'-version',[compiler,'--version'])
    for rev,mode,features in [('head','debug',['Affine','Ctfe','Dynamic','Markers','Pipeline']),('head','optimized',['Affine','Ctfe','Dynamic','Markers','Pipeline'])]+[('base','debug',[f]) for f in ['Affine','Ctfe','Dynamic','Markers','Pipeline']]:
        key='-'.join([name,rev,mode]+features)
        executable=root/'bin'/key
        cmd=[compiler,'-I'+str(root/rev/'source'),'-I'+str(root),'-of='+str(executable)]
        if mode=='optimized': cmd+=['-O','-inline'] if name.startswith('dmd') else ['-O2']
        cmd+=[('-version=' if name.startswith('dmd') else '--d-version=')+f for f in features]
        cmd += [root/'consumer.d',root/'fixtures.d']+sorted((root/rev/'source').rglob('*.d'))
        status,out=run(key+'-build',cmd)
        record=dict(compiler=name,revision=rev,mode=mode,features=features,compile_exit=status)
        if status==0:
            record['run_exit'],out=run(key+'-run',[executable])
        results.append(record)
        print(json.dumps(record),flush=True)
(root/'results.json').write_text(json.dumps(results,indent=2)+'\n')
manifest={str(p.relative_to(root)):hashlib.sha256(p.read_bytes()).hexdigest() for p in root.rglob('*') if p.is_file() and 'bin' not in p.parts and p.name!='manifest.json'}
(root/'manifest.json').write_text(json.dumps(manifest,indent=2)+'\n')
