"""Make the articulated 海 in the shared ceramic studio."""
import sys
from pathlib import Path
sys.path.insert(0,str(Path(__file__).resolve().parents[1]))
from studio import *

# The object is marked out in front view. Each empty is a real mechanical pivot.
pool=finish('23 · Lagoon','148c88',.31,.078,.28,ART/'turquoise.png')
boxwood=finish('24 · Clothespin','fabb75',.34,.09,.24,MAPS/'wood_table_001_diff_1k.jpg')
root=group('Hai',(580,720,0))
tablet=group('Backbone',(720,804,0),root)
base_paths=[
 '457 536 C 473 460 565 435 647 441 C 819 441 962 460 1004 525 C 1045 584 1014 655 986 730 C 967 802 947 942 935 1005 C 931 1069 816 1088 744 1101 C 593 1107 491 1168 411 1127 C 335 1093 388 996 421 892 C 444 804 478 749 457 536',
 '612 587 C 580 589 592 632 560 747 C 599 775 781 750 801 739 C 819 682 831 619 831 576 C 773 578 667 584 612 587',
 '566 860 C 571 907 528 975 514 1036 C 571 1053 761 1030 786 1015 C 810 959 836 921 824 849 C 755 847 651 857 566 860']
# Solid pierced porcelain body; two openings stay clear through every layer.
cut('Mother / ink',base_paths,navy,tablet,-43,18,17,10)
cut('Mother / cobalt',base_paths,lapis,tablet,12,37,13)
upper='376 464 C 461 346 459 218 507 170 C 550 132 667 128 674 199 C 672 290 562 394 504 453 C 458 479 392 497 376 464'
cut('Shoulder / ink',upper,navy,tablet,-35,18,18,11)
cut('Shoulder / glaze',upper,deep,tablet,13,41,13)
tube('Shoulder glint',[(493,240,55,.04),(522,184,55,.9),(595,154,55,1),(654,179,55,.06)],4,arctic,tablet)
for x,y,sz in [(508,311,5),(554,232,7),(616,185,4),(596,274,2.8),(537,282,3)]:
    spark(tablet,x,y,54,sz)
# Glowing liquid inlays in the three-dot radical.
def jewel(name,path,inside,pivot,cx,cy,rx,ry,angle,mat):
    g=group(name,pivot,root)
    cut('Ink rim',path,navy,g,-35,12,11,8)
    cut('Cabochon',path,mat,g,10,39,9,-4)
    tube('Jewel edge',inside,4.6,arctic,g)
    orb('Drop highlight',cx,cy,53,rx,ry,3.8,shine,g,angle,22)
    bead(g,cx+rx*1.06,cy+ry*1.33,53,ry*.39)
    return g

d1=jewel('Spray-1','271 78 C 296 37 404 104 401 224 C 399 242 387 236 373 217 C 329 162 209 143 271 78',
         [(268,119,49,.1),(271,86,50),(300,74,50),(365,127,50,.4),(389,203,49,.1)],(374,212,0),289,90,15,9,-.42,cyan)
d2=jewel('Spray-2','92 190 C 145 128 274 222 324 279 C 339 308 278 266 225 277 C 157 284 94 300 79 232 C 77 216 79 202 92 190',
         [(94,239,50,.06),(104,186,49),(154,173,49),(273,239,49,.5),(312,277,49,.1)],(296,269,0),125,198,18,12,-.55,pool)
d3=jewel('Spray-3','154 405 C 166 326 279 363 320 340 C 352 326 291 418 241 441 C 208 455 149 457 154 405',
        [(164,414,49,.1),(186,369,50),(287,356,50,.38),(318,344,49,.08)],(295,371,0),198,384,14,9,-.39,cyan)
mark='80 568 C 128 495 225 558 284 602 C 336 647 270 779 204 754 C 114 728 42 718 52 651 C 58 619 66 586 80 568'
dash=group('Rain',(182,647,0),root)
cut('Rain / ink',mark,navy,dash,-38,16,19,13)
cut('Rain / ceramic',mark,lagoon,dash,11,39,16)
tube('Rain / reflected light',[(80,651,56,.08),(104,583,56),(139,557,56),(185,575,56,.22)],4.5,cyan,dash)
for x,y,r in [(109,596,7),(128,610,4),(217,629,6),(254,669,5),(235,688,2.8)]:
    spark(dash,x,y,56,r)
curl=group('Current',(170,1090,0),root)
left='65 1149 C 64 1036 145 889 237 862 C 301 842 283 913 321 937 C 272 1049 315 1253 201 1294 C 112 1324 45 1247 65 1149'
cut('Current / rim',left,navy,curl,-42,16,18,15)
cut('Current / wash',left,lapis,curl,15,45,14)
crest='70 1153 C 66 1113 125 1058 182 1055 C 256 977 311 1032 305 1076 C 249 1049 211 1214 262 1232 C 230 1310 67 1353 70 1153'
cut('Current / curl',crest,cyan,curl,53,69,9)
for i in range(3):
    tube('Trailing foam',[(172+33*i,1270-i*8,78,.08),(113+48*i,1193,83,.9),(142+48*i,1108,82,1),(221+13*i,1055,82,.03)],4.8,pearl,curl)
spark(curl,177,967,61,11)
spark(curl,240,929,61,6)

def foam(g,coords):
    # Rounded overlapping scallops form the crest and its returning fingers.
    tube('Foam crest',coords,12,milk,g)
    for i,(a,b) in enumerate(zip(coords,coords[1:])):
        for index in range(4):
            u=index/4
            x=a[0]*(1-u)+b[0]*u
            y=a[1]*(1-u)+b[1]*u
            z=a[2]
            r=9.5*(a[3]*(1-u)+b[3]*u)
            if r<3:continue
            orb('Foam lobe',x+rng.uniform(-4,4),y-r*.9,z+rng.uniform(-4,4),r*1.43,r*1.22,r*1.1,milk,g,-.25,16)
            bead(g,x-r*.72,y+r*.35,z+r*.75,r*.62,pearl)
            bead(g,x+r*.48,y-r*.63,z+r*.95,r*.61,shine)
            if rng.random()<.29:bead(g,x+1,y-2.4*r,z+4,.28*r,pearl)
    for x,y,z,r in coords[1:-1:3]:
        tube('Return',[(x-8,y-2,z,.3),(x+20,y+7,z+3,1),(x+11,y+26,z+7,.72),(x,y+19,z+8,.09)],9.4,milk,g)
foam(curl,[(63,1170,84,.11),(113,1090,91,1.4),(174,1064,91,1.36),(222,1028,88,1.4),(275,1024,88,1.24),(302,1058,86,.25)])
mid=group('Tide',(720,795,50),root)
bar='326 839 C 341 717 465 809 558 764 C 661 722 815 766 1022 716 C 1124 698 1127 868 1038 870 C 910 845 671 862 532 867 C 411 885 310 981 326 839'
cut('Tide / rim',bar,navy,mid,15,47,18,6)
cut('Tide / pool',bar,pool,mid,49,78,12)
surf='327 810 C 369 878 423 841 529 800 C 634 754 803 741 907 774 C 973 807 962 968 927 1003 C 882 1027 827 1051 788 1038 C 949 893 864 826 711 853 C 543 834 449 922 363 906 C 315 896 312 852 327 810'
cut('Breaking tide',surf,cyan,mid,77,95,10)
foam(mid,[(383,853,111,.1),(501,824,112,.98),(541,802,111,1.4),(580,791,110,1.89),(624,767,109,1.05),(663,773,108,1.46),(703,799,106,1.1),(731,830,103,.11)])
for j in range(3):
    tube('Flow line',[(340,821+j*22,110,.08),(419,872+j*9,111,.75),(530,833+j*10,111,.91),(598,815+j*12,116,.2)],4,pearl,mid)
for j in range(2):
    tube('White current',[(750,793-j*14,108,.21),(885+j*20,821-j*14,109,.94),(921+j*21,879,110,1),(879+j*32,995,111,.09)],4.1,arctic,mid)
bottom=group('Undertow',(718,1100,45),root)
hook='403 1019 C 470 1135 666 990 765 1013 C 862 1039 976 938 1040 1006 C 1095 1064 1042 1151 968 1111 C 886 1443 605 1338 613 1245 C 616 1196 752 1289 801 1102 C 674 1090 511 1166 424 1143 C 359 1135 344 1062 403 1019'
cut('Lower hook / border',hook,navy,bottom,5,36,19,9)
cut('Lower hook / sea',hook,pool,bottom,37,67,14)
crest='943 1009 C 1018 978 1054 1023 1045 1062 C 1035 1128 983 1077 949 1113 C 875 1335 660 1332 612 1238 C 672 1241 776 1269 818 1107 C 793 1050 861 1048 943 1009'
cut('Hook / reef',crest,cyan,bottom,71,88,11)
tube('Sweep',[(394,1061,85,.16),(449,1095,85),(571,1081,85,.8),(678,1073,85,.1)],5,arctic,bottom)
foam(bottom,[(700,1092,106,.05),(779,1055,111,1.15),(824,1038,111,1.38),(869,1014,111,1.27),(913,1017,113,1.47),(962,991,112,1.6),(1003,1007,112,1.4),(1051,1059,106,.12)])
for j in range(3):
    tube('Hook / wake',[(671+j*33,1268+j*13,105,.1),(765+j*36,1234+j*13,107,.8),(851+j*32,1093+j*8,106,1),(917+j*23,1036+j*10,112,.1)],4.8,pearl,bottom)
for i in range(12):
    bead(mid,687+rng.uniform(-18,95),751+rng.uniform(-54,24),115,rng.uniform(2.4,6.3))


# The back, throat, jaw, fins, tail and eyes are separate curved surfaces.
whale=group('Whale',(766,395,151),root)
fin=group('Flipper',(659,402,230),whale)
fluke=group('Fluke',(430,483,154),whale)
eye=group('Eye',(837,353,246),whale)
sections=[
 (368,500,535,17,.20),(393,460,566,38,.26),(450,413,550,45,.30),
 (532,367,514,54,.32),(613,336,506,69,.38),(715,309,517,83,.34),
 (787,290,522,99,.27),(860,271,515,109,-.01),(955,262,487,103,-.33),
 (1017,273,456,85,-.49),(1053,288,414,61,-.57),(1077,312,383,36,-.65),
 (1084,331,362,17,-.62),(1085,341,346,2,-.48)]
def cross_section(x):
    for i in range(len(sections)-1):
        if x<=sections[i+1][0]:break
    a,b,c,d=[sections[max(0,min(len(sections)-1,i+k))] for k in (-1,0,1,2)]
    s=max(0,min(1,(x-b[0])/(c[0]-b[0])))
    row=[]
    for j in range(1,5):
        m=(c[j]-a[j])*(c[0]-b[0])/(c[0]-a[0])
        n=(d[j]-b[j])*(c[0]-b[0])/(d[0]-b[0])
        row.append((2*s**3-3*s*s+1)*b[j]+(s**3-2*s*s+s)*m+(-2*s**3+3*s*s)*c[j]+(s**3-s*s)*n)
    top,base,rz,line=row
    return (top+base)/2,(base-top)/2,rz,acos(-line)
def skin(x,a,lift=0):
    y,r,d,_=cross_section(x)
    return (x,y-(r+lift)*cos(a),162+(d+lift)*sin(a))
def surface_z(x,y):
    cy,r,d,_=cross_section(x)
    return 162+d*sqrt(max(0,1-((y-cy)/r)**2))
def hull():
    xs=[]
    for a,b in zip(sections,sections[1:]):
        steps=max(5,int((b[0]-a[0])/6.2))
        xs.extend(a[0]+(b[0]-a[0])*i/steps for i in range(steps))
    xs.append(1085)
    vertices=[]; uvs=[]; faces=[]; slots=[]
    steps=60
    for i,x in enumerate(xs):
        seam=cross_section(x)[3]
        for j in range(steps):
            angle=-seam+seam*j/18 if j<=36 else seam+(tau-2*seam)*(j-36)/24
            pos=skin(x,angle)
            vertices.append(pt(*pos))
            uvs.append(((x-300)/930.,.8-(pos[1]-242)/555.))
            if i:
                k=i*steps+j;l=i*steps+(j+1)%steps
                faces.append((k-steps,k,l,l-steps))
                slots.append(1 if j>=36 else 0)
    faces.extend([tuple(reversed(range(steps))),tuple(range(len(vertices)-steps,len(vertices)))])
    item=solid('Whale body',vertices,faces,lapis,whale,True,uvs)
    item.data.materials.append(pearl)
    for k,which in enumerate(slots):item.data.polygons[k].material_index=which
    # Ensure a consistent exterior, including the closed nose and tail.
    bm=bmesh.new();bm.from_mesh(item.data);bmesh.ops.recalc_face_normals(bm,faces=list(bm.faces))
    bm.to_mesh(item.data);bm.free()
hull()
for start in (876,):
    tube('Smile',[(*skin(x,cross_section(x)[3],1.2),.88 if x<1075 else .42)
                  for x in (865,885,912,952,1000,1039,1061,1073,1081)],3.45,navy,whale)
    tube('Lower lip',[(*skin(x,cross_section(x)[3]+.042,1.5),w) for x,w in
        [(898,.1),(931,1),(984,.9),(1034,.9),(1068,.22)]],2.7,blush,whale)
for j in range(9):
    start=756+j*36
    pleat=[]
    for k in range(17):
        u=k/16
        x=start-56*u**1.58
        seam=cross_section(x)[3]
        a=seam+.082+(pi-seam-.08)*u
        pleat.append((*skin(x,a,.9),.21+.8*sin(pi*u)**.4))
    tube('Throat pleat',pleat,2.3,blush,whale,fine=2)
# Pebble spots and glints follow the surface of the crown.
for j in range(42):
    x=rng.uniform(507,1042); angle=rng.uniform(.26,1.06)
    if (x<710 and angle>.75) or (795<x<876 and angle>.7): continue
    p=skin(x,angle,.7)
    r=rng.uniform(1.8,4.95)
    bead(whale,*p,r,rng.choice([azur,arctic,cyan,cyan,pearl]))
for x,a,r in [(683,.81,6),(737,.95,4.2),(781,.58,5.1),(908,.76,6),(997,.5,3.3)]:
    bead(whale,*skin(x,a,.5),r,arctic)
eye_x,eye_y=832,349
eye_z=surface_z(eye_x,eye_y)
orb('Inset',eye_x,eye_y,eye_z-2,24,24,12,navy,eye,steps=32)
orb('Amber ring',eye_x,eye_y,eye_z+4,21,21,11,gold,eye,steps=32)
orb('Glass pupil',eye_x+1,eye_y-1,eye_z+10,17.9,17.9,13,iris,eye,steps=32)
orb('Window reflection',eye_x-5,eye_y-8,eye_z+22,5.6,4.4,2,shine,eye,-.36)
orb('Tiny reflection',eye_x+8,eye_y+6,eye_z+21,2,2,1.4,milk,eye)
tube('Crown inlay',[(*skin(x,.66,1.42),k) for x,k in ((725,.1),(784,.59),(849,.96),(909,1.2),(996,.1))],2.9,arctic,whale)
tube('Brow',[(800,331,surface_z(800,331)+1,.1),(819,317,surface_z(819,317)+2),(852,320,surface_z(852,320)+2,.08)],3.4,cyan,whale)
for k in range(3):
    x=765+k*12; y=382+sin(k)*4
    bead(whale,x,y,surface_z(x,y),3.6,arctic)
# Continuous radial sections carry the glaze, the inlaid lines and the pearl
# inclusions, so they stay on the surface during the flipper stroke.
def blade(name,parent,keys,lower=False):
    ring=40
    count=9*(len(keys)-1)
    def section(u):
        pos=u*(len(keys)-1)
        i=min(len(keys)-2,int(pos));s=pos-i
        a,b,c,d=[keys[max(0,min(len(keys)-1,i+k))] for k in (-1,0,1,2)]
        return [.5*(2*y+(z-x)*s+(2*x-5*y+4*z-w)*s*s+(-x+3*y-3*z+w)*s*s*s)
               for x,y,z,w in zip(a,b,c,d)]
    def point(u,f,relief=0):
        x,y,h,r,d=section(u)
        a=section(max(0,u-.04));b=section(min(1,u+.04))
        side=Vector((a[1]-b[1],b[0]-a[0])).normalized()
        span=(r+relief)*cos(f)
        return (x+side.x*span,y+side.y*span,h+(d+relief)*sin(f))
    verts=[]; faces=[]; uv=[]; bands=[]
    for i in range(count+1):
        u=i/count
        for j in range(ring):
            f=j*tau/ring
            p=point(u,f)
            verts.append(pt(*p))
            uv.append((.11+.72*u,.52+cos(f)*.26+.08*sin(pi*u)))
            if i:
                k=i*ring+j;l=i*ring+(j+1)%ring
                faces.append((k-ring,k,l,l-ring))
                bands.append(1 if 13<=j<=24 else 2 if j in (0,39) else 0)
    faces.extend([tuple(reversed(range(ring))),tuple(range(len(verts)-ring,len(verts)))])
    item=solid(name,verts,faces,lapis,parent,uv=uv)
    item.data.materials.append(arctic if lower else cyan)
    item.data.materials.append(gold if lower else arctic)
    for i,m in enumerate(bands):item.data.polygons[i].material_index=m
    bm=bmesh.new();bm.from_mesh(item.data);bmesh.ops.recalc_face_normals(bm,faces=list(bm.faces))
    bm.to_mesh(item.data);bm.free()
    for j in range(2):
        pts=[]
        for k in range(15):
            t=k/14
            u=.18+j*.13+t*(.78-j*.19)
            p=point(u,.57+j*.25+.11*sin(u*6),.12)
            pts.append((*p,.036+sin(pi*t)**.62))
        tube('Tidal stria',pts,1.75-j*.69,pearl if j==0 else arctic,parent,fine=2)
    for j in range(8 if lower else 7):
        u=.24+.078*j
        p=point(u,1.76+.22*sin(18*u)+rng.uniform(-.09,.09),.28)
        bead(parent,*p,(3.8 if lower else 3.1)*(.47+.53*sin(j*1.25)**2),gold if j==3 else pearl)
    return item
blade('Near fin',fin,[(692,395,219,10,5),(664,417,235,33,16),(613,447,250,42,19),
                       (559,473,262,30,12),(524,468,268,15,7),(488,456,274,.6,.6)])
blade('Back fin',whale,[(645,367,159,6,3),(606,335,156,25,16),(547,312,164,21,8),(502,323,167,.6,.5)])
blade('Raised fluke',fluke,[(431,481,154,14,17),(398,491,166,31,28),(357,476,164,46,25),
                       (314,453,185,29,14),(267,463,195,1,1)])
blade('Near fluke',fluke,[(436,488,161,10,11),(396,521,170,35,33),(356,557,183,45,26),
                      (316,579,201,32,16),(267,579,205,17,9),(241,558,207,1,1)],True)

# A broad handkerchief gathered by a real two-piece clothespin. Holes are
# cut into the scalloped hem. Thread and embroidery deform with the cloth.
pin=group('Peg',(937,466,235),whale)
cloth=group('Kerchief',(937,504,246),whale)
def fabric(u,v):
    # Ease the folds into the clamp, with five scallops at the free edge.
    span=10+107*v**.82
    rise=sin(v*pi*.5)
    x=937+u*span+v*(7*sin(2.1*pi*u+.94*v)-6)
    y=503+v*(278-39*u*u)-15*(.5-.5*cos(5*pi*u))*v**6
    z=252+v*9+rise*(19*cos(2.25*pi*u+v*.56)-6*cos(3.5*pi*u)-6*u)
    return x,y,z
def lace():
    w,h=90,44;pts=[];uv=[];faces=[]
    for j in range(h+1):
        v=j/h
        for i in range(w+1):
            u=2*i/w-1
            pts.append(pt(*fabric(u,v)))
            uv.append(((u+1)*.916,v*1.71))
            if j==0 or i==0:continue
            k=j*(w+1)+i
            hole=False
            for r in (9,27,45,63,81):
                for dx,dy in [(0,41),(-4,39),(4,39),(0,37)]:
                    if ((i-.5-r-dx)/1.54)**2+((j-.5-dy)/1.12)**2<1:hole=True
            if not hole:faces.append((k,k-w-1,k-w-2,k-1))
    item=solid('Ivory cloth',pts,faces,flax,cloth,uv=uv)
    sub=item.modifiers.new('Lace edge','SUBSURF');sub.levels=1;sub.render_levels=1
    shell=item.modifiers.new('Cotton thickness','SOLIDIFY');shell.thickness=1.6*U
lace()
def stitch(name,path,size,mat):
    points=[]
    for u,v in path:
        x,y,z=fabric(u,v)
        points.append((x,y,z+1.5))
    tube(name,points,size,mat,cloth,False,2,False)
for j in range(23):
    start=j/23*2-.98
    stitch('Blue running stitch',[(start+i*.009,.796) for i in range(6)],1.56,silk)
stitch('Bound hem',[(-1+2*i/148,.997) for i in range(149)],2.8,pearl)
for side in [-1,1]:
    stitch('Cotton cord',[(side,i/48) for i in range(49)],2.1,pearl)
for i in range(-7,8):
    v=.657+i*.0061
    w=.31*sqrt(1.-(i/7.5)**2)
    stitch('Red fish',[(-.04-w+2*w*k/12,v) for k in range(13)],1.92,red)
for i in range(11):
    stitch('Red tail',[(-.27-.20*k/9,.655+(.011*i-.055)*k/9) for k in range(10)],1.9,red)
stitch('Fish eye',[(.13,.646),(.153,.647)],2.3,shine)
box('Back jaw',937,500,241,25,110,15,boxwood,pin,6).rotation_euler.x=-.08
box('Front jaw',937,499,267,25,108,15,boxwood,pin,6).rotation_euler.x=.08
box('Brass spring',937,488,259,28,8,38,gold,pin,3)
bead(pin,937,488,278,5.2,navy)
for i in range(4):
    x=928+6*i
    tube('Spring coil',[(x,488+6*cos(tau*k/18),273+6*sin(tau*k/18)) for k in range(18)],1.8,gold,pin,ring=True,fine=2,smooth=False)

tube('Wood fibre',[(930,455,279,.1),(932,472,278,.9),(931,481,277,.05)],1.3,pearl,pin)


def uv_finish(ob):
    m=ob.data
    if len(m.materials)==1 and m.materials[0] in [pool,boxwood]:
        layer=m.uv_layers.active or m.uv_layers.new()
        wood=m.materials[0]==boxwood
        for corner in m.loops:
            x,y,z=m.vertices[corner.vertex_index].co/U
            layer.data[corner.index].uv=((.24+x/360,.76+y/375) if wood else
                                         (.45+x/1070,.46+y/728))
deliver('Hai',ROOT/'.local/hai',uv_finish)
