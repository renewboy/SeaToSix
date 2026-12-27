"""把. Run pigments.py, then Blender --background --python tools/lettering/ba/sculpt.py."""
from pathlib import Path
from math import pi, tau, sin, cos, sqrt
import sys
sys.dont_write_bytecode=True
sys.path.insert(0,str(Path(__file__).resolve().parents[1]))
import studio as s
from studio import (ROOT, Vector, finish, group, cut, solid, tube, orb, navy, gold,
                    pearl, milk, shine, blush, red, rng, bpy, bmesh)

# Trace using the coordinates of the shopfront in stairs.png.
s.U=U=.00075
origin=(201,363)
def pt(x,y,z=0):
    return Vector(((x-origin[0])*U,(origin[1]-y)*U,z*U))
s.pt=pt
OUT=ROOT/'.local/ba_liu'
coral=finish('Poppy · gouache','e5422a',.35,.03,.24,OUT/'coral.jpg')
canvas=finish('Ecru · awning','ffd9ae',.53,.01,.14,OUT/'canvas.jpg')
stripe=finish('Vermilion · awning','ef4132',.48,.01,.14,OUT/'coral.jpg')
coat=finish('Tabby · brush marks','dfa051',.44,.02,.17,OUT/'fur.jpg')
saffron=finish('Saffron','ef8322',.39,.02,.16)
marigold=finish('Marigold','ffc755',.36,.05,.18)
tangerine=finish('Blood orange','ad351d',.41,.02,.18)
wheat=finish('Lemon peel','ffdda0',.46,.06,.17)
melon=finish('Melon','ff9574',.52,.02,.09)
root=group('Ba',(*origin,0))
handle=group('Stem',(126,273,0),root)
cross=group('Palm',(124,391,22),handle)
frame=group('Shop',(271,307,0),root)
lintel=group('Lintel',(194,224,12),root)
awning=group('Awning',(194,225,23),lintel)
fry=group('Minnows',(197,281,22),lintel)
tail=group('Tabby',(186,442,17),frame)


def glazed(name,path,owner,bottom=-13,top=11,edge=5,lip=4.7):
    cut(name+' · border',path,navy,owner,bottom,top-7,edge,7,res=11)
    cut(name+' · paint',path,coral,owner,top-8,top,lip,0,res=11)


# The vertical hook and the lifted cross-stroke sit in two different planes.
post="""113 199 C 119 167 146 151 174 158 C 202 163 187 191 181 218
 C 154 309 146 392 139 482 C 135 531 131 562 92 564
 C 64 566 39 539 39 520 C 39 492 80 519 87 496
 C 95 464 90 423 95 368 C 97 304 96 247 113 199"""
glazed('Hook',post,handle,edge=6,lip=5.5)
cut('Ivory stripe',"""149 162 C 153 160 166 158 167 160
 C 158 185 146 239 143 270 C 136 276 121 277 116 275
 C 121 239 140 181 149 162""",canvas,handle,16,16.7,1.9,res=10)
tube('Hook glint',[(44,528,16.5,.05),(48,510,16.8), (78,508,16.7,.81),
                   (89,498,16.7,.73),(93,461,16.6,.05)],1.68,pearl,handle)
tube('Enamel lip',[(60,544,16.4,.04),(90,557,16.3,.92),(120,538,16.2),
                   (132,468,16.3,.06)],1.7,melon,handle)
tube('Upright reflection',[(113,212,16.4,.2),(120,183,16.4),(138,166,16.5,.06)],1.7,pearl,handle)
tube('Side gleam',[(102,322,16.5,.02),(99,348,16.6),(97,371,16.4,.05)],1.4,melon,handle)
for x,y,r in ((55,520,3.2),(62,516,1.6),(118,473,1.9),(131,206,2.8),(116,336,2.2)):
    s.spark(handle,x,y,16.7,r)
lift="""32 409 C 38 389 58 388 94 377 C 121 369 156 347 167 351
 C 182 355 173 385 163 393 C 139 407 101 423 68 448
 C 41 467 23 442 32 409"""
glazed('Palm',lift,cross,11,26,3.8,4.5)
cut('Turned cuff',"""155 355 C 168 347 178 349 177 363
 C 176 381 171 390 154 399 C 149 391 150 368 155 355""",canvas,cross,29,30,2.8,res=10)
tube('Palm light',[(34,426,30.6,.04),(39,405,30.5,.95),(56,395,30.6),
                    (100,381,30.5,.08)],1.62,pearl,cross)
tube('Palm edge',[(41,441,30.5,.08),(56,448,30.5),(94,425,30.5,.04)],1.4,melon,cross)
for x,y,r in [(131,383,3.3),(125,392,1.6),(111,396,2.4)]:
    s.spark(cross,x,y,30.8,r)

# The two openings continue through the back and the turned blue edge.
shop=["""199 284 C 203 262 332 250 348 274
 C 356 286 354 350 344 374 C 335 397 315 393 276 399
 C 250 402 233 406 215 409 C 210 435 208 453 205 476
 C 201 495 174 497 166 481 C 162 455 191 329 199 284""",
 """231 297 C 229 321 225 347 222 370 C 235 370 247 368 257 366
 C 259 345 264 310 265 294 C 254 294 240 295 231 297""",
 """290 291 C 289 310 284 344 281 363 C 294 362 307 360 317 356
 C 318 340 321 301 320 289 C 312 287 300 290 290 291"""]
glazed('Two panes',shop,frame,edge=5.5,lip=4)
tube('Coral lip',[(171,451,15,.09),(180,403,15.1,.92),(197,326,15.1,.1)],1.55,melon,frame)
tube('Windowsill',[(220,397,15,.15),(256,391,15.3),(319,382,15.1,.95),
                   (338,365,15,.8),(344,323,15,.03)],1.4,melon,frame)
tube('Sill glint',[(229,377,15.2,.1),(248,375,15.3),(275,371,15.2,.01)],1.3,pearl,frame)
for x,y,r in [(204,364,3.4),(197,381,1.98),(330,348,2.2),(305,378,2.6)]:
    s.spark(frame,x,y,15.1,r)


# A scalloped canopy, with a rounded return over the front rod.
shade="""30 312 C 24 298 33 254 54 254 C 155 250 225 209 309 205
 C 357 203 369 242 365 274 C 363 295 338 284 316 286
 C 274 289 123 302 65 317 C 49 321 35 323 30 312"""
cut('Blue lintel',shade,navy,lintel,3,15,5.7,8,res=13)
top=[(43,259),(61,252),(89,249),(120,244),(151,238),(184,230),
     (213,220),(242,212),(272,205),(301,201),(326,201),(346,208)]
lower=[(24,309),(45,307),(78,302),(111,297),(145,291),(179,288),
       (215,286),(250,285),(285,282),(320,281),(352,279),(373,274)]
n=len(top)-1


def at(line,i,u):
    a,b=line[i:i+2]
    return [a[k]*(1-u)+b[k]*u for k in (0,1)]


def cloth(i,u,v):
    xa,ya=at(top,i,u)
    xb,yb=at(lower,i,u)
    # A slight crown to the canvas, plus the separate rounded valance.
    crest=sin(pi*u)
    d=min(1,v/.73)
    l=max(0,(v-.73)/.27)
    x=xa+(xb-xa)*sin(d*pi*.5)
    y=ya+(yb-ya)*d-5*sin(pi*d)
    z=24+40*sin(d*pi*.46)+4.1*sin(pi*d)
    if i in (0,10): y+=((1-u) if i==0 else u)*5*(1-d)
    if i in (0,10): x+=(-1 if i==0 else 1)*2.8*sin(d*pi)*((1-u) if i==0 else u)
    y+=l*(5.4+11.8*max(0,crest)**.52)
    z+=2.25*crest+.6*sin(2*u*pi+1.8*i)*sin(pi*v)-5*l*l
    return x,y,z


for i in range(n):
    pts=[];uv=[];faces=[]
    nx,ny=12,19
    for j in range(ny+1):
        for k in range(nx+1):
            # Denser sampling at the curved corners and across the roll.
            u=(1-cos(pi*k/nx))*.5
            v=.73*j/12 if j<=12 else .73+.27*(j-12)/7
            x,y,z=cloth(i,u,v)
            pts.append(pt(x,y,z))
            uv.append(((x+i*20)/219,(379-y-z*.31)/218))
            if j*k:
                c=j*(nx+1)+k
                faces.append((c,c-nx-1,c-nx-2,c-1))
    panel=solid('Panel %02d'%i,pts,faces,stripe if i%2==0 else canvas,awning,uv=uv)
    thick=panel.modifiers.new('Rolled hem','SOLIDIFY')
    thick.thickness=4.1*U;thick.offset=-1
    rounding=panel.modifiers.new('Soft edges','SUBSURF')
    rounding.levels=1;rounding.render_levels=1
    path=[cloth(i,.5-.5*cos(pi*j/20),.97) for j in range(21)]
    tube('Valance binding',path,1.25,melon if i%2==0 else pearl,awning,False,2,False)
    for j in range(6):
        d=(j+.21)/6
        path=[cloth(i,d+.019*k,.852) for k in range(5)]
        tube('Running stitch',[(x,y,z+.16) for x,y,z in path],.39,
             wheat if i%2==0 else gold,awning,False,1,False)
    if i%2==0:
        line=[(*cloth(i,.095+.025*sin(v*pi),v),m) for v,m in
              ((.09,.04),(.23,.94),(.48,.75),(.6,.08))]
        tube('Fold light',line,.82,melon,awning,False,2)
    if i:
        tube('Felled seam',[cloth(i,0,j/19) for j in range(19)],.83,blush,awning,False,1,False)

tube('Lintel rail',[(x,y+2,22) for x,y in top],3.2,gold,lintel)
tube('Front rail',[(28,307,59)]+[(x,y-1,59) for x,y in lower[1:-1]]+[(369,275,59)],2.8,tangerine,awning)
for i,u in [(0,.24),(10,.76)]:
    x,y,z=cloth(i,u,.16)
    orb('Stud seat',x,y,z,3.45,2.78,2.4,tangerine,awning,-.11,16)
    orb('Brass stud',x,y-1,z+1.8,2.68,2.36,1.77,gold,awning,-.11,16)
    orb('Glint',x-.88,y-1.86,z+3.43,.82,.54,.35,shine,awning,-.11,10)
    x,y,z=cloth(i,u,.719)
    a,b,c=cloth(i,u,0)
    tube('Brass stay',[(a,b+3,22),(x+(.5-u)*17,y+1,59)],2.4,gold,awning)
    orb('Hinge',a,b+2,21.3,4,4,4.3,gold,lintel,steps=14)
    orb('Cap',a,b+1.3,24.6,2.6,2.6,1.8,tangerine,lintel,steps=14)

# A brass inlay and three little fish are revealed as the awning lifts.
for i in range(2):
    tube('Shop trim',[(74,294+3*i,20.87,.05),(120,285+3*i,20.94,.77),
                      (209,271+3*i,20.94,.9),(289,265+3*i,20.94,.7),
                      (338,264+3*i,20.87,.04)],.88,gold if i==0 else s.teal,lintel)
for j,(x,y,r,m) in enumerate([(115,293,12.2,s.arctic),(194,280,13.9,s.arctic),(267,275,9.7,coral)]):
    orb('Minnow',x,y,23.75,r,r*.432,3.36,pearl if j==2 else s.arctic,fry,-.11,20)
    for side in [-1,1]:
        orb('Forked tail',x-r*1.11,y+r*(.1+side*.2),23.76,r*.46,r*.216,2.53,m,fry,-.19-side*.47,16)
    orb('Dark eye',x+r*.59,y-r*.15,26.5,1.17,1.17,.77,navy,fry,steps=12)
    orb('Reflection',x+r*.6-.32,y-r*.15-.3,27.25,.31,.31,.27,pearl,fry,steps=10)
    tube('Back glint',[(x-.68*r,y-.09*r,26.41,.1),(x-.11*r,y-.22*r,26.74),
                       (x+.3*r,y-.24*r,26.45,.08)],.65,shine,fry,False,1)
    for k in range(3):
        s.bead(fry,x+r+7+4.3*k,y-1-2*sin(k+1),21.1,.8+.37*sin(1.47*k+j),pearl)

# Sections through a curling, asymmetric cat tail. The inside of each bend
# has its own rail so even the tight curl by the pale tip stays round.
outline="""165 457 C 162 492 147 527 176 551
 C 213 581 354 574 373 492 C 384 447 354 411 318 423
 C 304 428 298 446 310 455 C 325 470 305 487 281 493
 C 224 507 197 494 205 461 C 204 448 177 443 165 457"""
cut('Tabby · border',outline,navy,tail,-12,-2,5.7,7.4,res=12)
rail=[
    (187,446,188,446,11,1),(163,464,207,460,13,10),
    (157,487,210,478,15,14),(157,511,217,487,17,19),
    (163,535,229,493,19,22),(179,554,243,496,21,24),
    (205,566,259,496,22,25),(237,571,274,494,22,25),
    (274,570,288,490,23,25),(307,562,300,486,24,25),
    (335,551,308,480,25,24),(358,533,312,474,26,24),
    (374,508,314,467,27,23),(380,481,311,462,28,22),
    (378,455,305,457,28,22),(369,434,301,451,28,21),
    (354,421,300,446,28,20),(337,415,300,441,28,18),
    (321,416,302,436,28,14),(308,422,305,430,28,7),
    (305.2,426,305,426.1,28,.1)]


def fur(t,a,rise=0):
    v=min(.999999,max(0,t))*(len(rail)-1)
    j=int(v); d=v-j
    A,B,C,D=[rail[max(0,min(k,len(rail)-1))] for k in range(j-1,j+3)]
    vals=[]
    for a0,b,c,e in zip(A,B,C,D):
        vals.append(b+.5*d*((c-a0)+d*((2*a0-5*b+4*c-e)+d*(3*(b-c)+e-a0))))
    x0,y0,x1,y1,z,h=vals
    k=.5-.5*cos(a)*(1+rise/max(3,.5*sqrt((x1-x0)**2+(y1-y0)**2)))
    h=h if sin(a)>=0 else max(h,z-1)*min(1,(1-t)*6)
    return x0+(x1-x0)*k,y0+(y1-y0)*k,z+(h+rise)*sin(a)


def tabby():
    pts=[];faces=[];uv=[]
    rings=130;step=48
    for i in range(rings+1):
        for j in range(step+1):
            # Start the UV seam on the hidden underside.
            t=i/rings
            pts.append(pt(*fur(t,tau*j/step-pi/2)))
            uv.append((t,j/step))
            if j*i:
                k=(step+1)*i+j
                faces.append((k,k-1,k-step-2,k-step-1))
    faces.extend([tuple(range(step)),tuple(reversed(range(len(pts)-step-1,len(pts)-1)))])
    obj=solid('Striped tail',pts,faces,coat,tail,uv=uv)
    bm=bmesh.new();bm.from_mesh(obj.data)
    bmesh.ops.remove_doubles(bm,verts=list(bm.verts),dist=.0000001)
    bmesh.ops.recalc_face_normals(bm,faces=list(bm.faces))
    bm.to_mesh(obj.data);bm.free()


tabby()
# The first locks of fur soften the join with the lacquered upright.
for j in range(17):
    u=(j+.5)/17
    a=.4+2.36*u
    x,y,z=fur(.067,a)
    length=rng.uniform(4,11.5)*sin(a)
    tube('Ruff',[(x+1.9,y-length,15.1,.08),(x,y,16.5,.89),
                 (*fur(.084,a+.066,.4),1),(*fur(.11,a-.05,.09),.02)],
         rng.uniform(.42,.92),rng.choice((wheat,saffron,marigold)),tail,False,1)
for j in range(202):
    start=rng.uniform(.085,.917)
    length=rng.uniform(.025,.071)
    a=rng.uniform(-.04,3.19)
    skew=rng.uniform(-.17,.17)
    roll=rng.uniform(.05,.15)
    path=[]
    for i in range(7):
        v=i/6
        angle=a+skew*v+roll*sin(v*pi)
        path.append((*fur(start+v*length,angle,.43*sin(pi*v)-.19),.035+sin(pi*v)**.81))
    m=rng.choice((wheat,pearl,blush)) if start>.744 else rng.choice((saffron,marigold,wheat))
    tube('Tuft',path,rng.uniform(.27,.82),m,tail,False,1,False)


def project(ob):
    if ob.data.materials[0] not in {coral,canvas} or ob.name.startswith('Panel'):return
    mesh=ob.data
    layer=mesh.uv_layers.active or mesh.uv_layers.new()
    layer.data.foreach_set('uv',[n for loop in mesh.loops for n in (
        .5+mesh.vertices[loop.vertex_index].co.x/(U*344),
        .5+mesh.vertices[loop.vertex_index].co.y/(U*402))])


s.deliver('Ba',OUT,customize=project)
