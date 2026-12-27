from cut import *
import os,sys,subprocess as sp, time
from functools import lru_cache
from threading import Lock
from concurrent.futures import ThreadPoolExecutor
import cv2 as cv
import numpy as np
import film
from film import W,H,smooth

guard=Lock()
master="links.mkv"
use_roll=True
base={}
size=0
for key in plates:
    base[key]=size
    size+=shots[key].n

def pickup(s,r):
    path,ss=plates[s.name]
    acc=None
    for i in range(1,ss+1):
        file=f'{path}_{ss*r+i:04d}.jpg'
        image=cv.imread(file,cv.IMREAD_COLOR)
        if image is None:raise IOError(file)
        if i==1:acc=image
        else:acc=cv.add(acc,image,dtype=cv.CV_16U)
    return cv.convertScaleAbs(acc,alpha=1./ss) if ss>1 else acc

def assemble():
    cmd=['ffmpeg','-v','error','-y','-f','rawvideo','-pix_fmt','bgr24','-s','2880x1620','-r','30','-i','pipe:0','-an','-c:v','libx264rgb','-threads','6','-preset','veryfast','-crf','9','-g','30','-sc_threshold','0','-pix_fmt','bgr24',master]
    p=sp.Popen(cmd,stdin=sp.PIPE)
    with ThreadPoolExecutor(max_workers=4) as pool:
        for tag in plates:
            s=shots[tag]
            for k in range(0,s.n,16):
                for pic in pool.map(lambda r:pickup(s,r),range(k,min(k+16,s.n))):
                    p.stdin.write(pic.data)
            print(tag,s.n,flush=True)
    p.stdin.close()
    assert p.wait()==0

@lru_cache(3)
def group(name,key):
    roll = Path(name).stem
    cap=cv.VideoCapture(f'../../design/trailer/{roll}/{key//2:03d}.mkv')
    assert cap.isOpened()
    cap.set(cv.CAP_PROP_POS_FRAMES,30*(key%2))
    block=[]
    for i in range(min(30,(size if name==master else source['total'])-30*key)):
        ok,frame=cap.read()
        if not ok:raise IOError(f'{name} {key}:{i}')
        block.append(frame)
    cap.release()
    return block

def lens(s,r):
    if s.name=='egg':
        # Stay wide enough to see the changing scale of the sun and both tips.
        m=1.-smooth(0.,42.,r)
        return [1.+.23*m,.50+.031*m,.50-.051*m-.051*m*np.sin(np.pi*min(1.,r/36.))]
    if s.name=='bowl':
        m=smooth(47,87,r)
        return [1.+.52*m,.5+.104*m,.5+.039*m]
    if s.name=='throw':
        m=1.-smooth(0.,52.,r)
        return [1.+.04*m,.50+.012*m,.50+.014*m]
    return film.lens(s,r/(s.n-1))

def camera(s,n):
    r=n-s.start
    src=s.pos(n)
    if s.name in plates:
        k=base[s.name]+r
        if use_roll:
            with guard: image=group(master,k//30)[k%30]
        else:image=pickup(s,r)
        key=lens(s,r)
        im,transform=film.fit(image,key)
        return im,src,transform@np.diag([image.shape[1]/1600.,image.shape[0]/900.,1.])
    ref=index[s.name]
    k=ref.start+r+int(s.a-ref.a)
    with guard:im=group('camera.mkv',k//30)[k%30]
    im=cv.resize(im,(W,H),interpolation=cv.INTER_AREA) if W!=1920 else im.copy()
    z,x,y=film.lens(ref,(k-ref.start)/(ref.n-1))
    x=np.clip(x,.5/z,1-.5/z)
    y=np.clip(y,.5/z,1-.5/z)
    return im,src,np.array([[W*z/1600,0,W*(.5-x*z)],[0,H*z/900,H*(.5-y*z)]])

film.frame_at=camera
if __name__=='__main__':
    if sys.argv[1]=='archive':
        assemble()
    elif sys.argv[1]=='samples':
        for i in sys.argv[2:]:
            cv.imwrite(f'f{i}.jpg',film.render(int(i)),[cv.IMWRITE_JPEG_QUALITY,94])
    else:
        film.export_video(sys.argv[1],*(int(i) for i in sys.argv[2:]))
