from cut import *
import numpy as np, math,os,sys
from functools import lru_cache
from pathlib import Path
from scipy import signal,ndimage
from scipy.io.wavfile import write
import subprocess as sp
FS=48000
total=ix('logo')+289
D=total/FPS
N=total*(FS//FPS)
DIR=Path('../../godot/sound')
fetch={}
for x in DIR.rglob('*'):
    if x.suffix in ['.mp3','.wav'] and x.name!='hall.mp3':
        fetch[(('shows/' if x.parent.name=='shows' else '')+x.stem)]=x
@lru_cache(None)
def read(key):
    x=fetch[key]
    out=sp.run(['ffmpeg','-v','error','-nostdin','-i',str(x),'-ar','48000','-ac','2','-f','f32le','pipe:1'],stdout=sp.PIPE,check=True)
    original=np.frombuffer(out.stdout,np.float32).reshape(-1,2)
    if key!='sewn':return original
    # Keep the recorded pick intact and lengthen only its resonance.
    start=round(11.995*FS)
    args=['-f','f32le','-ar',str(FS),'-ac','2']
    ratio=os.getenv("SUSTAIN","0.765")
    new=sp.run(['ffmpeg','-nostdin','-v','error',*args,'-i','pipe:0','-filter:a','atempo='+ratio,*args,'pipe:1'],
                input=original[start:].tobytes(),stdout=sp.PIPE,check=True)
    held=np.frombuffer(new.stdout,np.float32).reshape(-1,2).copy()
    n=round(.046*FS)
    w=ss(np.arange(n)/n)[:,None]
    held[:n]=original[start:start+n]*(1-w)+held[:n]*w
    print("Sustain seconds",len(original[start:])/FS,len(held)/FS)
    return np.vstack([original[:start],held])
def lin(v):return np.power(10.,np.asarray(v)*.05)
def db(v):return 20*np.log10(np.maximum(1e-10,v))
def idx(t):return round(t*FS)
def ss(u):
    a=np.clip(u,0.,1.)
    return a*a*(3-2*a)
def eq(x,fr,curve='lowpass',order=2):
    return signal.sosfilt(signal.butter(order,fr,curve,fs=FS,output='sos'),x,axis=0).astype('float32')
def fade(v,l,r):
    for a,n in [(v,idx(l)),(v[::-1],idx(r))]:
        n=min(len(a),n)
        if n:a[:n]*=ss(np.arange(n)/n)[:,None]
def pano(v,pan):
    v[:,0]*=np.sqrt(1-np.asarray(pan))
    v[:,1]*=np.sqrt(1+np.asarray(pan))
    return v
def dest():return np.zeros((N,2),np.float32)
dialogue=dest();score=dest();sound=dest();air=dest()
def lay(target,t,v):
    start=idx(t)
    start0=max(0,-start)
    end=min(N-start,len(v))
    if end>start0:target[start+start0:start+end]+=v[start0:end]
def put(key,t,level=0,pan=0,pitch=1.,length=None,start=0,fi=.003,fo=.035,cutoff=None,hp=None,echo=0,bus=sound,curve=None):
    sample=read(key)
    v=sample[idx(start):idx(start+length*pitch) if length else None].copy()
    if not len(v):raise ValueError(key)
    if pitch!=1.:
        v=signal.resample_poly(v,1000,round(1000*pitch),axis=0).astype('float32')
    if hp:v=eq(v,hp,'highpass')
    if cutoff:v=eq(v,cutoff)
    v*=lin(level)
    if curve is not None:
        v*=lin(np.interp(np.arange(len(v))/FS,[c[0] for c in curve],[c[1] for c in curve]))[:,None]
    fade(v,fi,fo)
    if isinstance(pan,tuple):pan=np.linspace(pan[0],pan[1],len(v))
    pano(v,pan)
    lay(bus,t,v)
    if echo:
        tail=eq(v,4600)
        for j,(dt,g,p) in enumerate([(.062,-14,-.39),(.121,-19,.36),(.194,-22,-.2),(.269,-26,.36),(.39,-30,-.14),(.512,-34,.12)]):
            lay(bus,t+dt*echo,pano(tail[:,::-1].copy(),p)*lin(g))

# Original game voices. The handset is distant and slightly to the right.
for j,(key,t,txt) in enumerate(speech):
    v=read(key).copy()
    v=eq(v,105 if j in (0,2) else 72,'highpass')
    if j in (0,2):
        v=eq(v,270,'highpass')
        v=eq(v,4900,'lowpass',3)
    norm=db(np.sqrt(np.mean(v**2)))
    v*=lin((-20.4 if j in (0,2) else (-19.0 if j==3 else -19.9))-norm)
    fade(v,.009,.033)
    pano(v,[.115,-.035,.115,-.02,.045,.02,.126][j])
    lay(dialogue,t,v)
    if j in [4,5,6]:
        for dt,g,p in [(.036,-19.,-.35),(.061,-22.,.39),(.1,-27.,-.21),(.18,-30.,.17),(.26,-32.,-.36)]:
            lay(dialogue,t+dt,eq(pano(v.copy(),p),3300.)*lin(g))

# Several verses of the instrumental theme, in the game's own recordings.
put('channel',at('surf')+.25,2.3,fi=.014,fo=.75,bus=score,curve=[(0,-6),(.94,-6),(1.8,0),(6.95,0),(8.15,1.2),(10.5,.3),(13.1,0),(14,-4)])
put('setting',at('breach')-.14,1.1,fi=.04,fo=.76,bus=score,length=at('bowl')-at('breach')+.07,curve=[(0,-1.5),(3,0),(6.1,1),(9.5,1),(10.3,-2),(11.86,-3.4),(13.1,-7)])
put('guitar',at('shell')+.07,3.35,fi=.01,fo=1.17,bus=score,echo=.88)
put('home',at('picture',53),6.4,length=5.91,fi=.01,fo=.74,bus=score)
put('shows/ascent',at('throw',406),1.75,fi=.055,fo=.84,bus=score,length=5.14,curve=[(0,-2),(.72,0),(2.81,0),(3.92,-6),(5,-14)])
put('shows/street',at('parade')-.79,.7,bus=score,fo=1.25,curve=[(0,0),(7.4,0),(9,-1.7),(10.1,-7)])
put('sewn',at('glow')-.25,1.8,bus=score,fi=.16,fo=.98,curve=[(0,-5),(.9,0),(3,0),(4,-1),(6,0),(8,1.35),(11.96,-.74),(12.62,.13),(13.43,.6),(14.7,-1.5)])

# Street, bay, closed window.
put('sea',-.21,1.85,fi=.45,fo=1.01,bus=air,length=11.16,curve=[(0,0),(3,0),(4,-4),(7,-4),(8.6,3.6),(10.6,2)])
put('lane',2.63,-6.7,pan=-.19,bus=air,length=5.63,fi=.42,fo=.68)
put('windows',at('window')-.18,-7.6,pan=.1,start=2.,length=3.5,fi=.46,fo=.7,cutoff=3400,bus=air)
put('sea',at('surf')-.41,-.8,start=3.,length=9.57,fi=.29,fo=1.05,bus=air)
put('courtyard',at('surf')-.22,1.3,pan=-.15,fi=.54,fo=.7,bus=air,length=17.87)
put('sea',at('bridge')-.48,-1.6,start=2.,length=8.4,fi=.8,fo=1.13,bus=air)
put('windows',at('pan')+.51,-8.4,pan=-.24,start=9.7,length=4.34,fi=.49,fo=.8,bus=air)
put('sea',at('boat')+.21,1.1,start=5.5,length=5.75,fi=.92,fo=1.03,bus=air)
put('windows',at('egg')+.17,-7.6,pan=-.11,start=7.,length=5.25,fi=.79,fo=.82,bus=air)
put('sea',at('bowl')-.68,-2.9,start=10.,length=3.92,fi=.96,fo=1.24,cutoff=2550,bus=air)
put('windows',at('listen')-.11,-11.,pan=.16,fi=.14,fo=1.23,bus=air,length=6.42,cutoff=810.)
put('sea',at('years')+.45,-.7,start=1.,fi=1.7,fo=1.02,bus=air,length=4.36)
put('windows',at('door')+.43,-8.3,start=4.,bus=air,length=13.84,fi=1.34,fo=1.05)
put('fan',at('welcome')-.34,-6.3,pan=.43,bus=air,fi=.73,fo=.53)
put('sea',at('catch')-.37,1.1,pan=(-.31,.09),length=6.61,start=6.8,fi=1.18,fo=.73,bus=air,curve=[(0,-9),(2.93,-4),(4.,1.),(6.,-1.)])
put('sea',at('parade')-.7,-1.27,start=.4,bus=air,length=12.6,fi=.47,fo=1.33)
put('sea',at('gift')-.17,1.23,pan=-.15,start=4.7,bus=air,length=D-at('gift')+.17,fi=1.82,fo=1.18,curve=[(0,-5),(4,-3),(6,0),(9.1,1),(10.24,.43),(11.4,-3.4),(12.55,-3.8),(13.6,-3.4)])

# Eyelid, answering call and a wash coming up over the rail.
put('call',-.52,-.8,pan=(-.19,.41),pitch=.975,length=3.76,fi=.57,fo=1.4,echo=.9)
put('water',.47,-7.3,pan=-.09,pitch=.87,cutoff=6200)
put('billow',1.41,-8.,pan=(-.41,.2),pitch=.85,fo=.58)
put('phone',at('ring')-.42,.1,pan=.25,length=1.562,fo=.08)
put('hand',at('ring',45),-6.,pan=.27)
put('sticks',at('ring',49),-9.,pan=.27,pitch=1.42)
put('horn',at('bay')-.11,-6.2,pan=-.28,pitch=.88,fo=.67,cutoff=4000.)
put('chimes',at('window')+.06,-13.8,.22,.86,cutoff=5400)
put('hem',at('window',87),-17.,-.19,1.19,cutoff=2500)
put('spray',at('surf',342),-2.45,pan=(.48,-.33),pitch=.83,fi=.13,fo=.62,curve=[(0,-7),(.81,-6),(1.06,0),(2.6,0)])
put('jump',at('surf',362),.3,pan=(.31,-.34),pitch=.91)
put('leap',at('surf',392),-2.9,-.23,.91)
put('gate',at('shutter',428),.13,-.06,1.06,fo=.3)
put('spray',at('shutter',443),-5.85,pan=(-.06,-.59),pitch=1.39,fo=.37)
put('toss',at('paw',477),-2.6,-.26,.68)
put('water',at('paw',482),-2.8,-.3,.82,echo=.33)
put('cat',at('paw',483),-2.4,-.27,1.05,fo=.32)
for i,pt in enumerate([632,653,666]):
    put('bell',at('wheels',pt),[-2.,-6.,-5.][i],-.35+i*.33,.98+i*.121,echo=.43)
    put('water',at('wheels',pt+3),-7.4,-.3+.3*i,1.+.19*i)
put('dive',at('wheels',663),-.73,pan=(-.32,.54),pitch=1.18,length=2.03,fo=.52)
put('bamboo',at('rise')-.075,-5.4,.23,1.02)
put('billow',at('rise',29),-1.8,pan=(.26,-.21),pitch=1.02)
put('hand',at('bridge',301),-1.33,.37)
put('toss',at('bridge',308),-.7,.24,.88)
put('water',at('bridge',328),-3.1,.19,1.12,echo=.56)
put('call',at('bridge',303),-4.2,pan=(.06,.38),pitch=.887,length=3.37,fi=.49,fo=1.07)
put('billow',at('breach')-.33,-4.6,pan=.31,pitch=.975)
put('jump',at('breach')+.23,.12,pan=.42,pitch=.82)
put('call',at('breach')-.22,-4.9,pan=(.47,-.32),pitch=1.19,length=3.65,fi=.52,fo=1.25,echo=.65)
put('spray',at('breach')+1.54,-7.23,pan=(.26,-.44),pitch=1.27,fo=.43)
put('hem',at('pan')+.01,-10.42,-.33,1.03)
put('chimes',at('pan')+.27,-7.5,-.22,1.19)
put('spoon',at('spoon')+.10,-3.7,-.225,1.1,echo=.55)
put('water',at('spoon')+.58,-4.2,-.07,.8)
put('glass_tap',at('boat',318),-5.25,.066,1.29)
put('horn',at('boat',320),1.4,.09,1.12,echo=.66)
put('dive',at('boat',340),-.27,.13,1.01)
put('leap',at('sun',915),-5.8,pan=(-.28,.22),pitch=1.16)
put('sticks',at('sun',947),.65,0,.91)
put('glass_tap',at('sun',947),-7.5,.0,.69,length=.53,fo=.31)

# The click ends in porcelain, then we move past the boat into the stairwell.
put('water',at('egg',969),-7.7,.11,.82,cutoff=5400)
put('spoon',at('egg',1035.4),-2.97,.25,.721,echo=.51)
put('water',at('bowl',37),-6.2,-.08,.87,echo=.83)
put('dive',at('bowl',46),-5.15,pan=(-.17,.25),pitch=1.1,fi=.12,length=1.6,fo=.67,cutoff=4500.)
put('shell',at('bowl',37),-3.3,pan=(-.26,.16),pitch=1.12,fi=.125,length=2.21,fo=.53,echo=1.)
put('landing_air',at('bowl',72),-11.6,pan=.32,pitch=.81,fi=.12,length=1.41,fo=.55)
# The intervals are the ones captured in the game, including the fourth, softer answer.
for i,p in enumerate([191,199,216]):
    put('iron_tap',at('listen',p),-4.3,-.085+.035*i,1.006,echo=.67)
    put('landing_air',at('listen',p)+.032,-18,-.32,.96)
for i,p in enumerate([232,240,257,274]):
    put('landing',at('listen',p)-.034,-6.9 if i<3 else -11.55,.245,.968,echo=.92)
    put('landing_air',at('listen',p),-15.2 if i<3 else -18.5,-.465,.9)
put('banister',at('shell')-.034,-7.3,-.28,.81,echo=1.2)
put('shell',at('shell')-.054,-1,pan=(-.37,.27),pitch=1.09,fo=.74)
put('door',at('door',31),-7.8,.106,.81,cutoff=3700)
put('hem',at('door',54),-12.7,pan=(.26,-.53),pitch=1.12)
put('paper_edge',at('years',16),-3,-.28,.91)
put('paper',at('years',30),-3.8,-.21,.88)
put('paper_edge',at('years',43),-6.2,-.3,1.19)
put('water',at('years',58),-2.85,.31,1.22)
put('pencil',at('picture',20),-5.2,-.2,1.21,fi=.1,fo=.62)
put('thread',at('picture',56),-9.3,-.16,1.33)
put('leap',at('picture',62),-4.8,pan=(-.16,.16),pitch=1.11)
put('hand',at('welcome')+.036,-5.15,.15,.8)
put('toss',at('reply',279),-4.6,-.27,1.11)
for i,p in enumerate([294,302,319,336]):
    put('board' if i<3 else 'board_soft',at('reply',p)-.008,-3.6 if i<3 else -9.,.107,.99,echo=.43)
put('toss',at('catch')+.264,-8.47,.26,.85)
put('hand',at('throw',398),-3.96,-.29,1.07)
put('water',at('throw',404),-5.49,-.23,.75)
put('billow',at('throw',426),-.77,pan=(-.38,.18),pitch=.83)
put('dive',at('throw',439),-2.9,pan=(.35,-.26),pitch=1.13)
put('call',at('throw',443),-9.22,pan=(.28,-.23),pitch=1.14,fi=.32,length=2.66,fo=.68)
put('toss',at('throw',472),-8.51,.132,.798)
put('water',at('throw',494),-5.62,.04,1.26,echo=.92)
put('spray',at('throw',502),-5.8,pan=(.1,-.43),pitch=1.1,fi=.08,fo=.5)

# Six live performances, a single continuous cue.
put('fruit',at('parade')-.29,-6.68,-.29,1.25,length=1.42,fo=.39)
put('jump',at('parade')+.349,-.9,pan=(-.22,.49),pitch=1.04)
put('bell',at('parade')+1.48,-5.25,.29,1.04)
put('shows/spout',at('pod')-.13,-3.8,pan=(-.31,.24),pitch=.9)
put('spray',at('pod')+.68,-7.4,.32,1.36,fo=.44)
for i,p in enumerate([156,169,185]):
    put('water',at('fishsong',p),-6.45,pan=(-.29 if i==0 else .22),pitch=1.13+.185*i)
put('glass_tap',at('fishsong',174),-4.74,.28,1.36)
put('paper_edge',at('swifts')+.025,-8.4,-.3,1.3)
put('chimes',at('swifts')+.3,-8.94,.24,1.04)
put('sparrows',at('swifts')+.61,-7.9,pan=(-.45,.27),pitch=1.14)
put('hem',at('kites')-.12,-10.8,pan=(-.27,.31),pitch=.81)
put('bell',at('kites')+.36,-6.35,-.34,.96)
put('billow',at('glow')-.28,-4.,pan=.23,pitch=.936)
put('call',at('glow')-.67,-7.,pan=(-.39,.34),pitch=1.09,length=3.88,fo=1.12)
put('water',at('gift',133),-3.8,.01,.8,echo=.44)
put('leap',at('gift',150),-6.1,-.06,1.04)
put('billow',at('child')-.67,-6.5,pan=(-.19,.19),pitch=1.02)
put('shell',at('child')-.14,-9.,.0,1.12)
put('thread',at('child',543),-12.,-.08,.87)
put('water',at('logo')+.23,-6.45,-.32,1.11,echo=.66)
put('leap',at('logo')+2.63,-4.38,-.12,1.25,echo=1.)
put('board_soft',at('logo')+4.32,-14.1,.12,1.08,echo=.4)
put('water',at('logo')+4.47,-5.94,.275,1.4,echo=1.2)

# Make room for consonants and for the answer above the stairs.
x=np.arange(N,dtype='float32')/FS
duck=np.zeros_like(x)
for line,t,text in speech:
    duration=read(line).shape[0]/FS
    duck=np.maximum(duck,ss((x-t+.28)/.235)*ss((t+duration+.26-x)/.32))
score*=lin(-5.3*duck[:,None])
sound*=lin(-3.65*duck[:,None])
air*=lin(-2.1*duck[:,None])
mix=dialogue+score+sound+air
mix=eq(mix,36,'highpass')
fade(mix,.08,.64)
# Transparent look-ahead peak control. Final output is 48 kHz stereo.
def limit(v,ceiling):
    measure=np.max(np.abs(v),axis=1)
    env=ndimage.maximum_filter1d(measure,size=1439)
    ratio=np.maximum(1.,env/ceiling)
    red=ndimage.uniform_filter1d(ndimage.maximum_filter1d(ratio,size=1291),size=1047)
    return v/red[:,None]
for j,value in enumerate((dialogue,score,sound,air,mix)):
    print(j, 'peak',db(abs(value).max()),'rms',db(np.mean(value**2)**.5))
master=limit(mix*lin(float(os.getenv('GAIN','4.1'))),lin(-1.9))
print('master',db(abs(master).max()),db(np.mean(master**2)**.5))
write('mix.wav',FS,master.astype('float32'))
