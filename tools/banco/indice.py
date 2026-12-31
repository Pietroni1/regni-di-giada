# Riporta in client/assets/modelli/indice.json l'elenco dei capi letto dai .glb dei due corpi (nodi «capo_<nome>[__parte]»).
# Con una cartella (quella di corpi.sh) mette insieme anche le misure della schiena dei due corpi in schiena.json.
import json, os, struct, sys
A=os.path.join(os.path.dirname(os.path.abspath(__file__)), '../../client/assets/modelli/'); p=A+'indice.json'
raw=open(p,encoding='utf-8').read(); d=json.loads(raw)
for c in ('base_uomo','base_donna'):
    b=open(A+c+'.glb','rb').read(); n=struct.unpack('<I',b[12:16])[0]; g=json.loads(b[20:20+n])
    nomi=[]
    for o in g['nodes']:
        k=o.get('name','')
        if k.startswith('capo_') and 'mesh' in o:
            k=k[5:].split('__')[0]
            if k not in nomi: nomi.append(k)
    v=d['modelli'][c]['capi']
    nuovi=[k for k in v if k in nomi]+[k for k in nomi if k not in v]
    if nuovi!=v: print(c,'aggiunti',[k for k in nuovi if k not in v],'tolti',[k for k in v if k not in nuovi])
    d['modelli'][c]['capi']=nuovi
open(p,'w',encoding='utf-8').write(json.dumps(d,ensure_ascii=False,indent=2 if '\n  ' in raw else None)+('\n' if raw.endswith('\n') else ''))
if len(sys.argv) > 1:
    tutte = {}
    for c in ('base_uomo', 'base_donna'):
        tutte.update(json.load(open(os.path.join(sys.argv[1], c, 'schiena.json'), encoding='utf-8')))
    open(A + 'schiena.json', 'w', encoding='utf-8').write(json.dumps(tutte, separators=(',', ':')) + '\n')
