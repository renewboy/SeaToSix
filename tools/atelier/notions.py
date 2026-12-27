"""Build the sampler's two groups of small objects in Blender.

The tabletop is shot by a fixed orthographic camera. Bake area-light
transport and shadow coverage with the same projection as the mesh UVs.
The pinning, hoop, sheet, daylight modulation and page turns run in Godot.
"""
from pathlib import Path
from math import pi, tau, sin, cos, sqrt, exp, atan2, radians
import random, sys
import bpy, bmesh
import numpy as np
from mathutils import Vector as V, Matrix
from mathutils.geometry import interpolate_bezier

ROOT=Path(__file__).resolve().parents[2]
SOURCE=ROOT/'design/needlework'
OUT=ROOT/'.local/needlecraft'
LIVE=ROOT/'godot/ui/quilt'
OUT.mkdir(parents=True,exist_ok=True)
M=.001
Z=V((0,0,1))
X=V((1,0,0))
Y=V((0,1,0))
rng=random.Random(456)
mix=lambda a,b,t:a+(b-a)*t
parts=[]
draft='draft' in sys.argv

def color(t):
    return [((int(t[j:j+2],16)/255+.055)/1.055)**2.4 for j in (0,2,4)]+[1]

def setup():
    bpy.ops.wm.read_factory_settings(use_empty=True)
    bpy.context.preferences.filepaths.save_version=0
    parts.clear()
    scene=bpy.context.scene
    scene.unit_settings.system='METRIC'
    scene.render.engine='CYCLES'
    scene.cycles.samples=10 if draft else 56
    scene.cycles.max_bounces=5
    scene.cycles.use_denoising=True
    scene.render.film_transparent=True
    scene.view_settings.view_transform='AgX'
    scene.view_settings.look='AgX - Medium High Contrast'
    scene.render.image_settings.file_format='PNG'
    scene.render.image_settings.color_mode='RGBA'
    sky=scene.world=bpy.data.worlds.new('Blue hour fill')
    sky.color=(.52,.67,.83)
    for pos,energy,size,col in [((-.435,.45,1.08),24,.41,'ffdfb4'),
                                  ((.44,.25,.37),3.6,.46,'ffede0'),
                                  ((.12,-.37,.5),1.8,.45,'83ceff')]:
        d=bpy.data.lights.new('Window','AREA')
        d.energy=energy;d.shape='DISK';d.size=size;d.color=color(col)[:3]
        ob=bpy.data.objects.new('Window',d)
        scene.collection.objects.link(ob)
        ob.location=pos
        ob.rotation_euler=(-ob.location).to_track_quat('-Z','Y').to_euler()
    bpy.ops.mesh.primitive_plane_add(size=4)
    plane=bpy.context.object
    plane.name='Shadow receiver'
    plane.is_shadow_catcher=True
    plane.data.materials.append(paint('Celadon','95b8ad',.82))

def paint(name,tint,rough=.42,metal=0,coat=0,tex=None,relief=0,scatter=0,noise=0):
    m=bpy.data.materials.new(name)
    if not m.node_tree:m.use_nodes=True
    tree=m.node_tree
    connect=tree.links.new
    p=tree.nodes.get("Principled BSDF")
    base=p.inputs["Base Color"]
    base.default_value=color(tint)
    p.inputs["Roughness"].default_value=rough
    p.inputs["Metallic"].default_value=metal
    p.inputs["Coat Weight"].default_value=coat
    p.inputs["Coat Roughness"].default_value=.17
    if tex or noise:
        if tex:
            sample=tree.nodes.new('ShaderNodeTexImage')
            sample.image=bpy.data.images.load(str(tex),check_existing=True)
            coord=tree.nodes.new('ShaderNodeUVMap')
            coord.uv_map='UVMap'
            coord.location=(-1140,270)
            connect(coord.outputs['UV'],sample.inputs['Vector'])
            src=sample.outputs['Color']
        else:
            sample=tree.nodes.new('ShaderNodeTexNoise')
            sample.inputs['Scale'].default_value=noise
            sample.inputs['Detail'].default_value=5.
            src=sample.outputs['Fac']
        sample.location=(-890,260)
        multiply=tree.nodes.new('ShaderNodeMixRGB')
        multiply.location=(-610,310)
        multiply.blend_type='MULTIPLY'
        multiply.inputs[0].default_value=.44 if noise else 1.
        multiply.inputs[1].default_value=color(tint)
        connect(src,multiply.inputs[2])
        if tex:
            gamma=tree.nodes.new('ShaderNodeGamma');gamma.location=(-360,310)
            gamma.inputs['Gamma'].default_value=.79
            connect(multiply.outputs[0],gamma.inputs['Color'])
            connect(gamma.outputs[0],base)
        else:connect(multiply.outputs[0],base)
        if relief:
            bump=tree.nodes.new('ShaderNodeBump');bump.location=(-290,-60)
            bump.inputs['Strength'].default_value=.48
            bump.inputs['Distance'].default_value=relief*M
            connect(src,bump.inputs['Height'])
            connect(bump.outputs['Normal'],p.inputs['Normal'])
    if scatter:
        # Backlighting is warmest on the papery edges of each bract.
        t=tree.nodes.new('ShaderNodeBsdfTranslucent')
        t.location=(100,-70)
        connect(gamma.outputs[0],t.inputs['Color'])
        mix_shader=tree.nodes.new('ShaderNodeMixShader');mix_shader.location=(320,260)
        mix_shader.inputs[0].default_value=scatter
        connect(p.outputs[0],mix_shader.inputs[1])
        connect(t.outputs[0],mix_shader.inputs[2])
        final=tree.nodes.get('Material Output');final.location=(555,260)
        connect(mix_shader.outputs[0],final.inputs['Surface'])
    return m

def add(ob,mat):
    ob.data.materials.append(mat)
    parts.append(ob)
    return ob

def surface(name,verts,polys,mat,uv=None):
    me=bpy.data.meshes.new(name)
    me.from_pydata([M*V(p) for p in verts],[],polys)
    me.polygons.foreach_set("use_smooth",[True]*len(me.polygons))
    if uv:
        layer=me.uv_layers.new()
        layer.data.foreach_set("uv",[k for corner in me.loops for k in uv[corner.vertex_index]])
    me.update()
    obj=bpy.data.objects.new(name,me)
    bpy.context.scene.collection.objects.link(obj)
    return add(obj,mat)

def tube(name,points,r,material,sides=7,end=None):
    vs=[]; faces=[]; binormal=Z
    for j,k in enumerate(points):
        tangent=(V(points[min(len(points)-1,j+1)])-V(points[max(0,j-1)])).normalized()
        if abs(binormal.dot(tangent))>.97:binormal=X if abs(tangent.x)<.91 else Y
        normal=tangent.cross(binormal).normalized()
        binormal=normal.cross(tangent)
        radius=mix(r,end,j/(len(points)-1)) if end is not None else r
        for i in range(sides):
            a=i*tau/sides
            vs.append(V(k)+(cos(a)*normal+sin(a)*binormal)*radius)
            if j:
                h=j*sides+i;l=j*sides+(i+1)%sides
                faces.append((h-sides,h,l,l-sides))
    faces+=[tuple(range(sides)),tuple(reversed(range(len(vs)-sides,len(vs))))]
    return surface(name,vs,faces,material)

def bez(*ctrl,n=16):
    return interpolate_bezier(*[V(p) for p in ctrl],n+1)

def lathe(name,origin,axis,profile,mat,n=72,flower=0):
    # Cross-section is ordered from the low to the high end of the axis.
    a=axis.normalized()
    b=a.cross(Z if abs(a.z)<.9 else X).normalized()
    c=a.cross(b)
    points=[]; polys=[];uv=[]
    m=len(profile)
    for i in range(n+1):
        t=tau*i/n
        radial=b*cos(t)+c*sin(t)
        for j,(r,h) in enumerate(profile):
            q=r*(1+flower*cos(6*t))
            points.append(V(origin)+axis*h+radial*q)
            uv.append((i/n,(h-profile[0][1])/max(.1,profile[-1][1]-profile[0][1])))
            if i*j:
                k=i*m+j
                polys.append((k-m-1,k-1,k,k-m))
    return surface(name,points,polys,mat,uv)

def circle(origin,r,thin,mat,axis=Z,petals=0):
    return lathe('Beading',origin,axis,[(r+thin*cos(tau*i/9),thin*sin(tau*i/9)) for i in range(10)],mat,60,petals)

def button(center,r,angle,mat,rim,flower=0):
    # A shallow dish with a rolled rim, perforated all the way through.
    c=V(center)
    profile=[(0,0),(.83,0),(.926,.21),(.988,1.1),(1,2.48),(.99,4.24),
           (.944,5.11),(.866,5.6),(.816,5.37),(.755,4.61),(.71,3.98),(.64,3.55),(.43,3.3),(0,3.22)]
    obj=lathe("Glazed button",c,Z,[(r*u,v*r/18) for u,v in profile],mat,96,flower)
    bm=bmesh.new();bm.from_mesh(obj.data)
    bmesh.ops.remove_doubles(bm,verts=list(bm.verts),dist=.000005)
    bmesh.ops.recalc_face_normals(bm,faces=list(bm.faces))
    bm.to_mesh(obj.data);bm.free()
    bpy.context.view_layer.objects.active=obj
    holes=2 if flower else 4
    for i in range(holes):
        a=angle+tau*i/holes
        point=c+r*.33*(X*cos(a)+Y*sin(a))
        bpy.ops.mesh.primitive_cylinder_add(vertices=22,radius=M*r*.136,depth=.026,location=M*point)
        cylinder=bpy.context.object
        mod=obj.modifiers.new('Piercing','BOOLEAN')
        mod.operation='DIFFERENCE'
        mod.solver='EXACT'
        mod.object=cylinder
        bpy.context.view_layer.objects.active=obj
        bpy.ops.object.modifier_apply(modifier=mod.name)
        bpy.data.objects.remove(cylinder,do_unlink=True)
    bevel=obj.modifiers.new("Hole lips","BEVEL");bevel.width=.00049;bevel.segments=3
    bevel.limit_method='ANGLE';bevel.angle_limit=.89
    obj.modifiers.new('Glaze normals','WEIGHTED_NORMAL')
    circle(c+Z*r*.307,r*.873,.52,rim,petals=flower)
    if not flower:
        circle(c+Z*r*.195,r*.625,.34,rim)
        for i in range(16):
            a=tau*i/16+angle
            tube('Rim paint',[c+Z*r*.228+r*.748*(X*cos(a+d)+Y*sin(a+d)) for d in (-.07,0,.07)],.43,rim,5)

def sewing():
    brass=paint('Oxidised brass','efa947',.29,.72,.2)
    red=paint('Vermilion silk','ed3320',.33,.02,.1,noise=54)
    light=paint('Glints on red','ff4820',.24,.06,.1,noise=52)
    carmine=paint('Burnt cinnabar','9a1511',.51,.04,0,noise=34)
    floss=paint('Thread','ffcd9e',.32,.08,.07,SOURCE/'floss.png',.76)
    wood=paint('Turned boxwood','ffc28c',.41,0,.18,ROOT/'godot/materials/wood_table_001_diff_1k.jpg',.27)
    honey=paint('Banded cherry','9a4f20',.35,0,.19,noise=28)
    dark=paint('Core','4a2516',.59)
    linen=paint('Flax paper','ffe3ae',.56,0,.06,noise=17)
    shell=paint('Nacre','fff5d7',.24,.16,.69,noise=4)
    jade=paint('Jade','08777a',.22,.21,.62,noise=9)
    amber=paint('Butterscotch','ed9330',.31,.11,.55,noise=24)
    axis=V((-.835,-.55,0)).normalized()
    side=axis.cross(Z)
    core=39.69*Z
    lathe('Axle',core,axis,[(8,-57),(11,-57),(11,57),(8,57),(8,-57)],dark)
    for sign in (-1,1):
        a=axis*sign
        # Dished end-grain, paired bevels and a recessed central hole.
        profile=[(7.8,41),(35.3,41),(38.,42.4),(39,44.7),(39,51.6),
               (38.2,54.3),(36,56),(34.9,56.4),(28,56.4),(25,55),(8.7,55),(7.8,54),(7.8,41)]
        obj=lathe("End grain",core,a,profile,wood,96)
        layer=obj.data.uv_layers.active
        for face in obj.data.polygons:
            for corner in face.loop_indices:
                v=obj.data.vertices[obj.data.loops[corner].vertex_index].co/M-core
                layer.data[corner].uv=(.46+(.35*v.dot(axis)+v.z)/102,.5+v.dot(side)/128)
        for height,radius,width,tint in [(46,38.98,.7,honey),(51.6,38.97,.52,brass),(56.45,32.5,.64,honey),
                  (56.48,30.3,.53,brass),(55.65,24.5,.83,honey),(56.,10.,1.6,brass)]:
            circle(core+a*height,radius,width,tint,a)
        lathe("Paper label",core,a,[(9,55),(24,55.1),(24,55.8),(9,55.8),(9,55)],linen)
        for radius in (12.5,22.):circle(core+a*55.82,radius,.48,carmine,a)
        for i in range(24):
            th=tau*i/24
            r=Z*cos(th)+side*sin(th)
            tube('Stamp',[core+a*55.94+r*15.35,core+a*55.94+r*(18.73 if i%2 else 19.64)],.71,honey,5)
    section=[(11,-40.9),(25,-40.9),(30,-40.47),(31.2,-39.3)]
    for j in range(51):
        h=(j-25)*1.5
        section.append((31.5+1.34*cos(h*.063)+.2*sin(h*.63)+rng.uniform(-.22,.22),h))
    section+=[(31,39.44),(30,40.4),(27,40.95),(11,40.95)]
    sleeve=lathe('Wound thread',core,axis,section,floss,88)
    for p in sleeve.data.uv_layers.active.data:
        u,v=p.uv
        p.uv=(.063+.53*v+.015*sin(u*32+v*12),u*2.4)
    # A few crossed outer wraps cast fine shadows along the body.
    for j in range(13):
        path=[]
        shift=rng.uniform(-31,31);slope=rng.uniform(-13,13)
        for i in range(51):
            a=i*tau/50
            h=shift+slope*.44*sin(a+.33*j)
            radius=31.97+1.34*cos(h*.063)+.17*sin(h*.63)
            path.append(core+axis*h+radius*(side*cos(a)+Z*sin(a)))
        tube('Overwind',path,.36 if j%4 else .49, [red,light,carmine,red][j%4],6)
    # Follow a tangent of the last winding to the tabletop, then curl.
    p=core-side*32.4+axis*6
    path=bez(p,p-Z*25+axis*2,(32,-56,1.5),(-19,-52,1.5),n=26)
    for b,c,d in [((-90,-46,1.5),(-116,-27,1.5),(-151,-48,1.5)),
              ((-196,-75,1.5),(-156,-106,1.5),(-121,-94,1.5)),
              ((-92,-84,1.5),(-65,-71,3),(-61,-91,1.5)),
              ((-56,-116,1.5),(-125,-136,1.5),(-109,-175,1.5))]:
        path+=bez(path[-1],b,c,d,n=23)[1:]
    tube('Unwinding silk',path,1.32,carmine,10)
    for segment in range(2):
        strand=[];s=segment*pi
        for a,b in zip(path,path[1:]):
            for c in range(5):
                t=a.lerp(b,c/5)
                s+=(b-a).length*.15
                strand.append(t+.68*(Z*cos(s)+(b-a).normalized().cross(Z)*sin(s)))
        tube('Twist',strand,.82,[light,red][segment],6)
    button((-71,48,0),20,.39,jade,brass)
    button((-108,11,0),16.2,.93,shell,honey)
    button((10,101,0),13.7,-.44,amber,brass,.085)


def still(name,scale,cx,cy,ratio,tilt):
    scene=bpy.context.scene
    cam=bpy.data.cameras.new("The tabletop")
    camera=bpy.data.objects.new("The tabletop",cam)
    scene.collection.objects.link(camera)
    scene.camera=camera
    cam.type='ORTHO'
    cam.ortho_scale=scale*M
    camera.rotation_euler=(0,tilt,0)
    projection=Matrix.Rotation(-tilt,3,'Y')
    camera.location=projection.transposed()@V((cx*M,cy*M,1.))
    scene.render.resolution_x=int(scale*ratio*(2 if draft else 4))
    scene.render.resolution_y=int(scale*(2 if draft else 4))
    scene.render.filepath=str(OUT/(name+'.png'))
    bpy.context.view_layer.update()
    bpy.ops.object.select_all(action='DESELECT')
    for part in parts:part.select_set(True)
    bpy.context.view_layer.objects.active=parts[0]
    bpy.ops.object.convert(target='MESH')
    bpy.ops.object.join()
    base=bpy.context.object
    base.name=name
    bpy.ops.object.transform_apply(location=True,rotation=True,scale=True)
    base.data.uv_layers.active_index=0
    base.data.uv_layers.active.active_render=True
    bpy.ops.file.pack_all()
    if not draft:
        bpy.ops.wm.save_as_mainfile(filepath=str(SOURCE/(name+'.blend')),compress=True)
    bpy.ops.render.render(write_still=True)
    # Project the orthographic UVs onto the actual surfaces. Keep height above
    # the desk, including the negative space beneath leaves and through holes.
    mesh=base.data
    mesh.materials.clear()
    while mesh.uv_layers:mesh.uv_layers.remove(mesh.uv_layers[0])
    uv=mesh.uv_layers.new()
    for v in mesh.vertices:
        z=v.co.z
        v.co=projection@v.co
        v.co.z=z
    for c in mesh.loops:
        vert=mesh.vertices[c.vertex_index].co
        uv.data[c.index].uv=(.5+(vert.x/M-cx)/(scale*ratio),.5+(vert.y/M-cy)/scale)
    mesh.update()
    bpy.ops.object.select_all(action='DESELECT')
    base.select_set(True)
    bpy.context.view_layer.objects.active=base
    if len(mesh.vertices)>27500:
        # Retain the silhouette and rounded rims without every individual fibre.
        mod=base.modifiers.new("Runtime density","DECIMATE")
        mod.ratio=22000/len(mesh.vertices)
        bpy.ops.object.modifier_apply(modifier=mod.name)
    print(name,'verts',len(mesh.vertices),'bounds',[(min(v.co[k] for v in mesh.vertices),max(v.co[k] for v in mesh.vertices)) for k in range(3)])
    bpy.ops.export_scene.gltf(filepath=str(LIVE/(name+'.glb')),use_selection=True,export_yup=False,export_materials='NONE',
        export_format='GLB',export_animations=False,export_normals=True,export_texcoords=True)

if 'spool' in sys.argv:
    setup()
    sewing()
    still('spool',320,-30,-26,1.,-.47)


def blossom():
    bark=paint("Branch","70411e",.7,noise=12)
    bud=paint("Petiole","799039",.53,noise=8)
    filament=paint("Pollen","ffb630",.56)
    ivory=paint("Corolla","fff8de",.47)
    rose=paint("Pink bracts","ffefe1",.43,tex=SOURCE/'bracts.png',relief=.35,scatter=.23)
    leaf=paint("Veined leaves","ebffdf",.38,tex=SOURCE/'bracts.png',relief=.35,scatter=.05)
    tex=next(n.image for n in leaf.node_tree.nodes if n.type=="TEX_IMAGE")
    pixels=np.empty(tex.size[0]*tex.size[1]*4,dtype=np.float32)
    tex.pixels.foreach_get(pixels)
    alpha=pixels.reshape((tex.size[1],tex.size[0],4))[:,:,3]
    # Use the cut edges of the botanical scans as the rib-to-margin widths.
    sections=[]
    for k in range(6):
        row,col=divmod(k,3)
        tile=alpha[(1-row)*512:(2-row)*512,col*512:(col+1)*512]
        ys=np.where((tile>.6).sum(axis=1)>6)[0]
        edges=[]
        for y in np.linspace(ys.min()+3,ys.max()-3,25):
            xx=np.where(tile[round(y)]>.56)[0]
            edges.append((int(xx[0])+2,int(xx[-1])-2,y))
        sections.append(edges)
    def blade(k,p,dir,normal,width,curl,veer):
        row,col=divmod(k,3)
        t=dir.normalized()
        side=t.cross(normal).normalized()
        up=side.cross(t).normalized()
        vs=[];fs=[];uv=[]
        spin=rng.uniform(.0,6.28)
        for j,(lo,hi,v) in enumerate(sections[k]):
            u=j/24
            r=sin(pi*u)
            mid=p+u*dir+r*(up*curl+side*veer)
            for i in range(11):
                s=(i-5)/5.
                a=mix(lo,hi,i/10)
                d=width*(a-256.)/206.
                h=width*(s*s*.116+abs(s)*.183)*r
                h+=d*(.27*sin(4.3*u+spin)+.095*s*s*sin(spin+17*u))
                h+=r*width*.039*cos(9.42*u+2*s+spin)
                vs.append(mid+side*d+up*h)
                uv.append(((col+(a+.5)/512)/3,(1-row+(v+.5)/512)/2))
                if i*j:
                    b=len(vs)-1
                    fs.append((b-12,b-11,b,b-1))
        surface('Bract' if k<3 else 'Leaf',vs,fs,rose if k<3 else leaf,uv)
    trunk=[(-150,183,5),(-98,133,7),(-62,98,9),(-31,49,7),(-21,21,8),
           (-10,-21,6),(-17,-68,8),(-31,-122,6),(-61,-157,4)]
    stem=[V(p) for p in trunk]
    tube('Old wood',stem,3.8,bark,10,1.02)
    def attach(branch,base):
        mid=V(base)
        joint=stem[branch]
        tube('Branch',bez(joint,joint*.8+mid*.2+X*2,joint*.17+mid*.83+Y*3,mid,n=7),1.53,bud,7,.86)
        return mid
    for i,(joint,tip,w) in enumerate([
        (1,(-13,157,6),24),(1,(-143,69,7),27),(2,(-98,24,8),27),
        (2,(30,119,14),21),(3,(53,74,8),24),(3,(-109,-4,9),26),
        (4,(49,6,9),20),(4,(-55,-40,16),23),(5,(-83,-64,8),20),
        (5,(49,-48,7),23),(6,(29,-125,5),23),(6,(-89,-114,8),25),
        (7,(-13,-184,7),18),(7,(-95,-151,6),17),(8,(-91,-181,5),12)]):
        d=V(tip)-stem[joint]
        base=attach(joint,stem[joint]+d*.16+Z*3)
        blade(3+[0,2,1,2,0,2,1][i%7],base,V(tip)-base,(Z+X*rng.uniform(-.45,.45)+Y*rng.uniform(-.3,.3)).normalized(),w,rng.uniform(4.3,8.1),rng.uniform(-6,6))
    def flower(j,center,radius,angle,slant,k):
        origin=attach(j,center)
        axis=V((*slant,1)).normalized()
        e=axis.cross(Y).normalized()
        a=axis.cross(e)
        for i in range(3):
            d=cos(angle+i*2.094)*e+sin(angle+i*2.094)*a
            edge=(d+axis*rng.uniform(.14,.91)).normalized()
            length=radius*rng.uniform(.85,1.16)
            blade([k,(k+1)%3,k][i],origin,edge*length,axis,length*rng.uniform(.446,.535),-length*.185,rng.uniform(-4.,4.))
            # The small white flowers rise out of the coloured bracts.
            base=origin+d*radius*.113+axis*radius*(.51+.09*sin(i*4.))
            tube('Throat',[origin,base],.83,filament,6,1.28)
            for l in range(5):
                out=e*cos(1.257*l)+a*sin(1.257*l)
                border=out.cross(axis)*1.4
                lathe('White petal',base+2.2*out,axis,[(.3,-.28),(1.65,.04),(1.52,.44),(.85,.83),(0,.91)],ivory,9)
            lathe('Anther',base,axis,[(.9,0),(1.05,1.),(.77,1.86),(.12,2.1)],filament,8)
    for params in [
        (1,(-87,122,23),25,1.4,(-.33,.22),1),(2,(-45,109,25),32,2.33,(.22,.55),0),
        (2,(-69,58,41),34,1.63,(-.7,-.24),2),(3,(5,69,26),37,.98,(.12,-.18),1),
        (4,(-21,23,34),28,3.98,(-.12,.41),0),(5,(22,-7,28),33,2.8,(.61,-.15),2),
        (5,(-33,-31,29),35,1.79,(.03,.02),1),(6,(1,-72,31),36,.34,(-.16,.13),0),
        (6,(-54,-82,34),21,3.09,(-.73,.05),2),(7,(-23,-113,28),23,.86,(-.62,-.4),1),
        (7,(-51,-141,32),19,1.03,(.43,-.25),0)]:
        flower(*params)
    # A detached curl on the desk catches the same light as the sprig.
    blade(1,V((26,-127,2.8)),V((17,-26,-2.4)),Z,12,1.2,2)
    blade(0,V((33,-135,6)),V((-1,-21,-5.6)),Z,9,-1.,1.6)
    blade(0,V((-50,-168,2)),V((-31,-14,-1.6)),Z,14,2,-3)

if 'bract' in sys.argv:
    setup()
    blossom()
    still('bract',448,-42,0,5/7,0)
