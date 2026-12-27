"""Blender maquette for 上. Run Blender in background with --python sculpt.py."""
from pathlib import Path
from math import cos, exp, pi, sin, tau
import sys

import bmesh
import bpy
import numpy as np
from mathutils import Vector

sys.path.insert(0, str(Path(__file__).resolve().parents[1]))
from studio import (ROOT, U, arctic, cut, deliver, finish, gold, group, navy,
                    orb, pearl, pt, rgb, solid, tube)

OUT = ROOT / '.local/staircase'
OUT.mkdir(parents=True, exist_ok=True)


def pigment(name, width, height, seed, palette):
    """Lay down coarse and fine deposits of pigment in the glazes."""
    rng = np.random.default_rng(seed)
    v, u = np.mgrid[1:0:complex(height), 0:1:complex(width)].astype('f')
    x, y = u*1160, v*1440

    def noise(n):
        a = rng.standard_normal((n+2, n+2), dtype='f')
        dy, j = np.modf(v*n)
        dx, i = np.modf(u*n)
        i, j = i.astype(int), j.astype(int)
        dx *= dx*(3-2*dx)
        dy *= dy*(3-2*dy)
        return (a[j,i]*(1-dx)+a[j,i+1]*dx)*(1-dy)+(a[j+1,i]*(1-dx)+a[j+1,i+1]*dx)*dy

    wash = noise(13)*.49+noise(31)*.28+noise(57)*.22
    grain = noise(94)*.44+noise(218)*.34+noise(386)*.29
    fleck = rng.standard_normal(u.shape, dtype='f')*.21+grain*.61
    rgb_map = np.clip(palette(x, y, wash, grain, fleck), 0, 255)/255
    image = bpy.data.images.new(name, width, height, alpha=False)
    rgba = np.ones((height, width, 4), 'f')
    rgba[:,:,:3] = rgb_map
    image.pixels.foreach_set(rgba.ravel())
    path = OUT / (name+'.png')
    image.filepath_raw = str(path)
    image.file_format = 'PNG'
    image.save()
    bpy.data.images.remove(image)
    return path


def mix(a, b, factor):
    f = np.clip(factor, 0., 1.)[:,:,None]
    return (1-f)*a+f*b


def dusk(x, y, wash, grain, fleck):
    sea = np.clip((x-345)/690,0,1)*.6 + (y/1440)**1.5*.58
    sea += .09*np.sin(x/91-y/103)+.10*wash+.083*grain
    glaze = mix([4,24,75], [0,126,136], sea)
    glaze += (12*grain+5*fleck)[:,:,None]
    glow = np.exp(-((x-667)/133)**2-((y-288)/106)**2)
    glaze = mix(glaze, [255,156,41], glow*(1+.048*wash+.085*grain))
    return glaze+np.maximum(fleck-1.,0)[:,:,None]*[88,88,46]


def stone(x, y, wash, grain, fleck):
    vein = .5 + .21*wash+.10*grain+.08*np.sin(y/25+x/79+wash*3)
    return mix([0,99,121], [48,186,166], vein)+fleck[:,:,None]*[21,18,12]


def shell(x, y, wash, grain, fleck):
    grain_line = np.sin((x+.81*y)/8+wash*3+.29*grain)
    water = np.sin((x+.71*y)/33 + grain_line*.72 + .94*wash)
    nacre = mix([222,161,113], [255,248,220], .70+.11*wash+.13*grain+.089*grain_line)
    nacre = mix(nacre, [124,220,213], np.maximum(water-.62,0)*.35)
    return nacre+fleck[:,:,None]*[3.5,9,17]


def shell_pigment(x, y, wash, grain, fleck):
    y = 920 + y/3
    height = spiral(x,y)
    ridges = np.sin(np.maximum(0, height)*.84+wash*1.3)
    base = shell(x*1.45,y*1.45,wash,grain,fleck)+ridges[:,:,None]*[1,3,6]
    return mix(base, [159,102,62], np.clip(height/50, 0., 1.)**1.4*.7)


def spiral(x,y):
    """Depth of the carved spiral, shared by the mould and its stain."""
    dx,dy = x-886,(y-1186)*.98
    angle = (.55-np.arctan2(dy,dx))/tau
    r = np.hypot(dx,dy)
    t = (np.sqrt(np.maximum(0,1024+120*(r-17)))-32)/60
    s = angle+np.round(t-angle)
    d = r-(17+32*s+30*s*s)
    fade = np.clip(np.minimum((s+.03)*16,(1.96-s)*11),0.,1.)
    return (25+np.minimum(r,118)*.30)*np.exp(-np.sqrt(d*d+5)/(9+.078*r))*fade


night = finish('Midnight · deep pool', '094771', .32, .16, .34,
               pigment('Night', 832, 1024, 702, dusk))
turquoise = finish('Steps · glazed peacock', '0aaca4', .27, .14, .32,
                   pigment('Tile', 512, 512, 129, stone))
nacre = finish('Spiral · nacre', 'ffefcf', .26, .13, .43,
               pigment('Nacre', 640, 640, 183, shell))
shell_mat = finish('Shell · chambers', 'ffe5c2', .32, .14, .34,
                   pigment('Volute', 960, 400, 437, shell_pigment))
celadon = finish('Enamel · celadon', '179aa0', .24, .18, .43)
brass = finish('Shade · spun brass', 'ff9108', .24, .68, .26)
copper = finish('Shade · bronze', 'b95b18', .26, .63, .21)
lemon = finish('Shade · light', 'ffbf37', .21, .56, .32)
warm = finish('Shade · reflector', 'ffad16', .32, .33, .25)
amber = finish('Light · opal', 'ffb82a', .19, .08, .5)
glint = finish('Light · centre', 'ffffbe', .18, .02)
for mat, color, level in ((warm, 'ff8d02', .64), (amber, 'ffc50d', 2.9), (glint,'ffffb5',8.)):
    shader = mat.node_tree.nodes.get('Principled BSDF')
    shader.inputs['Emission Color'].default_value = rgb(color)
    shader.inputs['Emission Strength'].default_value = level


def texture(ob):
    mat = ob.data.materials[0]
    if mat not in (night, turquoise, nacre, shell_mat):
        return
    mesh = ob.data
    layer = mesh.uv_layers.active or mesh.uv_layers.new()
    points = [ob.matrix_world @ v.co / U for v in mesh.vertices]
    uv = []
    for x,y,z in points:
        if mat == night:
            uv.append((.5+x/1160, .5+y/1440))
        elif mat == turquoise:
            uv.append((x/650, y/675))
        elif mat == shell_mat:
            side = max(0,min(1,(abs(x)-421)/60))
            u = x+(1 if x<0 else -1)*side*max(0,191-z)*.68
            uv.append((.5+u/1160, (680+y)/480))
        else:
            uv.append(((x+.22*z)/910, (y-.48*z)/760))
    projected = [uv[corner.vertex_index] for corner in mesh.loops]
    if mat == turquoise:
        # Project the end grain along the azimuth of each winding riser.
        for face in mesh.polygons:
            if abs(face.normal.z)>.76:
                continue
            for i in face.loop_indices:
                x,y,z = points[mesh.loops[i].vertex_index]
                projected[i] = ((z+.26*x)/650,y/675)
    layer.data.foreach_set('uv', [number for pair in projected for number in pair])


def orient(obj):
    mesh = bmesh.new()
    mesh.from_mesh(obj.data)
    bmesh.ops.recalc_face_normals(mesh, faces=list(mesh.faces))
    mesh.to_mesh(obj.data)
    mesh.free()
    return obj


root = group('Shang', (580,720,0))
shaft = group('Backbone', (571,618,0), root)
landing = group('Landing', (737,608,0), root)
foot = group('Waves', (558,1150,24), root)
stairs = group('Steps', (560,831,86), root)
rail = group('Railing', (395,198,54), root)
lamp = group('Lamp', (666,145,158), root)
coil = group('Nautilus', (886,1187,186), root)

# The transverse landing slips behind the upright vault. Each mould has its
# own rolled indigo case and an inset, softer bed of blue glaze.
arch = ('384 231 C 394 139 507 107 600 105 C 721 100 768 156 771 246 '
        'C 775 417 728 623 707 761 C 702 860 707 1008 692 1054 '
        'C 673 1104 377 1107 382 1011 C 384 963 372 937 354 913 '
        'C 300 841 383 732 392 602 C 402 453 371 344 384 231')
arm = ('675 550 C 709 495 829 496 935 480 C 1003 471 1026 514 1025 600 '
       'C 1024 692 995 697 944 702 C 827 712 670 746 658 674 '
       'C 652 631 650 584 675 550')
base = ('108 1217 C 112 1123 128 1047 225 1041 C 352 1035 525 1053 713 1012 '
        'C 872 975 991 978 1038 1100 C 1081 1239 965 1353 847 1331 '
        'C 669 1307 358 1329 176 1329 C 117 1329 99 1298 108 1217')

for label, owner, path, back, lip, top in (
        ('Flight', shaft, arch, -41, 17, 34),
        ('Landing', landing, arm, -36, -11, 12),
        ('Base', foot, base, -38, 29, 51)):
    cut(label+' / indigo', path, navy, owner, back, lip, 19, 28)
    cut(label+' / midnight', path, night, owner, lip-2, top, 15)
tube('Moonlight / vault', [(386,231,49,.09),(405,179,49,.65),(483,121,49,1),
                           (596,101,49,.82),(720,136,49,.1)], 5, arctic, shaft)
tube('Moonlight / landing', [(799,495,27,.04),(888,483,27,.78),(967,482,27,1),
                             (1008,514,27,.06)], 4.3, arctic, landing)
tube('Moonlight / sea', [(107,1200,66,.05),(135,1094,66,.8),(183,1051,66,1),
                         (305,1038,66,.08)], 4.6, arctic, foot)


def star(parent, x, y, z, size, material):
    for a in (.17, pi/2+.17):
        orb('Spark', x, y, z+1, size, size*.16, 1.8, material, parent, a, 12)


for x, y, size in [(448,191,10),(470,222,5),(525,158,7),(552,181,3.5),
                   (570,144,3),(733,193,5),(449,353,4.7),(527,465,3.5)]:
    star(shaft,x,y,49,size,pearl)
for x, y, size in [(857,613,9),(938,545,5),(888,584,4.5),(956,642,3.5)]:
    star(landing,x,y,27,size,pearl)
for x, y, size in [(190,1104,7),(226,1077,3.7)]:
    star(foot,x,y,66,size,pearl)

# Each riser bears against the same inclined tread as its neighbour. The
# fan of wedges narrows on the turn and opens onto the lower platform.
levels = [
    # y, back left/right, front left/right, z left/right, tread tilt
    (501,576,738,580,730,108,99,.17),
    (563,499,735,502,685,126,114,.16),
    (627,425,702,421,633,141,129,.15),
    (693,380,631,367,528,147,139,.14),
    (750,381,586,417,564,155,152,.13),
    (810,410,638,419,614,167,165,.14),
    (881,414,690,418,659,183,181,.15),
    (953,412,705,418,624,179,211,.21),
    (1023,377,659,341,561,207,230,.22),
    (1113,319,550,225,430,197,218,.23),
    (1202,205,442,136,363,162,178,.19)]
ys = levels + [(1246,0,0,0,0,0,0,.2)]


def level_y(i, z):
    return ys[i][0]+(z-54)*ys[i][-1]


def step(i, level):
    y, bl, br, fl, fr, zl, zr, _ = level
    label = 'Step%02d' % (len(levels)-i)
    owner = group(label, ((fl+fr)/2,y,63), stairs)
    ends = [(bl,46),(br,46),(fr,zr),(fl,zl)]
    faces = [(0,1,2,3),(4,7,6,5),(0,4,5,1),(1,5,6,2),(2,6,7,3),(3,7,4,0)]
    for top in (False, True):
        upper,lower = [],[]
        for x,z in ends:
            front = z+3.4 if top and z>80 else z
            upper.append(pt(x,level_y(i,z)+(0 if top else 11),front))
            lower.append(pt(x,level_y(i,z)+11 if top else level_y(i+1,z)+.8,front))
        vs = upper + lower
        mat = nacre if top else turquoise
        obj = orient(solid('Cap' if top else 'Riser', vs, faces, mat, owner, smooth=False))
        bevel = obj.modifiers.new('Arris','BEVEL')
        bevel.width = U*(4.8 if top else 5.4)
        bevel.segments = 4
        obj.modifiers.new('Planed faces','WEIGHTED_NORMAL')


for i, level in enumerate(levels):
    step(i,level)


def turned(label, profile, x, z, material, parent, sides=40):
    """Spin a closed profile around a vertical axis."""
    vertices = []
    faces = []
    for i, (y, radius) in enumerate(profile):
        for k in range(sides):
            a = tau*k/sides
            vertices.append(pt(x+radius*cos(a), y, z+radius*sin(a)))
            if i:
                j = i*sides+k
                n = i*sides+(k+1)%sides
                faces.append((j-sides,j,n,n-sides))
    faces += [tuple(range(sides)), tuple(range(len(vertices)-sides,len(vertices)))]
    return orient(solid(label, vertices, faces, material, parent))


def ring(parent, label, x, y, z, radius, size, material):
    tube(label, [(x+radius*cos(a*tau/28),y,z+radius*sin(a*tau/28)) for a in range(28)],
         size, material, parent, ring=True, smooth=False, fine=2)


# Dark metal spindles, turned feet and ferrules. Each foot rests on its
# corresponding tread, below the same station of the helical handrail.
rail_keys = [
    (395,198,55,5), (382,229,74,14), (404,263,98,18),
    (486,308,114,19), (596,358,121,20), (674,401,105,20),
    (736,454,93,19), (760,523,110,17), (738,584,145,18),
    (662,637,185,20), (544,689,214,20), (426,752,209,20),
    (358,815,166,19), (337,876,105,15), (349,914,72,9), (373,939,55,5)]


def spline(keys, s):
    i = min(int(s),len(keys)-2)
    a,b,c,d = [Vector(keys[max(0,min(len(keys)-1,i+k))]) for k in (-1,0,1,2)]
    t = s-i
    return b+t*.5*(c-a+t*(2*a-5*b+4*c-d+t*(-a+3*b-3*c+d)))


def helical_rail():
    points = [spline(rail_keys,i/10) for i in range((len(rail_keys)-1)*10+1)]
    vertices, faces, trim = [], [], []
    count = 24
    for i, (x,y,z,r) in enumerate(points):
        change = points[min(i+1,len(points)-1)]-points[max(0,i-1)]
        tangent = change.xyz.normalized()
        normal = Vector((-tangent.y,tangent.x,0)).normalized()
        front = tangent.cross(normal)
        for k in range(count):
            a = k*tau/count
            p = Vector((x,y,z))+normal*(r*cos(a))+front*(r*1.05*sin(a))
            vertices.append(pt(*p))
            if i:
                j = i*count+k
                n = i*count+(k+1)%count
                faces.append((j-count,j,n,n-count))
        p = Vector((x,y,z))+normal*(r*.56)+front*(r*.81)
        trim.append((*p, min(1,r/18)))
    faces += [tuple(range(count)), tuple(range(len(vertices)-count,len(vertices)))]
    orient(solid('Pearl handrail',vertices,faces,nacre,rail))
    tube('Inlaid gold',trim,2.25,lemon,rail,smooth=False,fine=1)


helical_rail()
for x,y,z,_ in (rail_keys[0],rail_keys[-1]):
    orb('Rail socket',x,y,46,16,16,10,celadon,shaft,steps=20)
    orb('Collar',x,y,54,11,11,7,gold,rail,steps=20)
for index, level in [(2,3),(3,2),(4,0),(5,0)]:
    x, top, z, _ = rail_keys[index]
    if level == 0:
        z = min(z,95)
    bottom = level_y(level,z)
    turned('Enamel spindle', [(top,9),(top+19,11.5),(top+34,9.7),
           (bottom-30,9),(bottom-24,10),(bottom-14,10.6),(bottom-11,14),
           (bottom-7,14.8),(bottom,14.6)], x,z,celadon,rail,20)
    for y in (top+24,bottom-14):
        ring(rail,'Ferrule',x,y,z,10.4,2.7,gold)
    if index == 4:
        tube('Saddle', [(x,top+9,z-4),(x,top+6,z+27)], 10, gold,rail)

# Rosette bolted to the vault, projecting pin, and pendant mounted on it.
orb('Rosette',666,143,51,28,27,9,copper,shaft,steps=28)
orb('Rosette face',666,143,57,22,21,8,brass,shaft,steps=28)
for x in (650,682):
    orb('Screw',x,143,64,2.6,2.6,2.1,lemon,shaft,steps=12)
tube('Bracket',[(666,145,59),(666,145,154)],9,copper,shaft)
orb('Cap nut',666,145,158,18,14,19,lemon,lamp,steps=28)
turned('Stem', [(145,8),(159,8),(162,13),(170,14),(174,17),(179,28)],
       666,158,brass,lamp,32)
turned('Shade', [(177,11),(178,25),(182,35),(187,42),(196,48),
       (204,51),(210,55),(217,66),(225,77),(230,82),(234,82),(236,79),
       (231,62),(227,40),(227,24),(231,17),(229,14)],666,158,brass,lamp,64)
ring(lamp,'Top moulding',666,179,158,24,3.8,lemon)
ring(lamp,'Shade bead',666,206,158,51.5,2,lemon)
ring(lamp,'Shade rim',666,233,158,81,4.6,lemon)
turned('Reflector',[(229,14),(229,37),(233,60),(236,76),(235,41),(233,16)],
       666,158,warm,lamp,48)
turned('Light',[(231,30),(235,37),(245,41),(257,40),(269,37),(278,32),
       (287,24),(293,15),(296,7)],666,158,amber,lamp,44)
turned('Finial',[(292,16),(295,19),(301,18),(305,13),(308,6),(309,1)],
       666,158,copper,lamp,32)
ring(lamp,'Lower rim',666,295,158,16,2.3,lemon)
orb('Reflected light',654,249,197,7,8,2,glint,lamp,.24,18)


def channels(x,y):
    if x>785:
        return 0
    depth = 0
    for i,x0 in enumerate((228,333,465,589,675,736)):
        u = (y-1240)/120
        delta = x-x0+(86-6*i)*u+(41-2.5*i)*u*u
        depth += exp(-abs(delta)/23)
    return depth*max(0,min(1,(785-x)/110))*17


def nautilus():
    # Sections specify the lip, the keel and the height of the crown.
    sections = [
        (92,1245,1253,133),(97,1240,1294,160),(111,1245,1322,182),
        (146,1247,1342,221),(218,1232,1344,263),(319,1207,1342,285),
        (459,1157,1339,295),(575,1090,1336,302),(707,1029,1336,306),
        (803,996,1339,320),(876,987,1346,332),(927,994,1341,314),
        (981,1014,1317,279),(1024,1051,1279,244),(1053,1101,1231,206),
        (1062,1146,1184,155),(1065,1160,1166,142)]
    vertices,faces = [],[]
    front = 94
    n = front+16
    samples = []
    for i,(a,b) in enumerate(zip(sections,sections[1:])):
        steps = max(4,round((b[0]-a[0])/(2.4 if a[0]>680 else 5.2)))
        samples.extend(spline(sections,i+k/steps) for k in range(steps))
    samples.append(Vector(sections[-1]))
    for i,(x,top,base,peak) in enumerate(samples):
        for j in range(n):
            u = j/front
            a = pi*(u+.055*sin(tau*u)) if j<front else pi+pi*(j-front)/16
            y = (top+base-(base-top)*cos(a))/2
            crest = max(0,sin(a))**.51
            z = 118
            if j<=front:
                form = spiral(x,y)+channels(x,y)
                z += crest*(peak-118-form)
            else:
                z -= 58*abs(sin(a))**.6
            vertices.append(pt(x,y,z))
            if i:
                k = i*n+j
                m = i*n+(j+1)%n
                faces.append((k-n,k,m,m-n))
    faces += [tuple(range(n)),tuple(range(len(vertices)-n,len(vertices)))]
    orient(solid('Nautilus wave',vertices,faces,shell_mat,coil))


nautilus()
bpy.data.orphans_purge(do_recursive=True)
deliver('Shang',OUT,customize=texture,where=(.132,.125,1.4))
