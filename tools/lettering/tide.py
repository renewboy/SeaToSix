"""End titles, measured in pixels in the 1080p orthographic view."""
from math import pi,sin,cos,exp,atan2,sqrt
import random
import bpy
import bmesh
from mathutils import Vector

STOPS=[12,28,44,60,76,92]
STEPS=[(270+266*i,793-108*i) for i in range(6)]
LAND=108
END_Y=699
# The last letter reaches the baseline at frame 149. Leave the full title
# readable for four seconds, followed by the existing 20-frame dissolve.
FRAMES=149+4*30+20

def clip(x):return min(1,max(0,x))
def smooth(x):
    x=clip(x)
    return x*x*(3-2*x)
def pulse(x):return sin(pi*clip(x))**2
def blend(a,b,u):return a+(b-a)*u
def place(x,y,z=0):return Vector((x-960,540-y,z))*P
def tint(c):return tuple(((int(c[j:j+2],16)/255+.055)/1.055)**2.4 for j in (0,2,4))+(1,)
def enamel(name,c,glow,metal=.13):
    mat=bpy.data.materials.new(name)
    if not mat.node_tree:mat.use_nodes=True
    shader=mat.node_tree.nodes.get('Principled BSDF')
    for key,v in [('Base Color',tint(c)),('Emission Color',tint(c)),('Emission Strength',glow),
            ('Metallic',metal),('Roughness',.23),('Coat Weight',.42)]:
        shader.inputs[key].default_value=v
    return mat

def object3(name,data,parent=None):
    item=bpy.data.objects.new(name,data)
    bpy.context.scene.collection.objects.link(item)
    item.parent=parent
    item.visible_shadow=False
    return item

def pearl(col,parent=None):
    if col not in library:
        bm=bmesh.new()
        bmesh.ops.create_icosphere(bm,subdivisions=2,radius=P)
        me=bpy.data.meshes.new('Blown glass')
        bm.to_mesh(me);bm.free()
        for face in me.polygons:face.use_smooth=True
        me.materials.append(col)
        library[col]=me
    return object3('Spray',library[col],parent)

def cord(name,pts,radius,mat,parent=None):
    c=bpy.data.curves.new(name,'CURVE')
    c.dimensions='3D';c.resolution_u=6;c.bevel_depth=P*radius;c.bevel_resolution=3
    sp=c.splines.new('BEZIER');sp.bezier_points.add(len(pts)-1)
    for bp,pt in zip(sp.bezier_points,pts):
        bp.co=Vector(pt[:3])*P
        bp.radius=pt[3] if len(pt)>3 else 1.
        bp.handle_left_type='AUTO';bp.handle_right_type='AUTO'
    c.materials.append(mat)
    return object3(name,c,parent)

def shape(name,parent,mat,pts,depth,bevel):
    # A rolled, polished edge on each nested wave, with a hollow under the lip.
    c=bpy.data.curves.new(name,'CURVE')
    c.dimensions='2D';c.resolution_u=10;c.fill_mode='BOTH'
    c.extrude=P*3;c.bevel_depth=P*bevel;c.bevel_resolution=4
    sp=c.splines.new('BEZIER');sp.bezier_points.add(len(pts)-1);sp.use_cyclic_u=True
    for bp,xy in zip(sp.bezier_points,pts):
        bp.co=Vector((*xy,0))*P
        bp.handle_left_type='AUTO';bp.handle_right_type='AUTO'
    c.materials.append(mat)
    ob=object3(name,c,parent);ob.location.z=depth*P
    return ob

def setup(scale):
    global P,sea,foam,glass,gold,milk,blue,head,risers,trail,spray,glints,library,rings
    P=scale
    rng=random.Random(604)
    library={};risers=[];trail=[];spray=[];glints=[];rings=[]
    sea=enamel('Tidal blue','002f56',.07)
    foam=enamel('Pearl foam','fff1c7',1.36)
    milk=enamel('Sea spray','afffff',1.34)
    glass=enamel('Sea glass','02b9b7',.29)
    gold=enamel('Sunlight','ffb72f',1.9,.4)
    blue=enamel('Breakers','00619f',.11)
    head=object3('A single travelling breaker',None)
    curl=[(-107,-21),(-50,-2),(4,42),(40,46),(61,33),(68,13),(51,21),(34,18),(29,0),(45,-17),(8,-30),(-48,-32)]
    shape('The curl',head,sea,curl,0,4)
    shape('Reef',head,blue,[(x*.953,y*.873+2) for x,y in curl],9,3.4)
    shape('Translucent lip',head,glass,[(-98,-19),(-51,1),(5,42),(39,44),(61,31),(49,28),(17,26),(-16,0),(-62,-19)],17,2.3)
    cord('Rolling lip',[(-106,-21,23,.05),(-59,-5,23,.32),(-9,34,23,.6),(19,47,23,1.1),(45,44,23,1.24),(64,29,23,.85),(68,13,23,.1)],6,foam,head)
    for k,col in enumerate([milk,glass,foam]):
        v=-7*k
        cord('White current',[(-92,-23,21,.05),(-38,-6+v,21,.93),(13,25+v,21,1),(35,29+v,21,.01)],2.3 if k!=2 else 1.2,col,head)
    cord('Golden thread',[(-96,-27,22,.02),(-29,-30,22,1),(10,-28,22,1.1),(39,-19,22,.07)],1.4,gold,head)
    cord('Curl',[(-61,-22,23,.15),(-19,-17,23,1.2),(7,1,23,1),(20,13,23,.07)],2.1,glass,head)
    cord('Small breaker',[(-37,-25,23,.02),(-8,-19,23,.78),(12,-8,23,1),(19,-14,23,1),(13,-16,23,.18)],2.4,milk,head)
    for j in range(23):
        a=j/22
        x=4+59*a
        y=49-44*(a-.28)**2+rng.uniform(-3,3)
        o=pearl(foam,head);o.location=P*Vector((x,y,25))
        r=rng.uniform(2.1,6.7);o.scale=(r,r*.92,r)
    for x,y,angle,size in [(54,73,-.57,9),(78,56,-1.05,7),(17,77,.39,5),(-10,57,.68,4)]:
        o=pearl(milk,head);o.location=P*Vector((x,y,10))
        o.rotation_euler.z=angle;o.scale=(size*.63,size*1.29,size*.61)
    # A porcelain stair with a luminous, stitched upper edge follows the crest.
    for i,(x,y) in enumerate(STEPS):
        level=object3('Riser '+str(i+1),None)
        level.location=place(x,y+126,-62)
        line=[(-133,0,0,.14 if not i else .85),(-79,2,0),(-8,0,0),(61,-2,0),(115,0,0)]
        if i<5:line+=[(128,9,0),(130,46,0),(133,98,0),(142,108,0,.55)]
        else:line+=[(139,5,0,.3),(157,20,0,.04)]
        items=[]
        for offset,z,r,mat in [(-6,0,10,sea),(-3,11,7.8,glass),(2,20,2.8,foam)]:
            items.append(cord('Water step',[(q[0],q[1]+offset,z,*q[3:]) for q in line],r,mat,level))
        for j in range(8):
            c=-108+28*j
            items.append(cord('Basting',[(c,-10,18,.55),(c+7,-9,18,1.2),(c+13,-9,18,.52)],1.65,gold,level))
        risers.append((level,items))
        for j in range(2):
            ring=cord('Landing ripple',[(150*cos(k*pi/8),31*sin(k*pi/8),0) for k in range(17)],2.42,foam if not j else glass)
            rings.append((ring,i,j))
    for j,(r,col,lag) in enumerate([(14,glass,8.8),(6,milk,9.7),(4.5,gold,7.9),(3,foam,9.9)]):
        pts=[(0,0,0) for _ in range(18)]
        trail.append((cord('Wake',pts,r,col),lag,j))
    for i in range(7):
        for j in range(24 if i<6 else 42):
            side=1 if j%2 else -1
            spray.append((pearl(rng.choice([milk,glass,foam,gold,foam])),i,side,rng.uniform(50,182),rng.uniform(64,203),
                          rng.uniform(11,23),rng.uniform(1.7,6.7),rng.uniform(0,3.2)))
    for i in range(6):
        for j in range(5):
            star=object3('Wet glint',None)
            for a in [0,pi*.5]:
                bar=pearl(foam if j%2 else gold,star)
                bar.scale=(1.43,12 if a else 18,2)
                bar.rotation_euler.z=a
            glints.append((star,i,rng.uniform(-106,106),rng.choice([-1,1])*rng.uniform(68,116),
                           STOPS[i]+rng.uniform(5,17),rng.uniform(.68,1.38)))

def path(f):
    if f<STOPS[0]:
        u=clip((f+1)/13)
        return blend(-92,270,u),blend(984,906,u)-79*sin(pi*u)
    if f>=STOPS[-1]:
        u=smooth((f-STOPS[-1])/16)
        return 1600+64*u+118*sin(pi*u),366-139*u-47*sin(pi*u)
    i=min(4,int((f-12)//16))
    u=(f-STOPS[i])/16
    x,y=STEPS[i]
    return x+266*u,y+113-108*smooth(u)-84*sin(pi*u)**2

def center(i,f):
    x,y=STEPS[i]
    k=(f-119-1.34*i)/23
    q=smooth(k)
    overshoot=sin(pi*clip((k-.78)/.47))**2
    q+=.036*overshoot
    return blend(x,960+.548*[-1007,-605,-200,189,562,979][i],q),blend(y,END_Y,q)-24*pulse(k),q

def step(f,parts,names):
    for i,g in enumerate(parts):
        root=g[names[i]]
        x,y,q=center(i,f)
        age=f-STOPS[i]
        rise=smooth((age+2)/10)
        spring=pulse((age-2)/12)
        bob=sin(f*.077-i*.88)
        root.location=place(x-25*(1-rise),y+116*(1-rise)-29*spring+3*bob,0)
        size=max(.00001,(.679+.042*min(1,q))*rise*(1+.084*spring))
        root.scale=(size,)*3
        root.rotation_euler=(.044+.04*bob+1.1*(1-rise)-.18*spring,.05+(.92 if i%2 else -.92)*(1-rise)+.067*sin(f*.09-i),
                             .014*bob+.19*(1-rise)-.066*spring)
        # The foreground objects rise from their mounted pivots a beat later.
        for key in [('Awning','Tabby'),('Whale',),('Boat','China'),('Nautilus','Lamp'),('Sun',),('Bobbin','Hem')][i]:
            obj=g[key]
            u=smooth((age-3)/9)
            obj.location.z+=(.035*(1-u)+.012*spring)
            obj.scale*=.66+.34*u
    b,h,s,a,l,r=parts
    wag=pulse((f-15)/26)
    b['Awning'].rotation_euler=(-.66*wag,-.11*wag,0)
    b['Tabby'].rotation_euler=(0,-.35*wag,.16*wag*sin((f-19)*.33)+.026*sin(f*.13))
    leap=pulse((f-26)/32)
    h['Whale'].location.y+=.039*leap+.002*sin(f*.14)
    h['Whale'].rotation_euler.z=.31*sin((f-24)*.18)*leap+.028*sin(f*.1)
    h['Fluke'].rotation_euler.z=-.32*sin(f*.24)*leap-.14*sin(f*.1)
    h['Flipper'].rotation_euler.z=.55*leap+.08*sin(f*.11)
    h['Kerchief'].rotation_euler.z=(.16+.41*leap)*sin(f*.18)
    for j in range(1,4):
        h['Spray-'+str(j)].location.y+=.025*pulse((f-32-j)/23)+.003*sin(j+f*.08)
    glide=pulse((f-44)/33)
    s['Boat'].location.x-=.049*glide;s['Boat'].location.y+=.019*glide
    s['Boat'].rotation_euler.z=.14*glide*sin(.28*f)+.036*sin(.09*f)
    s['Sunset'].location.y+=.035*pulse((f-48)/34)
    knock=max(0,f-68)/30
    a['Lamp'].rotation_euler.z=.5*sin(10*knock)*exp(-1.69*knock)+.04*sin(.08*f)
    for k in range(11):a['Step%02d'%(k+1)].location.z+=.013*pulse((f-61-k)/8)
    view=smooth((f-80)/12)*(1-smooth((f-120)/18))
    l['West'].rotation_euler.y=-1.48*view
    l['East'].rotation_euler.y=1.48*view**1.26
    l['Sail'].location.x+=.023*view*sin((f-84)*.12)
    l['Sun'].location.y+=.014*view+.002*sin(f*.1)
    for i,key in enumerate(('Needlefish','Silverfish','LittleRed')):
        age=f-[105,109,114][i]
        swim=pulse(age/29)
        r[key].location.x-=.026*swim
        r[key].location.y+=.008*swim*sin(age*.31)
        r[key].location.z+=.04*swim
        r[key].scale*=1+(.68 if i==2 else .35)*swim
        r[key].rotation_euler.z=.27*sin(.26*age)*swim
        r[key+'Tail'].rotation_euler.z=.082*sin(.13*f+i)+.44*cos(.47*age)*swim

    x,y=path(f)
    u=1.11*smooth((f+2)/7)*(1-smooth((f-101)/8))
    head.location=place(x,y,168)
    head.rotation_euler=(.12*sin(.38*f),-.15*cos(.28*f),.126+.145*sin((f-14)*.39)+.69*smooth((f-92)/12))
    head.scale=(u*(1+.095*sin(.4*f)),u*(.94-.17*sin(.4*f)),u)
    head.hide_render=not u
    for tracer,lag,j in trail:
        tracer.hide_render=not u
        for k,bp in enumerate(tracer.data.splines[0].bezier_points):
            v=k/17
            cx,cy=path(f-lag*(1-v)-1.)
            bp.co=place(cx-23,cy+13+sin(pi*v)*[1,-14,24,9][j]+4*sin(v*7+f*.31),133+j*4)
            bp.radius=max(.001,u*v**.7)
    for i,(level,items) in enumerate(risers):
        age=f-STOPS[i]
        vanish=smooth((f-117-1.34*i)/14)
        level.scale=(1.,max(.001,1-vanish),1.)
        for j,ob in enumerate(items):
            start=0 if j<3 else (j-3)*1.46
            v=clip((age+6-start)/(17 if j<3 else 2.5))
            ob.hide_render=v==0 or vanish==1
            ob.data.bevel_factor_end=v
            ob.data.bevel_factor_start=min(v,vanish)
    for ring,i,j in rings:
        age=f-STOPS[i]-j*3
        v=clip(age/17)
        ring.hide_render=not 0<v<.96
        ring.location=place(STEPS[i][0],STEPS[i][1]+114,101-j)
        ring.scale=((22+139*(1-(1-v)**2))/150,(10+23*v)/31,1.)
        ring.data.bevel_depth=P*max(.51,2.84*(1-v))
    for ob,i,side,w,h,life,r,delay in spray:
        age=f-(STOPS[i] if i<6 else LAND)-delay
        v=clip(age/life)
        ob.hide_render=not 0<v<1
        if ob.hide_render:continue
        x,y=STEPS[i] if i<6 else (1663,116)
        ob.location=place(x+side*(w*v+12),y+114-h*4*v*(1-v)+38*v,122+32*side)
        rad=r*(1-v**2)
        ob.scale=(rad,rad*(1.22+.74*abs(1-2*v)),rad)
        ob.rotation_euler.z=-atan2(side*w,4*h*(1-2*v))
    for ob,i,x,y,start,size in glints:
        cx,cy,_=center(i,f)
        v=size*(pulse((f-start)/12)+.76*pulse((f-134-4*i-y*.03)/11))
        ob.location=place(cx+x,cy+y,168)
        ob.scale=(v,v,v);ob.rotation_euler.z=.2+f*.023
