"""Generate the colour maps used by Ba and Liu. Run with Python, NumPy and OpenCV."""
from pathlib import Path

import cv2
import numpy as np

OUT = Path(__file__).resolve().parents[3]/'.local/ba_liu'
OUT.mkdir(parents=True,exist_ok=True)
rng = np.random.default_rng(762)
cv2.setNumThreads(2)


def grid(w,h):
    return np.meshgrid(np.arange(w,dtype='f'),np.arange(h,dtype='f'))


def noise(ref,dx=1,dy=None):
    h,w=ref.shape
    sample=rng.standard_normal((max(2,round(h/(dy or dx))),max(2,round(w/dx))),dtype=np.float32)
    return cv2.resize(sample,(w,h),interpolation=cv2.INTER_CUBIC)


def pull(layer,x,y):
    return cv2.remap(layer,x.astype('f'),y.astype('f'),cv2.INTER_LINEAR,borderMode=cv2.BORDER_WRAP)


def tone(a,b,t):
    return np.asarray(a,dtype='f')+(np.asarray(b,dtype='f')-np.asarray(a,dtype='f'))*np.clip(t,0,1)[...,None]


def store(name,arr):
    cv2.imwrite(str(OUT/(name+'.jpg')), np.clip(arr,0,255).astype('uint8')[:,:,::-1],
                [cv2.IMWRITE_JPEG_QUALITY,96,cv2.IMWRITE_JPEG_SAMPLING_FACTOR,cv2.IMWRITE_JPEG_SAMPLING_FACTOR_444])


def scumble():
    # Small hooked palette-knife ridges, broad clouding and stippled flecks.
    x,y=grid(1024,1024)
    u=x+.8*y+18*noise(x,72)+3*noise(x,19)+.5*noise(x,4)
    v=y-.5*x+12*np.sin(x/29)+10*noise(x,63)+2*noise(x,13)
    ridges=pull(.28*noise(x,21,2)+.25*noise(x,32,6)+.3*noise(x,8,2),u,v)
    flakes=noise(x,2)*.6+noise(x)*.45+noise(x,15,6)*.3
    ground=.24*noise(x,68)+.28*noise(x,14)+.12*noise(x,2)+.20*noise(x)
    brush=ground+ridges
    coral=tone([171,7,7],[253,66,23],.78+.35*brush)
    coral=tone(coral,[255,138,67],np.maximum(brush-.73,0)*.69+np.maximum(flakes-1.56,0)*.84)
    canvas=2.5*np.sin(u*2.2)+2*np.cos(v*1.2)
    store('coral',coral+(4*flakes+canvas)[...,None])
    cream=tone([225,174,115],[255,250,209],.78+.32*brush)
    store('canvas',cream+(4*flakes+canvas)[...,None])
    wash=tone([178,111,55],[255,229,184],.87+.37*brush)
    store('plaster',wash+(9*flakes+canvas)[...,None])


def tabby():
    x,y=grid(1408,832)
    # Coordinates run lengthwise from the root to the white tip.
    path=y+7*np.sin(x/55+y/80)+8*noise(x,100)+2*noise(x,22)
    fur=pull(noise(x,28,1.1)*.6+noise(x,16,2.6)*.56+noise(x,58,5)*.7,x,path)
    strand=pull(noise(x,10,1.1),x,path)
    p=x/1408+.007*fur+.019*np.sin(y/56-x/112)+.011*np.sin(y/23+x/164)+.005*strand
    light=fur*.1+noise(x,28,10)*.11+noise(x)*.036
    base=tone([243,138,31],[255,219,128],.69+light)
    ginger=tone([151,31,4],[247,87,3],.61+light)
    pale=tone([248,174,91],[255,248,220],.86+light)
    bands=.5+.5*np.cos(2*np.pi*(p-.065)*5.9)
    color=tone(base,ginger,(bands-.5)*4.4)
    color=tone(color,pale,(p-.766)*32)
    color=tone(color,[255,223,130],np.clip(fur-1.1,0,1)*.45)
    store('fur',color+(14*strand+14*fur+5*noise(x))[...,None])


def mint():
    x,y=grid(1024,768)
    u=x+6*noise(x,100)
    v=y+1.9*np.sin(x/90+y/68)+1.9*noise(x,107,65)+.6*noise(x,29,16)
    for _ in range(34):
        dx=x-rng.uniform(0,1024)
        dy=y-rng.uniform(0,768)
        v+=np.sign(dy)*rng.uniform(3,12)*np.exp(-(dx/56)**2-(dy/13)**2)
    grain=pull(noise(x,84,1.6)*.48+noise(x,24,3)*.55+noise(x,31,1)*.3,u,v)
    rings=np.sin(v*.8+3*np.sin(v/21)+.021*x)
    dust=.5*noise(x,1.4)+.33*noise(x,4)
    painted=tone([41,100,92],[173,201,151],.67+grain*.24+rings*.038+noise(x,95,32)*.148+.07*dust)
    exposed=tone([128,70,37],[221,164,87],.49+.23*grain+.26*dust)
    chips=pull(noise(x,13,4)+noise(x,52,31)*.3+.7*dust,u,v)
    wood=tone(painted,[235,212,148],(chips-1.46)*2)
    wood=tone(wood,exposed,(chips-1.72)*2.7)
    store('mint',wood+(grain*6+dust*8)[...,None])


def sun():
    x,y=grid(640,640)
    theta=np.arctan2(y-320,x-320)
    radius=np.hypot(x-320,y-320)/310
    curl=radius*167+3*np.sin(theta*5+radius*13)+noise(x,42)*3.8+noise(x,7)
    stroke=np.sin(curl)*.42+np.sin(curl*.36)*.25+noise(x,21)*.43+noise(x,3)*.33+noise(x)*.16
    sun=tone([208,52,1],[255,158,3],1.41-radius**2+.34*stroke)
    sun=tone(sun,[255,210,51],.89-.94*radius+.36*stroke)
    store('sun',sun+(3*noise(x))[...,None])


def pencil():
    x,_=grid(256,256)
    for name,ink in [('poppy',[205,31,10]),('denim',[15,80,148]),('leaf',[67,119,28]),('butter',[255,168,13])]:
        grain=noise(x)*.78+noise(x,3)*.61+noise(x,10)*.21
        color=tone(ink,[254,229,169],(grain-.56)*.45)
        store(name,color+(9*grain)[...,None])


def sky():
    x,y=grid(832,320)
    v=y/320+.025*noise(x,77,14)+.017*noise(x,34,4)
    sunset=tone([58,154,185],[205,231,192],v*1.91)
    sunset=tone(sunset,[255,159,66],(v-.38)*2.2)
    store('sky',sunset+(4*noise(x))[...,None])


if __name__=='__main__':
    scumble()
    tabby()
    mint()
    sun()
    pencil()
    sky()
