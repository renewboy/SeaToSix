"""Run paint.py, then Blender --background --python tools/lettering/song/sculpt.py."""
from pathlib import Path
import sys
import random
from math import pi,tau,sin,cos,sqrt
import numpy as np
sys.path.insert(0,str(Path(__file__).resolve().parent))
from relief import prepare_uv,OUT,Panel,st,pivot,line,orb,at,surface,outward,join_rings

rng=random.Random(126)
amber=st.finish('Apricot · stippled glaze','fd920f',.30,.08,.23,OUT/'amber.jpg')
cobalt=st.finish('Underglaze · blue peony','ffe5cd',.24,.03,.35,OUT/'peony.jpg')
twilight=st.finish('Vitreous sunset','fa531b',.24,.03,.35,OUT/'sun.jpg')
sailcloth=st.finish('Ecru sailcloth','ffefd3',.61,.0,.05,OUT/'foresail.jpg')
scarlet=st.finish('Red stripe · sailcloth','ffefd3',.61,.0,.05,OUT/'pennant.jpg')
brass=st.finish('Gilded rim','ffae21',.245,.46,.31)
ivory=st.finish('Milk glass','fff3be',.235,.13,.27)
saffron=st.finish('Saffron glass','ffb90b',.24,.18,.27)
rigging=st.finish('Rope','d49b53',.59,.04,.03)
mastwood=st.finish('Mahogany','b84a1a',.38,.1,.19)
azure=st.finish('Sapphire','0957aa',.29,.13,.27)
paints=lambda x,y:(x/1280,1-y/1440)

root=st.group('Song',(580,720,0))
flare=pivot('Flare',311,339,0,root)
path=pivot('Path',290,783,0,root)
harbor=pivot('Harbor',819,722,0,root)
bowl=pivot('China',640,1211,101,root)
sun=pivot('Sunset',811,741,70,harbor)
boat=pivot('Boat',891,1090,105,root)
main=pivot('Mainsail',915,950,120,boat)
jib=pivot('Foresail',914,943,120,boat)
p1=Panel('Flare',flare,amber,paints)
p2=Panel('Path',path,amber,paints,offset=4,back=-52)
p3=Panel('Harbor',harbor,amber,paints,offset=-4,back=-55)
china=Panel('China',bowl,cobalt,lambda x,y:((x-70)*1.7/1880,1-(y-1001)*1.7/672),offset=99,back=63)

# The foot is a domed porcelain lip. Gold wire tracks the curved bevel.
def inlay(inset,mat,r,upper=False):
    pts=china.edge-outward(china.edge)*inset
    # Narrow the wire gradually at the two ends of the bowl.
    a,b=pts[:,0].argmin(),pts[:,0].argmax()
    run=[k%len(pts) for k in range(a,b-len(pts)*(b>a),-1)]
    weight=np.zeros(len(pts))
    for j,i in enumerate(run):
        weight[i]=min(1,j/9,(len(run)-1-j)/9)
    z=np.array([china.z(x,y)+1 for x,y in pts])
    z=(2*z+np.roll(z,-1)+np.roll(z,1))/4
    if upper:
        line('Cobalt fillet',mat,bowl,r,[(*pts[i],z[i],weight[i]) for i in run[1:-1]],smooth=False)
    else:
        line('Gold fillet',mat,bowl,r,[(*pts[i],z[i],.72+.28*weight[i]) for i in range(len(pts))],
             ring=True,smooth=False,fine=2)
inlay(9.5,brass,12.8)
inlay(23.5,st.navy,2.7,True)

# Traces of reflected evening light curl along the glaze.
p1.streak(ivory,3.7,[(208,328,.08),(211,290,.65),(248,247,1),(288,228,1),(317,230,.1)])
p2.streak(ivory,3.7,[(159,627,.07),(174,565,1),(219,554,1),(299,556,.06)])
p2.streak(saffron,4.3,[(217,923,.18),(221,894,.84),(267,817,1),(296,718,.09)])
p3.streak(ivory,4.6,[(551,246,.12),(574,193,.7),(622,170,1),(685,166,.15)])
p3.streak(ivory,4.3,[(907,179,.18),(944,145,1),(1013,159,.12)])
p3.streak(ivory,4,[(495,701,.12),(502,654,1),(531,630,.85),(599,630,.05)])
p3.streak(ivory,3.6,[(955,607,.08),(1076,593,.9),(1125,605,.1)])
p3.streak(ivory,3.8,[(546,416,.05),(629,409,.75),(722,375,1),(747,359,.12)])
p3.streak(ivory,3.4,[(844,389,.11),(926,300,1),(1042,224,.07)])
p3.streak(ivory,3.1,[(738,513,.09),(769,456,.98),(807,425,.15)])
for p,x,y,r in [(p1,248,265,6.8),(p1,335,235,4),(p2,189,587,6),(p2,238,924,5),
                (p3,1047,183,5),(p3,618,184,4.5),(p3,531,651,5.8),(p3,1101,613,5.1)]:
    p.pearl(ivory,x,y,r)
    p.pearl(st.milk,x+12,y+10,r*.56)

# Fired glass sun, amber bezel and cut ripples glinting on the water.
orb('Cloisonné sun rim',brass,sun,811,736,61,94,94,19,n=52)
disk=orb('Sun',twilight,sun,811,735,69,89,89,32,n=56)
m=disk.data
uv=m.uv_layers.new()
for lp in m.loops:
    co=(m.vertices[lp.vertex_index].co-at(811,735,69))/st.U
    uv.data[lp.index].uv=(.5+co.x/180,.5+co.y/187)
for y,w in [(793,77),(816,63),(839,46),(858,33),(878,30)]:
    base=69+32*sqrt(max(0,1-((y-735)/89)**2))
    line('Sun sparkle',ivory,sun,4.8,[(811-w,y,base-9,.05),(798,y+1,base,1),
                (821,y,base+.2,.88),(811+w,y+1,base-7,.05)])
for j in range(33):
    y=839+j*6.7+rng.uniform(-5,6)
    x=777-.72*(y-836)+rng.uniform(-80,56)
    w=rng.uniform(13,62)
    z=p3.z(x,y)+.4
    line('Glimmer',rng.choice([ivory,brass,saffron]),harbor,rng.uniform(1.8,4.4),
         [(x-w,y,z,.055),(x,y+rng.uniform(-2,2),z+.9,1),(x+w,y,z,.055)],fine=0)
for i in range(18):
    x=rng.uniform(531,741)
    y=rng.uniform(989,1049)
    p3.pearl(rng.choice([ivory,brass,st.milk]),x,y,rng.uniform(1.8,4))

# Build a planked hull from keel to sheer. Both rails lean out over the water.
def hull(y,z,rx,rz,a):
    u=cos(a)
    return 892+rx*u,y-14*u*u, z+rz*sin(a)
curves=[(1145,105,94,12),(1135,105,104,20),(1109,105,121,31),
        (1090,105,135,37),(1084,105,138,36),(1083,105,132,29),
        (1092,105,122,25),(1128,105,97,11)]
pts=[]
n=52
for c in curves:
    pts.extend(hull(*c,k*tau/n) for k in range(n))
surface('Cutter hull',azure,boat,pts,join_rings(n,len(curves)))
for j,(mat,curve,r) in enumerate([(st.navy,curves[0],6),(st.navy,curves[3],6.5),
                                 (brass,curves[4],7.6),(st.milk,curves[2],2.2)]):
    line('Gunwale',mat,boat,r,[hull(*curve,k*tau/n) for k in range(n)],ring=True,smooth=False)
for k in range(3):
    x=824+67*k
    z=105+34*sqrt(1-((x-892)/131)**2)
    orb('Brass porthole',brass,boat,x,1103,z,7.8,7.5,4,n=14)
    orb('Glass porthole',st.navy,boat,x,1103,z+3,5.6,5.6,3,n=14)
line('Mast',mastwood,boat,7.1,[(895,1105,105,1.28),(921,875,105),(933,764,105,.85)],fine=3)
orb('Masthead',brass,boat,933,762,105,11,11,11,n=20)
for y in [777,787,1033,1042]:
    x=933-(y-762)*.111
    line('Mast collar',brass,boat,2.5,[(x+8*cos(a),y,105+8*sin(a)) for a in np.arange(20)*tau/20],ring=True,smooth=False)
line('Forestay',rigging,boat,2.4,[(934,768,105),(822,905,98),(718,1039,104),(759,1073,102)],smooth=False)
line('Backstay',rigging,boat,2.4,[(937,769,105),(1068,1001,104),(1026,1073,105)],smooth=False)

def sail(u,v,fore):
    if fore:
        x0=921-33*v-23*sin(pi*v)
        x1=919-198*v-6*sin(pi*v)
        y=814+236*v-14*u*v-12*sin(pi*u)*v
    else:
        x0=943-34*v
        x1=946+143*v+30*sin(pi*v)
        y=782+267*v-22*u*v-13*sin(pi*u)*v
    x=x0+(x1-x0)*u
    z=108+sin(pi*u)*(53 if fore else 61)*v**.65*(1+.23*sin(pi*v))
    z+=4.1*sin(pi*4*u+v)*v**.6
    return x,y,z


def sew(fore,g):
    w,h=19,23
    points=[];uv=[];faces=[]
    for i in range(h+1):
        for j in range(w+1):
            u=j/w;v=i/h
            points.append(sail(u,v,fore))
            uv.append((u,1-v))
            if i*j:
                a=i*(w+1)+j
                faces.append((a,a-1,a-w-2,a-w-1))
    o=surface('Billowing sail',sailcloth if fore else scarlet,g,points,faces,uv)
    mod=o.modifiers.new('Sail thickness','SOLIDIFY')
    mod.thickness=3.6*st.U
    for f in [lambda t:(0,t),lambda t:(1,t),lambda t:(t,1)]:
        hem=[sail(*f(i/22),fore) for i in range(23)]
        line('Bound sail edge',st.pearl,g,3.2,hem,smooth=False)
        line('Indigo welt',st.navy,g,6.9,[(x,y,z-6.3) for x,y,z in hem],smooth=False)
    for i in [7,15]:
        line('Felled seam',rigging,g,.91,[(x,y,z+1.8) for x,y,z in
              [sail(j/22,i/23,fore) for j in range(23)]],smooth=False)
    x,y,z=sail(1,1,fore)
    orb('Clew',brass,g,x,y,z,5,5,5,n=12)
sew(False,main)
sew(True,jib)
line('Foamy wake',st.arctic,boat,10,[(505,1052,81,.1),(589,1059,85,.61),
    (664,1083,86,.97),(723,1093,89,1),(793,1120,96,.59)])
for i in range(28):
    x=534+i*8+rng.uniform(-4,4)
    y=1051+48*i/28+4.3*sin(i*.83)
    radius=5+rng.uniform(-1,3)+5*sin(.64*i)**2
    orb('Wake',st.milk if i%4 else st.arctic,boat,x,y,86,radius*1.37,radius,radius,.1,12)
    if i%2:
        orb('Spray',st.milk,boat,x+5,y-10+rng.uniform(-7,6),93,4.4,4.4,4.4,n=10)
boat.location.y+=.0043
st.deliver("Song",OUT,prepare_uv)
