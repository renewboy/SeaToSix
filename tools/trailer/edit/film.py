from cut import *
import os,sys,time,math,ctypes as ct,subprocess as proc
from concurrent.futures import ThreadPoolExecutor,as_completed
from functools import lru_cache
from bisect import bisect_right
from PIL import Image,ImageDraw,ImageFont
import cv2 as cv
import numpy as np
from math import sin,cos,pi
cv.setNumThreads(1)
W=int(os.getenv('WIDTH','1920')); H=9*W//16
K=W/1920
T0=time.monotonic()
fx=ct.CDLL('./paint.dylib').stock
fx.argtypes=[ct.c_void_p]*2+[ct.c_int]*3+[ct.c_float]*7
fx.restype=None
starts=[x.start for x in sequence]
a_logo=cv.imread('../../design/trailer/inserts/logo.png',-1)[:,:,3]
NTHREADS=int(os.getenv('WORKERS','6'))

def sm(x):
    x=min(1.,max(0.,x))
    return x*x*(3-2*x)
def smooth(a,b,x):return sm((x-a)/(b-a))
def bell(x):return math.exp(-x*x)
def pr(t,x,y):return (x[0]+(y[0]-x[0])*t,x[1]+(y[1]-x[1])*t)
def mix(x,y,t):return x+(y-x)*t

def lens(s,u):
    keys=s.keys
    a=u*.36+sm(u)*.64
    v=np.array(keys[0],dtype=np.float64)
    if len(keys)==2:
        return v+(np.array(keys[1])-v)*a
    # Quadratic Bezier, no velocity break crossing the interior key.
    return (1-a)**2*v+2*(1-a)*a*np.array(keys[1])+a*a*np.array(keys[2])

def fit(im,key):
    z,x,y=key
    x=np.clip(x,.5/z,1-.5/z)
    y=np.clip(y,.5/z,1-.5/z)
    h,w=im.shape[:2]
    sx=W*z/w;sy=H*z/h
    tx=W*(.5-x*z);ty=H*(.5-y*z)
    M=np.float64([[sx,0,tx+.5*sx-.5],[0,sy,ty+.5*sy-.5]])
    if abs(1-z)<1e-6:
        return cv.resize(im,(W,H),interpolation=cv.INTER_AREA),M
    return cv.warpAffine(im,M,(W,H),flags=cv.INTER_CUBIC,borderMode=cv.BORDER_REPLICATE),M

def blend(dst,img,x,y,a=1.):
    x,y=round(x),round(y)
    h,w=img.shape[:2]
    if x>=W or y>=H or x+w<=0 or y+h<=0 or a<=0:return
    cut=dst[max(y,0):min(y+h,H),max(x,0):min(x+w,W)]
    hh,ww=cut.shape[:2]
    p=img[max(-y,0):max(-y,0)+hh,max(-x,0):max(-x,0)+ww]
    alpha=p[:,:,3,None].astype('float32')*(a/255.)
    cut[:]=np.minimum(cut*(1.-alpha)+p[:,:,:3]*a,.0+255).astype('uint8')

def rgba(mask,color):
    m=mask[:,:,None]
    return np.concatenate([np.rint(m*(np.array(color,'float32')/255)).astype('uint8'),m],axis=2)
def blur(mask,sigma):
    return cv.GaussianBlur(mask,(0,0),sigma)

def text_image(txt,px,space,weight=530):
    # Render from the same Noto Sans SC face used on the in-game signs.
    factor=3
    font=ImageFont.truetype('../../design/trailer/NotoSansSC.ttf',px*factor)
    font.set_variation_by_axes([weight])
    width=round(len(txt)*(space+px)+2*px)
    canvas=Image.new('L',(width*factor,px*factor*2),0)
    context=ImageDraw.Draw(canvas)
    for i,ch in enumerate(txt):
        context.text((round((px+i*(px+space))*factor),px*factor),ch,font=font,fill=255,anchor='lm')
    bounds=canvas.getbbox()
    source=np.asarray(canvas.crop(bounds))
    w=round(source.shape[1]*K/factor);h=round(source.shape[0]*K/factor)
    return cv.resize(source,(w,h),interpolation=cv.INTER_AREA)

def plate(mask,color,depth=1.):
    size=round(42*K)
    m=cv.copyMakeBorder(mask,size,size,size,size,cv.BORDER_CONSTANT)
    near=blur(cv.dilate(m,cv.getStructuringElement(cv.MORPH_ELLIPSE,(round(1.6*K)*2+1,)*2)),1.46*K)
    far=blur(cv.dilate(m,cv.getStructuringElement(cv.MORPH_ELLIPSE,(round(4*K)*2+1,)*2)),7*K)
    op=(1.-(1.-np.roll(near,round(2*K),axis=0)*(.62/255.))*(1.-np.roll(far,round(4*K),axis=0)*(.82/255.)))*depth
    alpha=m/255.
    a=alpha+(1.-alpha)*op
    rgb=np.array(color)*alpha[:,:,None]+np.array([41,29,12])*((1.-alpha)*op)[:,:,None]
    return np.concatenate((np.rint(rgb).astype(np.uint8),np.rint(a[:,:,None]*255).astype(np.uint8)),axis=2)

lens_cards=[]
for i,(voice,t,txt) in enumerate(speech):
    length=[1.23,3.13,3.22,1.53,2.9,2.63,2.39][i]
    lens_cards.append((t-.038,t+length,plate(text_image(txt,51,2.15),(235,250,255),.95)))
def dialogue(t):
    for a,b,c in lens_cards:
        if a<=t<b:
            return c,min(smooth(a,a+.085,t),smooth(b,b-.103,t))
    return None,0.

# Minute glints follow the same finger path and release time as each take.
contacts={
    'shutter':[(429,448,(713,742),(780,502))],
    'wheels':[(647,669,(696,754),(1126,682))],
    'bridge':[(302,329,(1268,109),(1102,416))],
    'breach':[(522,534,(1102,416),(1113,313))],
    'boat':[(307,319,(800,452),(974,157))],
    'listen':[(p,p+3,(973,476),(973,476)) for p in [191,199,216]],
    'years':[(16,68,(553,230),(553,845))],
    'gift':[(112,133,(445,205),(681,510))],
}

def touch_glints(im,s,src,M):
    for a,b,p,q in contacts.get(s.name,[]):
        if not a-4<src<b+14:continue
        is_tap=(p==q)
        u=smooth(a,b,src)
        rel=max(0.,(src-b)/14.)
        if is_tap and src-b>7:continue
        opacity=smooth(a-4,a+1,src)*smooth(b+(7 if is_tap else 14),b-.5,src)
        pp=M@np.array((*pr(u,p,q),1))
        x,y=pp
        radius=(17.+4.3*math.sin(pi*u)+46*rel**.74+5.2*smooth(a+1,a-4,src))*K
        if is_tap:radius*=.76
        R=round(90*K)
        x0,y0=round(x)-R,round(y)-R
        k=2
        p0=(round((x-x0)*k),round((y-y0)*k))
        luminous=np.zeros((2*R*k,2*R*k),np.uint8)
        cv.circle(luminous,p0,round(radius*k),247,max(2,round(2.4*K*k)),cv.LINE_AA)
        dot=round(5.3*K*k*(1.-rel)**2)
        if dot>0:cv.circle(luminous,p0,dot,245,-1,cv.LINE_AA)
        for i in range(3 if is_tap else 6):
            theta=i*2.4+src*.025
            size=radius*(1.38+.22*sin(i*11+src*.22))
            pos=(int(p0[0]+k*size*cos(theta)),int(p0[1]+k*size*sin(theta)))
            cv.circle(luminous,pos,max(1,round(k*K*(1.36+.82*cos(i*9+src*.38)))),221,-1,cv.LINE_AA)
        m=cv.resize(luminous,(2*R,2*R),interpolation=cv.INTER_AREA)
        shadow=blur(cv.dilate(m,np.ones((3,3),np.uint8)),2.*K)
        blend(im,rgba(shadow,(69,54,24)),x0,y0,opacity*.71)
        blend(im,rgba(m,(210,248,255)),x0,y0,opacity)

# End title material. Each character is taken from the game's original vector mark.
letters=[]
width=round(1040*K)
for j in range(6):
    x0=j*476
    mask=a_logo[:,x0:min(2800,x0+410)]
    mask=cv.resize(mask,(round(mask.shape[1]/2800.*width),round(mask.shape[0]/2800.*width)),interpolation=cv.INTER_AREA)
    letters.append((W/2-width/2+x0/2800.*width-42*K,plate(mask,(228,248,255),.58)))
signature=plate(text_image('按住一朵浪，送它回家。',40,5.5,520),(211,240,255),.62)
def wordmark(im,r):
    for i,(x,glyph) in enumerate(letters):
        u=smooth(22+i*2,48+i*2,r)
        y=H*.633-glyph.shape[0]/2+K*(27*(1-u)+1.3*math.sin(r*.061-i*.8))
        blend(im,glyph,x,y,u)
    blend(im,signature,(W-signature.shape[1])/2,H*.81-signature.shape[0]/2+K*(1.-smooth(60,94,r))*10,smooth(60,87,r))

def swimmer(im,plates,index,x,y,angle,width,opacity):
    strip=plates[index*240:index*240+240]
    w=round(width*K);h=round(w*240/464)
    strip=cv.resize(strip,(w,h),interpolation=cv.INTER_AREA)
    rot=cv.getRotationMatrix2D((w/2,h/2),-angle*57.2958,1.)
    rot[:,2]+=[w*.1,h*.36]
    tile=cv.warpAffine(strip,rot,(round(w*1.2),round(h*1.72)),flags=cv.INTER_CUBIC)
    left=x-tile.shape[1]*.5; top=y-tile.shape[0]*.5
    shadow=blur(tile[:,:,3],4.5*K)
    blend(im,rgba(shadow,(56,33,6)),left,top+6*K,opacity*.78)
    blend(im,tile,left,top,opacity)
def shoal(im,r):
    # Two silvery glints head for the right. The red tail comes up late.
    plates=cv.imread('../../design/trailer/inserts/fish_%04d.png'%(int(r)+1),cv.IMREAD_UNCHANGED)
    for j in range(3):
        u=(r-(1,9,48)[j])/(94.,95.,116.)[j]
        if not -.12<=u<=1.1:continue
        x=-.08+1.16*u
        y=.50-.034*math.sin(2*pi*u-.32)+(-.014,.023,.006)[j]+.017*math.cos(13*u+1.7*j)-.064*sm((u-.51)*2.)
        phase=2.2*j+r*.173
        y+=.008*sin(phase)
        z=.09*math.cos(phase)-.11*math.cos(2*pi*u-.32)-.092*math.sin(13*u+1.7*j)-.077
        # Shimmering air caught in the wake.
        for k in range(9):
            prev=(r*1.1+8*k+j*12)%26/26.
            cx=x-.029-.093*prev-.012*sin(phase+k)
            cy=y-.028*prev+.017*cos(phase*.43+3*k+prev)
            radius=K*(1.2+1.52*sin(pi*prev))
            if 0<cx<1 and 0<cy<1:
                xx,yy=round(cx*W),round(cy*H)
                mask=np.zeros((14,14),np.uint8)
                cv.circle(mask,(7,7),round(radius),220,1,cv.LINE_AA)
                blend(im,rgba(mask,(203,243,255)),xx-7,yy-7,(1.-prev)**1.2)
        swimmer(im,plates,j,x*W,y*H,z,(141,129,116)[j],1.)

def render(n):
    t=n/FPS
    s=sequence[bisect_right(starts,n)-1]
    r=n-s.start
    im,source,M=frame_at(s,n)
    # Keep a compact clean camera pass for editing after the raw supersamples are retired.
    if os.getenv('CAMERA_ROLL'):
        plate=im.copy()
    sub,op=dialogue(t)
    grad=0.
    glow=0.
    bright=0.
    shadow={'listen':14.,'shell':4.,'swifts':3.,'fishsong':2.}.get(s.name,0.)
    title=smooth(1,46,r) if s.name=='logo' else 0.
    warm=1. if s.name in ['window','door','years','picture','welcome','reply','catch','child'] else 0.
    if s.name=='throw':warm=1.-smooth(0,60,r)
    if s.name=='bowl': shadow=14.*smooth(.46,.93,r/(s.n-1))
    bright+=.18*bell((n-ix('child')+.52)/4.75)
    bright+=.13*bell((n-ix('logo')+.52)/4.6)
    bright+=.29*bell((n-ix('cotton')+.5)/4.4)
    bright+=.14*bell((n-ix('sun')+.5)/3.4)
    if s.name=='eye':grad=.88+.12*sm(r/8)
    else:grad=1.
    if s.name=='egg':glow=1.-smooth(0,31,r)

    low=cv.resize(im,(W//8,H//8),interpolation=cv.INTER_AREA)
    g=cv.resize(blur(low,2.8*K),(W,H))
    fx(im.ctypes.data,g.ctypes.data,W,H,n,shadow,op,title,grad,1. if s.name in ['breach','sun','glow','child'] else glow if s.name=='egg' else 0.,warm,bright)
    touch_glints(im,s,source,M)
    if op:
        blend(im,sub,(W-sub.shape[1])/2,H*.883-sub.shape[0]/2,op)
    if s.name=='logo':
        wordmark(im,r)
        shoal(im,r)
        out=sm((total-1-n)/19.)
        if out<1.0:im=cv.convertScaleAbs(im,alpha=out)
    return (im,plate) if os.getenv("CAMERA_ROLL") else im

def export_video(dest,start=0,limit=total):
    cmd=['ffmpeg','-loglevel','error','-y','-f','rawvideo','-pix_fmt','bgr24','-s',f'{W}x{H}','-r','30','-i','pipe:0','-an','-vf','scale=out_color_matrix=bt709:out_range=tv:flags=accurate_rnd+full_chroma_int,format=yuv420p','-colorspace','bt709','-color_primaries','bt709','-color_trc','bt709','-color_range','tv','-c:v','libx264','-preset','medium' if W>1280 else 'veryfast','-threads','7','-crf','15.5' if W>1280 else '18','-profile:v','high','-g','60','-movflags','+faststart',dest]
    p=proc.Popen(cmd,stdin=proc.PIPE)
    roll=None
    if os.getenv("CAMERA_ROLL"):
        roll=proc.Popen(["ffmpeg","-nostdin","-loglevel","error","-y","-f","rawvideo","-pix_fmt","bgr24","-s",f"{W}x{H}","-r","30","-i","pipe:0","-an","-c:v","libx264rgb","-threads","4","-preset","veryfast","-crf","11","-g","30","-sc_threshold","0","-pix_fmt","bgr24","camera-composite.mkv"],stdin=proc.PIPE)
    try:
        with ThreadPoolExecutor(max_workers=NTHREADS) as pool:
            for k in range(start,limit,NTHREADS*6):
                for img in pool.map(render,range(k,min(k+NTHREADS*6,limit))):
                    if roll:
                        img,clean=img
                        roll.stdin.write(clean.data)
                    p.stdin.write(img.data)
                if (k-start)%(NTHREADS*36)==0:print(k,round(time.monotonic()-T0,1),flush=True)
    finally:
        p.stdin.close()
        if roll:
            roll.stdin.close()
            assert roll.wait()==0
        assert p.wait()==0
    print('done',limit-start,time.monotonic()-T0)

if __name__=='__main__':
    if sys.argv[1]=='view':
        Path('proof').mkdir(exist_ok=True)
        for tag in sys.argv[2:]:
            name,offset=tag.split(':')
            p=render(ix(name)+int(offset))
            cv.imwrite('proof/'+name+offset+'.jpg',p,[cv.IMWRITE_JPEG_QUALITY,94])
    else:export_video(sys.argv[1],*(int(v) for v in sys.argv[2:]))
