"""Run paint.py, then Blender --background --python tools/lettering/lou/sculpt.py."""
from pathlib import Path
from math import pi,tau,sin,cos
import random
import sys
import numpy as np
sys.path.insert(0,str(Path(__file__).resolve().parents[1]/'song'))
import relief as r
from relief import OUT,st,orb,line,surface,pivot,join_rings,Panel
r.X=662
r.Y=727
r.S=.988
rng=random.Random(428)
cotton=st.finish('Quilted cotton','ffdfba',.79,.0,.01,OUT/'cotton.jpg')
sampler=st.finish('Prussian blue · satin stitch','185896',.63,.0,.03,OUT/'indigo.jpg')
verm=st.finish('Vermilion · satin stitch','c1240d',.59,.0,.04,OUT/'scarlet.jpg')
wood=st.finish('Turned beech','cd7332',.40,.03,.11,OUT/'beech.jpg')
green=st.finish('Patina floss','298883',.64,.03,.01)
fleck=st.finish('Celadon floss','4da599',.61,.01,.01)
binding=st.finish('Apricot cord','dcaa74',.65,.0,.03)
silk=st.finish('Silk','fbeacf',.46,.0,.06)
ruby=st.finish('Turkey red cotton','c81b13',.49,.0,.03)
rose=st.finish('Cinnabar','ee4321',.47,.0,.03)
wine=st.finish('Madder','921613',.55,.0,.05)
seal=st.finish('Navy cotton','092958',.5,.0,.1)
blue=st.finish('Blue cotton','1e75ac',.53,.0,.1)
seaglass=st.finish('Sky blue','8ac8e9',.54,.0,.06)
map_uv=lambda x,y:(x/1320,1-y/1440)


def weave(mat):
    tree=mat.node_tree
    uv=tree.nodes.new('ShaderNodeTexCoord')
    uv.location=(-1150,-240)
    tr=tree.nodes.new('ShaderNodeMapping')
    tr.inputs['Scale'].default_value=(6.7,7.3,1.)
    tr.location=(-930,-240)
    tex=tree.nodes.new('ShaderNodeTexImage')
    tex.image=st.bpy.data.images.load(str(OUT/'batiste.png'),check_existing=True)
    tex.image.colorspace_settings.name='Non-Color'
    tex.location=(-680,-240)
    bump=tree.nodes.new('ShaderNodeNormalMap')
    bump.location=(-330,-240)
    bump.inputs['Strength'].default_value=.55
    shader=tree.nodes.get('Principled BSDF')
    shader.inputs['Sheen Weight'].default_value=.105
    tree.links.new(uv.outputs['UV'],tr.inputs['Vector'])
    tree.links.new(tr.outputs['Vector'],tex.inputs['Vector'])
    tree.links.new(tex.outputs['Color'],bump.inputs['Color'])
    tree.links.new(bump.outputs['Normal'],shader.inputs['Normal'])
weave(cotton)

root=st.group('Lou',(580,720,0))
warp=pivot('Warp',327,537,-2,root)
hem=pivot('Hem',337,461,76,root)
grain=pivot('Grain',888,451,0,root)
fold=pivot('Fold',919,1000,0,root)
a=Panel('Warp',warp,cotton,map_uv,0,-55)
b=Panel('Hem',hem,cotton,map_uv,71,47,bulge=.84)
c=Panel('Grain',grain,cotton,map_uv,-4,-54)
d=Panel('Fold',fold,cotton,map_uv,5,-51)

# Each stitch pierces the fabric twice, following the curved seam.
def stitch(p):
    coords=p.seam
    for i in range(0,len(coords)-7,10):
        knots=[]
        for j in [0,2,4,6,7]:
            x,y=coords[i+j]
            k=sin(pi*j/7)
            knots.append((x,y,p.z(x,y)-4+9*k,.82+.18*k))
        line('Backstitch',green if rng.random()<.77 else fleck,p.group,
             rng.uniform(3.5,4.3),knots,smooth=False,fine=1)
    # Fine honey-coloured bias tape picks out the folded edge in profile.
    border=p.edge-r.outward(p.edge)*6.6
    line('Piping',binding,p.group,3.4,[(x,y,p.z(x,y)+.8) for x,y in border],
            ring=True,smooth=False,fine=1)
for part in [a,b,c,d]:stitch(part)


def fish(key,p,x0,y0,scale,red=False):
    mat,col,edge,glint=(verm,rose,wine,silk) if red else (sampler,blue,seal,seaglass)
    z0=p.z(x0+100*scale,y0)-4
    f=pivot(key,x0+112*scale,y0,z0,p.group)
    tail=pivot(key+'Tail',x0+211*scale,y0-4,z0+6,f)
    def xyz(x,y,h):
        return x0+x*scale,y0+y*scale,z0+h*scale
    def skin(u,theta,height=0):
        width=1+7*u+40*sin(pi*u)**.83
        z=2+4*u+19*sin(pi*u)**.7
        return xyz(u*219,-4*sin(u*pi/2)+(width+height)*cos(theta),5+(z+height)*sin(theta))
    n=24
    steps=32
    pts=[];uv=[]
    for j in range(steps+1):
        for k in range(n):
            t=k*tau/n
            pts.append(skin(j/steps,t))
            uv.append((j/steps,.5-.48*cos(t)))
    surface('Satin stitch fish',mat,f,pts,join_rings(n,steps+1),uv)
    for v in [0,pi]:
        line('Blanket stitch',edge,f,3.3,[skin(j/steps,v) for j in range(steps+1)],smooth=False)
    orb('Nose stitch',edge,f,*xyz(.5,0,5),3.5,4.8,3.3,n=12)
    # A closed, forked tail with a small fold in each lobe.
    for side in [-1,1]:
        coords=[];uv=[]
        for i in range(17):
            u=i/16
            h=(9+10*sin(u*pi))*(1-.88*u**5)
            for j in range(14):
                ang=j*tau/14
                x=207+73*u
                y=-3+side*(3+33*u**1.6)+h*cos(ang)
                coords.append(xyz(x,y,6+h*.49*sin(ang)))
                uv.append((u,.47+.39*cos(ang)))
        surface('Forked tail',mat,tail,coords,join_rings(14,17),uv)
        for t in [0,pi/2,pi]:
            trim=[]
            for u in np.linspace(0,1,17):
                h=(9+10*sin(u*pi))*(1-.88*u**5)
                y=-3+side*(3+33*u**1.6)+h*cos(t)
                trim.append((*xyz(207+73*u,y,6+h*.49*sin(t)),.3+.7*sin(pi*u)))
            line('Tail floss',col if t==pi/2 else edge,tail,3.2,trim,smooth=False)
    for i in range(12):
        u=.35+i*.048
        line('Woven ridge',col if i%3 else edge,f,1.7,
             [(*skin(u+.041*sin(t),t,.35),.7+.3*sin(t)) for t in np.linspace(.15,pi-.18,10)],
             smooth=False,fine=0)
    for j in range(3):
        u=.36-.019*j
        line('Gill stitch',glint if j==1 else edge,f,2.3,
             [(*skin(u+.068*sin(t),t,1.6),.65+.35*sin(t)) for t in np.linspace(.13,pi-.15,11)],
             smooth=False)
    for i in range(3):
        u=.46+.139*i
        for sign in [-1,1]:
            line('Herringbone',glint,f,2.45,
                 [(*skin(u+.086*t,pi/2+sign*(.06+.4*t+.106*sin(pi*t)),1.+2.7*sin(pi*t)),
                   .61+.33*sin(pi*t)) for t in np.linspace(0,1,8)],smooth=False)
            x,y,z=skin(u+.03,pi/2+sign*.7,1.3)
            orb('French knot',glint,f,x,y,z,2.7,2.4,2.3,n=8)
    for i in [0,1,2,3,4]:
        xi=.33+.103*i
        line('Fin',edge,f,2.4,[(*skin(xi,.2),1),(*skin(xi+.01,.08,6),.96),
                                      (*skin(xi+.028,.02,11),.14)],smooth=False)
    x,y,z=skin(.23,1.81)
    for radius,dz,m in [(12.8,0,edge),(10.7,3,st.milk),(7.6,6,st.iris)]:
        orb('Glass eye',m,f,x,y,z+dz,radius,radius,4,n=14)
    orb('Glint',st.shine,f,x-2.5,y-2.2,z+9.3,2.3,2.3,1.6,n=10)

fish('Needlefish',c,705,449,1)
fish('LittleRed',c,902,639,.955,True)
fish('Silverfish',d,728,921,1.02)

# The spindle is turned around its own axis. The open bore and both rolled
# flanges are visible while the wound cotton runs off the barrel.
sx,sy,sz=1036,1201,176
axis=np.array([.215,-.933,.289]);axis/=np.linalg.norm(axis)
horiz=np.cross(axis,(0,0,-1));horiz/=np.linalg.norm(horiz)
depth=np.cross(horiz,axis)
centre=np.array([sx,sy,sz])
spool=pivot('Bobbin',sx,sy,sz,fold)
yarn=pivot('RedThread',471,1229,70,fold)

def on_spool(t,angle,radius):
    return centre+axis*t+radius*(horiz*cos(angle)+depth*sin(angle))

def lathe(name,material,profile):
    n=56
    pts=[];uv=[]
    for i,(t,radius) in enumerate(profile):
        for j in range(n):
            a=j*tau/n
            pts.append(on_spool(t,a,radius))
            uv.append((.5+.5*cos(a),.5+.3*sin(a)+.18*t/111))
    surface(name,material,spool,pts,join_rings(n,len(profile),True),uv)

lathe('Barrel',wood,[(-100,21),(-98,41),(-94,52),(94,52),(98,41),(100,21)])
for s in [-1,1]:
    lathe('Turned lip',wood,[(t*s,k) for t,k in [(83,20),(78,33),(76,59),(72,93),(76,102),
                            (81,105),(94,105),(100,102),(103,96),(104,77),(104,41),(103,26),(98,21)]])
    for t,k,radius,mat in [(101,96,2.7,st.lightwood),(105,80,1.3,st.honey),(104,33,1.7,st.lightwood)]:
        line('Turning',mat,spool,radius,[on_spool(t*s,a,k) for a in np.arange(56)*tau/56],ring=True,smooth=False)

lathe('Cotton bobbin',ruby,[(-73,49),(-74,68),(-70,72),(66,72),(75,68),(73,49)])
for i in range(17):
    t=-67+8.35*i
    phi=rng.random()*6
    line('Red winding',rng.choice((ruby,ruby,rose,wine)),spool,4.9,
        [on_spool(t+4*sin(a+phi),a,72+1.7*cos(3*a+phi)) for a in np.arange(44)*tau/44],
        ring=True,smooth=False)
for i in range(5):
    t=-52+23*i
    phi=rng.random()*6
    line('Cross winding',ruby if i!=2 else rose,spool,3.3,
         [on_spool(t+22*sin(a+phi),a,76) for a in np.arange(52)*tau/52],ring=True,smooth=False)

# Continuous red yarn from a recessed knot in the quilt to the reel.
knots=[(473,1233,23,.23),(499,1247,59,.87),(589,1263,77,1),
       (664,1250,73,1),(731,1201,86,1),(797,1159,95,1),(845,1172,89,1),
       (898,1218,86,1),(928,1233,115,1),(957,1231,155,1),
       (*on_spool(-12,3.26,77),1),(*on_spool(-10,3.72,77),.7),(*on_spool(-14,4.11,65),.15)]
line('Loose thread',ruby,yarn,8.6,knots,fine=3)
line('Silk twist',rose,yarn,2.5,[(x,y-3,z+6.5,w) for x,y,z,w in knots],fine=1)
st.deliver('Lou',OUT,r.prepare_uv)
