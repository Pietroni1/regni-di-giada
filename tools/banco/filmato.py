# Monta in un video le riprese a fotogrammi del copione (`ripresa nome N`): python3 tools/banco/filmato.py uscita.mp4 prefisso cartella [prefisso cartella …]
import sys, glob, subprocess, os
usc=sys.argv[1]; coppie=list(zip(sys.argv[2::2],sys.argv[3::2]))
pezzi=[]
for i,(p,c) in enumerate(coppie):
    n=len(glob.glob(f'{c}/{p}_[0-9]*.jpg'))
    f=f'{usc}.{i}.mp4'
    subprocess.run(['ffmpeg','-y','-loglevel','error','-framerate','30','-i',f'{c}/{p}_%04d.jpg','-c:v','libx264','-pix_fmt','yuv420p','-crf','19','-preset','veryfast',f],check=True)
    pezzi.append(f); print(p,n)
lista=usc+'.txt'
open(lista,'w').write(''.join(f"file '{f}'\n" for f in pezzi))
subprocess.run(['ffmpeg','-y','-loglevel','error','-f','concat','-safe','0','-i',lista,'-c','copy',usc],check=True)
for f in pezzi+[lista]: os.remove(f)
