"""六. Run ../ba/pigments.py, then Blender --background --python tools/lettering/liu/sculpt.py."""
from pathlib import Path
from math import pi, tau, sin, cos, sqrt
import sys
sys.dont_write_bytecode=True
sys.path.insert(0,str(Path(__file__).resolve().parents[1]))
import studio as s
from studio import (ROOT, Vector, finish, group, cut, solid, tube, orb, box, navy, gold,
                    pearl, milk, shine, blush, red, rng, bpy, bmesh)

s.U=U=.00075
origin=(1589,367)
def pt(x,y,z=0):
    return Vector(((x-origin[0])*U,(origin[1]-y)*U,z*U))
s.pt=pt
OUT=ROOT/'.local/ba_liu'
wood=finish('Sea green · cypress','88ad90',.43,.04,.14,OUT/'mint.jpg')
paper=finish('Limewash · old wall','f4d6a5',.49,.01,.17,OUT/'plaster.jpg')
sunlight=finish('Sunlight · amber','ffac26',.25,.11,.32,OUT/'sun.jpg')
chalk=finish('Poppy · chalk','d94721',.54,0,.09,OUT/'poppy.jpg')
wax=finish('Dandelion · chalk','ffa000',.53,.01,.11,OUT/'butter.jpg')
blue=finish('Sea blue · chalk','2b6191',.55,0,.09,OUT/'denim.jpg')
sage=finish('Grass · chalk','427925',.54,0,.09,OUT/'leaf.jpg')
sunset=finish('Summer sky','8fdce8',.53,0,.06,OUT/'sky.jpg')
bronze=finish('Darkened brass','a46734',.38,.56,.23)
bright=finish('Sanded edges','c2dba7',.53,.01,.08)
honey=finish('Amber · light','ffb529',.32,.11,.26)
shell=finish('Shell pink','d39a66',.44,.01,.12)
root=group('Liu',(*origin,0))
sun=group('Sun',(1590,213,2),root)
home=group('Home',(1543,391,0),root)
marks=group('Wall',(1638,390,0),root)
window=group('Window',(1590,315,5),root)
west=group('West',(1461,321,39),window)
east=group('East',(1722,314,39),window)
boat=group('Sail',(1577,341,15),window)
drawing=group('Drawing',(1493,528,17),home)
rays=group('Rays',(1528,443,17),home)
star=group('Star',(1714,493,17),marks)
ruler=group('Ruler',(1668,476,17),marks)


def ellipse(x,y,rx,ry):
    pts=[(x+rx,y), (x+rx,y+ry*.5523),(x+rx*.5523,y+ry),(x,y+ry),
         (x-rx*.5523,y+ry),(x-rx,y+ry*.5523),(x-rx,y),
         (x-rx,y-ry*.5523),(x-rx*.5523,y-ry),(x,y-ry),
         (x+rx*.5523,y-ry),(x+rx,y-ry*.5523),(x+rx,y)]
    return ' '.join(f'{a} {b}' for a,b in pts)


# The dot is a shallow, painted cabochon with a copper-toned retaining ring.
cut('Sun · indigo bezel',ellipse(1590,213,55.8,54),navy,sun,-13,4,6,6.5,res=18)
cut('Sun · brass seat',ellipse(1590,213,55,53.5),gold,sun,8,10,2.6,1.8,res=16)
orb('Sun · crown',1590,213,9,56,54,25,sunlight,sun,steps=84)


def daylight(a,r,rise=0):
    return (1590+56*r*cos(a),213+54*r*sin(a),9+25*sqrt(max(0,1-r*r))+rise)


for i,(a,b,r,h,m) in enumerate([(3.33,4.85,.82,1.75,pearl),(3.92,5.28,.91,.94,honey),
                                 (.22,1.85,.9,1.37,honey),(3.23,4.03,.73,.56,milk)]):
    tube('Sun · glint',[(*daylight(a+(b-a)*j/22,r,.4),.055+sin(j*pi/22)) for j in range(23)],
         h,m,sun,False,2,False)
for a,r,k in [(3.89,.648,3.7),(4.1,.69,1.62),(5.47,.71,2.2),(1.27,.69,2.5)]:
    x,y,z=daylight(a,r)
    orb('Sun · seed',x,y,z+.55,k,k*.73,1.14,shine,sun,a+pi/2,16)
for a,r,k in [(3.33,.53,3.8),(.53,.63,2.65),(2.49,.76,1.61)]:
    s.spark(sun,*daylight(a,r,.4),k)


def wall(label,path,owner):
    cut(label+' · indigo',path,navy,owner,-12.8,4,5.6,7.4,res=14)
    cut(label+' · plaster',path,paper,owner,4,11,6,0,res=14)


# Childhood crayon drawings carried on the two diagonal strokes.
left="""1505 399 C 1520 370 1554 388 1569 404
 C 1583 420 1547 502 1522 548 C 1508 578 1472 579 1449 557
 C 1429 539 1436 515 1451 490 C 1467 462 1484 438 1505 399"""
right="""1612 403 C 1635 375 1664 376 1678 395
 C 1702 428 1724 455 1745 492 C 1765 527 1741 559 1712 568
 C 1687 576 1674 565 1661 540 C 1639 496 1626 462 1610 428
 C 1605 417 1606 410 1612 403"""
wall('Home',left,home)
wall('Height marks',right,marks)
for o,points in [(home,[(1452,495),(1485,444),(1513,394),(1535,389),(1562,405)]),
                 (marks,[(1613,436),(1612,409),(1638,390),(1661,387),(1687,414)])]:
    tube('Paint · rolled edge',[(x,y,17,.06 if i in (0,len(points)-1) else 1) for i,(x,y) in enumerate(points)],
         1.38,pearl,o)
for o,points in [(home,[(1557,471),(1539,514),(1505,561),(1472,565)]),
                 (marks,[(1681,556),(1702,562),(1731,548),(1745,525)])]:
    tube('Paint · ochre edge',[(x,y,17,.04 if i in (0,len(points)-1) else .8) for i,(x,y) in enumerate(points)],
         1.12,shell,o)


def draw(owner,points,r,m,depth=17.46):
    # Separate, slightly off-register passes leave a dry, irregular chalk edge.
    path=[]
    for i,(a,b) in enumerate(zip(points,points[1:])):
        steps=max(2,round(sqrt((b[0]-a[0])**2+(b[1]-a[1])**2)/3))
        for j in range(steps):
            u=j/steps
            x=(1-u)*a[0]+u*b[0]+rng.uniform(-.34,.34)
            y=(1-u)*a[1]+u*b[1]+rng.uniform(-.34,.34)
            path.append((x,y,depth+rng.uniform(-.09,.09),rng.uniform(.85,1.13)))
    path.append((*points[-1],depth,.81))
    tube('Crayon',path,r,m,owner,False,2,False)
    for p in [path[0],path[-1]]:
        orb('Crayon · dab',*p[:3],r*.85,r*.89,r*.88,m,owner,steps=10)
    if r>1:
        dx,dy=path[1][0]-path[0][0],path[1][1]-path[0][1]
        l=max(.01,sqrt(dx*dx+dy*dy))
        tube('Crayon · grain',[(x-dy/l*r,y+dx/l*r,depth-.14,u) for x,y,z,u in path],
             r*.29,m,owner,False,1,False)


for j in range(-6,7):
    w=14*sqrt(1-(j/6.8)**2)
    draw(rays,[(1528-w,443+2*j+.14*w),(1528+w,443+2*j-.14*w)],1.19,wax)
draw(rays,[(1528+15.6*cos(.35+tau*i/25),443+15.9*sin(.35+tau*i/25)) for i in range(27)],1.91,chalk,18.5)
for i in range(8):
    a=tau*i/8+.035
    distance=[29,32,31,32,31,29,31,30][i]
    draw(rays,[(1528+21*cos(a),443+21*sin(a)),(1528+distance*cos(a),443+distance*sin(a))],2.14,chalk)
draw(drawing,[(1464,499),(1492,474),(1521,499),(1494,498),(1465,500)],1.71,blue)
draw(drawing,[(1472,499),(1473,529),(1513,528),(1513,498)],1.71,blue)
draw(drawing,[(1494,528),(1493,506),(1484,507),(1484,516),(1501,515),(1500,506),(1492,506)],1.54,blue)
for j in range(9):
    x=1455+j*7.2; y=553-.006*(x-1485)**2
    h=rng.uniform(8,14)
    draw(drawing,[(x-4,y-h+1.7),(x-1,y-h*.6),(x,y)],1.18,sage)
    if j%2==1:
        draw(drawing,[(x+2,y),(x+4,y-h*.6),(x+8,y-h*.94)],1.08,sage)
draw(drawing,[(1515,539),(1522,520),(1532,511)],1.27,sage)
draw(drawing,[(1522,521),(1519,507)],1.23,sage)
draw(drawing,[(1519,531),(1532,523)],1.35,sage)
for j in range(5):
    x=1652.5+j*1.7; y=419+j*27.5
    draw(ruler,[(x,y),(x+12,y+.16),(x+26,y-.52)],2.58,chalk)
draw(star,[(1714,472),(1725,510),(1694,485),(1733,485),(1702,510),(1714,472)],1.72,sage)

# Through the shutters: sky, moving sail and two overlapping crests.
base="""1436 323 C 1439 284 1450 272 1472 275
 C 1572 282 1630 275 1705 263 C 1734 256 1745 286 1744 320
 C 1745 354 1732 367 1714 366 C 1606 367 1566 367 1470 372
 C 1446 374 1435 351 1436 323"""
cut('Bay · indigo surround',base,navy,window,-5,2,5.3,7.6,res=14)
cut('Bay · sky',base,sunset,window,6,9,2,res=12)
for x,y,r in [(1518,304,24),(1634,295,13),(1681,310,19)]:
    orb('Cloud',x,y,11,r,r*.13,1.12,pearl,window,steps=20)
    for j in (-1,0,1):
        orb('Cloud',x+j*r*.34,y-r*.091,11.35,r*(.23+.04*j),r*(.24-.1*abs(j)),1.73,milk,window,steps=14)
for x,y,k in [(1554,295,1.2),(1601,309,.89),(1614,303,.63)]:
    tube('Swallow',[(x-8*k,y-4*k,11.3,.11),(x-3*k,y-3*k,11.5,.88),(x,y,11.4,.81),
                    (x+2*k,y-4*k,11.5),(x+6*k,y-6*k,11.4,.04)],1.2,navy,window,False,1)
cut('Bay · far shore',"""1441 328 C 1512 321 1664 334 1737 321
 C 1731 364 1707 364 1674 362 C 1615 361 1548 364 1478 369
 C 1453 369 1442 352 1441 328""",s.cyan,window,11,12.6,1.16,res=10)
cut('Bay · near shore',"""1457 350 C 1506 323 1558 361 1619 346
 C 1668 334 1696 350 1725 340 C 1718 360 1707 362 1674 361
 C 1573 358 1484 382 1457 350""",s.lapis,window,14,16,.86,res=10)
# The rounded sill sits in front of the lower edge of the sea.
tube('Sill · bronze rail',[(x,y,14) for x,y in [(1454,368),(1486,369),(1537,367),
     (1594,365),(1654,364),(1694,364),(1727,364)]],3.16,bronze,window)
tube('Sill · rim',[(x,y,16.31) for x,y in [(1454,367),(1486,368),(1537,366),
     (1594,364),(1654,363),(1694,363),(1727,363)]],.92,gold,window)
for i in range(33):
    x=rng.uniform(1478,1696);y=rng.uniform(330,355)
    if 1546<x<1604:continue
    orb('Sunlit sea',x,y,14.1 if y<344 else 16.8,rng.uniform(1,5),rng.uniform(.39,.81),.44,
        rng.choice((s.arctic,pearl,honey)),window,steps=10)
cut('Dinghy',"""1553 337 C 1574 341 1585 339 1601 336
 C 1598 347 1563 354 1553 337""",bronze,boat,17.3,19.3,1.15,res=10)
tube('Gunwale',[(1553,337,20.55),(1578,339,20.55),(1600,336,20.55)],.95,gold,boat)
tube('Mast',[(1576,338,17),(1576,300,17)],1.17,bronze,boat)
cut('Sail · scarlet',"""1573 304 C 1569 316 1559 325 1554 333
 C 1558 333 1568 333 1573 333 C 1573 327 1572 314 1573 304""",red,boat,17,19,.76,res=8)
cut('Sail · linen',"""1579 306 C 1584 318 1593 328 1597 332
 C 1593 332 1582 332 1579 333 C 1579 326 1580 316 1579 306""",milk,boat,17,19,.76,res=8)
tube('Sail seam',[(1559,331,19.85,.09),(1566,324,19.86,.81),(1571,314,19.83,.03)],.73,blush,boat)
tube('Hull glint',[(1559,340,20.44,.04),(1570,344,20.52,.76),(1589,342,20.31,.04)],.71,pearl,boat)
tube('Wake',[(1549,346,19,.1),(1564,345,20),(1585,346,19,.93),(1603,341,19,.1)],1.35,milk,boat)

# A gently bowed transom, each stile and louvre follows the curved frame.
def top(x):
    d=x-1544
    return 278-.00052*d*d-.016*d


def sill(x):
    d=x-1628
    return 368-.015*d+.00013*d*d


def board(name,g,xa,xb,ta,tb,z,thick,slope=0,vertical=False):
    pts=[];faces=[]
    count=9 if not vertical else 2
    for j in range(count+1):
        u=j/count
        x=xa+(xb-xa)*u
        for k in range(4):
            v=1 if k in (1,2) else 0
            y=top(x)+(sill(x)-top(x))*(ta+(tb-ta)*v)
            depth=z+slope*v-(thick if k>1 else 0)
            pts.append(pt(x,y,depth))
            if j:
                i=j*4+k;n=j*4+(k+1)%4
                faces.append((i-4,i,n,n-4))
    faces.extend([(0,1,2,3),tuple(reversed(range(len(pts)-4,len(pts))))])
    item=solid(name,pts,faces,wood,g)
    bm=bmesh.new();bm.from_mesh(item.data)
    bmesh.ops.recalc_face_normals(bm,faces=list(bm.faces))
    bm.to_mesh(item.data);bm.free()
    bevel=item.modifiers.new('Worn edges','BEVEL')
    bevel.width=(1.74 if slope else 2.1)*U;bevel.segments=4;bevel.angle_limit=.45
    item.modifiers.new('Planed faces','WEIGHTED_NORMAL')
    item['grain']=int(vertical)
    item['phase']=rng.random()


cut('West jamb',"""1456 276 C 1460 294 1459 352 1457 372
 C 1423 361 1426 297 1456 276""",wood,window,12,32,3.32,res=16)['grain']=1
cut('East jamb',"""1726 264 C 1725 299 1725 335 1727 366
 C 1755 352 1751 280 1726 264""",wood,window,12,32,3.32,res=16)['grain']=1
for g,x1,a,b,x2 in [(west,1463,1483,1573,1592.66),(east,1594.35,1616,1701,1720)]:
    board('Outer stile',g,x1,a,0,1,36,13,vertical=True)
    board('Inner stile',g,b,x2,0,1,36,13,vertical=True)
    board('Top rail',g,a,b,0,.189,35,12)
    board('Sill',g,a,b,.813,1,35,12)
    for j in range(4):
        u=.174+.161*j
        board('Louvre',g,a,b,u,u+.172,28.2,5.2,slope=8.4)
        path=[]
        for k in range(14):
            t=k/13;x=a+3+t*(b-a-6)
            y=top(x)+(sill(x)-top(x))*(u+.134)
            path.append((x,y,35.17,.07+.74*sin(pi*t)))
        tube('Rubbed lower edge',path,.62,bright,g,False,1,False)
    for x in [x1+3,b+3]:
        tube('Worn upright',[(x,top(x)+4,35.9,.05),(x-.4,top(x)+19,35.96,.92),
            (x,sill(x)-12,35.97,.74),(x,sill(x)-3,36,.03)],.72,bright,g,False,1)
    for x in (x1+9.4,x2-9.4):
        # Scratches in the green enamel run with the underlying cypress grain.
        for j in range(5):
            tx=x+rng.uniform(-6,6)
            ty=rng.uniform(top(tx)+9,sill(tx)-17)
            width=rng.uniform(.27,.63)
            tube('Dry brush',[(tx,ty-2,36,.07),(tx+.67,ty+1.3,36,.6),
                               (tx+.24,ty+rng.uniform(5,12),36,.08)],width,
                 rng.choice((bright,shell,bronze)),g,False,1,False)
    for x in [a+6,b-6]:
        for y in [top(x)+7,sill(x)-7]:
            orb('Nail',x,y,35.1,1.4,1.4,.67,bronze,g,steps=12)
            tube('Slot',[(x-.81,y+.36,35.72),(x+.81,y-.36,35.72)],.25,navy,g,False,1,False)


def hinge(x,y,g,direction):
    box('Frame leaf',x-direction*6.12,y,36,8,21,3.2,bronze,window,1.32)
    box('Door leaf',x+direction*6.12,y,37.4,8,21,3.2,gold,g,1.32)
    for i in [-1,1]:
        owner=window if i<0 else g
        for k in [-1,1]:
            a=x+i*direction*6.18
            b=y+k*5.85;z=38.81 if i>0 else 37.38
            orb('Screw',a,b,z,2,2,.98,gold,owner,steps=14)
            tube('Slot',[(a-.74,b-.57,z+.85),(a+.74,b+.57,z+.85)],.32,navy,owner,False,1,False)
    tube('Axle',[(x,y-13,39),(x,y+13,39)],1.58,bronze,window,False,3,False)
    for j in range(3):
        h=y+(j-1)*7.6
        owner=g if j==1 else window
        tube('Knuckle',[(x,h-3.55,39),(x,h+3.55,39)],3.31,gold,owner,False,3,False)
        for edge in (-3.31,3.31):
            tube('Turned collar',[(x+3.2*sin(tau*j/18),h+edge,39+3.2*cos(tau*j/18))
                 for j in range(18)],.42,bronze,owner,True,1,False)
    for y1 in [y-12.1,y+12.1]:
        orb('Hinge cap',x,y1,39,3.13,2.4,3.13,gold,window,steps=16)


for y in [305,345]:hinge(1461,y,west,1)
for y in [296,337]:hinge(1722,y,east,-1)


def project(ob):
    m=ob.data
    mat=m.materials[0]
    if mat not in (paper,wood,sunset,sunlight,blue,sage,chalk,wax,s.lapis,s.cyan):return
    layer=m.uv_layers.active or m.uv_layers.new()
    def uv(vertex):
        v=m.vertices[vertex].co
        x=v.x/U+origin[0]; y=origin[1]-v.y/U
        if mat==wood:
            # Continue grain around sidewalls and the rolled edges of the slats.
            p=ob.get('phase',0)
            x+=v.z*.87/U
            y+=v.z*.68/U
            if ob.get('grain',0): return (p+y/205,1-x/141)
            return (p+x/193,1-y/129)
        if mat in (s.cyan,s.lapis):return ((x-1418)/344,1-(y-312)/128)
        if mat==sunset:return ((x-1421)/336,1-(y-251)/137)
        if mat==sunlight:return ((x-1532)/116,1-(y-157)/112)
        if mat==paper:return ((x-1395)/398,1-(y-336)/352)
        return (x/71,1-y/71)
    layer.data.foreach_set('uv',[n for loop in m.loops for n in uv(loop.vertex_index)])


s.deliver('Liu',OUT,customize=project)
