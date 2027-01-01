# ogni funzione anonima della copia dice il suo file e la sua riga, quando parte
import re,glob,os,sys
n=0
for p in sorted(glob.glob(os.path.join(sys.argv[1],'*.gd'))):
    L=open(p).read().split('\n'); o=[]; b=os.path.basename(p)
    for i,l in enumerate(L):
        m=re.search(r'(tween_method|tween_callback|_dopo|timeout\.connect)\(.*?func\([^()]*\)(?: *-> *\w+)? *:',l)
        if not m or l.lstrip().startswith('#'): o.append(l); continue
        resto=l[m.end():]; d=f'print("SPIA {b}:{i+1}")'
        if resto.split('#')[0].strip()=='':
            k=i+1
            while L[k].strip()=='': k+=1
            o.append(l); o.append(re.match(r'\s*',L[k]).group(0)+d)
        else: o.append(l[:m.end()]+' '+d+'; '+resto.lstrip())
        n+=1
    open(p,'w').write('\n'.join(o))
print(n,'funzioni con la spia')
