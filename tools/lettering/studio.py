"""Blender source for the movable lettering. The default modelling unit is 0.25 mm."""
from pathlib import Path
from math import atan2,sin,cos,sqrt,pi,tau,acos,radians,exp
import sys, re, random
import bpy
from mathutils import Vector
import bmesh

ROOT=Path(__file__).resolve().parents[2]
EXPORT=ROOT/'site/hai'
ART=ROOT/'design/lettering'
MAPS=ROOT/'godot/materials'
EXPORT.mkdir(parents=True,exist_ok=True)
bpy.ops.wm.read_factory_settings(use_empty=True)
scene=bpy.context.scene
scene.unit_settings.system='METRIC'
scene.view_settings.view_transform='AgX'
scene.view_settings.look='AgX - Medium High Contrast'
scene.render.film_transparent=False
scene.render.engine='CYCLES'
scene.cycles.samples=28
scene.cycles.max_bounces=5
scene.cycles.use_denoising=True
scene.render.image_settings.file_format='PNG'
scene.render.resolution_percentage=100
scene.render.resolution_x=1300
scene.render.resolution_y=1440
scene.frame_start=1
scene.frame_end=150
scene.render.fps=30
bpy.context.preferences.filepaths.save_version=0
rng=random.Random(407)
U=.00025

def pt(x,y,h=0):
    return Vector(((x-580)*U,(720-y)*U,h*U))

def rgb(col):
    return [((int(col[i:i+2],16)/255+.055)/1.055)**2.4 for i in (0,2,4)]+[1]

def finish(name,col,rough=.32,metal=0.,coat=.23,tex=None):
    m=bpy.data.materials.new(name)
    if not m.node_tree:m.use_nodes=True
    shader=m.node_tree.nodes.get('Principled BSDF')
    def val(which,v):shader.inputs[which].default_value=v
    val('Base Color',rgb(col))
    val('Roughness',rough)
    val('Metallic',metal)
    val('Coat Weight',coat)
    val('Coat Roughness',.185)
    if tex:
        img=m.node_tree.nodes.new('ShaderNodeTexImage')
        img.location=(-390,210)
        img.image=bpy.data.images.load(str(tex),check_existing=True)
        m.node_tree.links.new(img.outputs['Color'],shader.inputs['Base Color'])
    return m

navy=finish('01 · Indigo lacquer','122047',.31,.13)
teal=finish('02 · Ocean turquoise','15998f',.26,.17)
lapis=finish('03 · Cobalt glaze','2457a2',.32,.06,.24,ART/'azure.png')
azur=finish('04 · Shallows','0795b4',.27,.12)
cyan=finish('05 · Turquoise glass','38c6c6',.253,.12,.3,ART/'turquoise.png')
lagoon=finish('06 · Reef','08749e',.3,.08,.24,ART/'azure.png')
deep=finish('07 · Ultramarine','004281',.24,.15,.27,ART/'azure.png')
gold=finish('08 · Antique brass','eba449',.27,.58,.36)
pearl=finish('09 · Mother of pearl','ffefca',.28,.08)
milk=finish('10 · Sea foam','fff6dd',.31,.05)
shine=finish('11 · Glints','fffbe2',.19)
iris=finish('12 · Glass','081231',.145,.12,.65)
red=finish('13 · Vermilion thread','d6472f',.54,0,.05)
silk=finish('14 · Sashiko','308a99',.56,0,.0)
flax=finish('15 · Linen','fff0ce',.76,0,.02,MAPS/'cotton_jersey_diff_1k.jpg')
honey=finish('16 · Beech','ca7330',.42,0,.08)
lightwood=finish('17 · Boxwood','efac5a',.37,0,.17)
silver=finish('18 · Spring','b8c4ce',.24,.75)
arctic=finish('19 · Opal','9fe9de',.27,.08)
enamel=finish('20 · Marine blue','1269aa',.27,.14)
blush=finish('21 · Warm shell','e9c89c',.43)
indigo=finish('22 · Whale blue','105590',.28,.084)

def group(key,where,owner=None):
    obj=bpy.data.objects.new(key,None)
    obj.empty_display_type='PLAIN_AXES'
    obj.empty_display_size=.012
    scene.collection.objects.link(obj)
    obj.parent=owner
    obj.location=pt(*where)-(owner['pivot'] and Vector(owner['pivot']) if owner else Vector())
    obj['pivot']=list(pt(*where))
    return obj

def parent_obj(obj,parent):
    scene.collection.objects.link(obj)
    if parent:
        obj.parent=parent
        obj.location=-Vector(parent['pivot'])
    return obj

def solid(name,pts,faces,material,parent=None,smooth=True,uv=None,flip=False):
    m=bpy.data.meshes.new(name)
    m.from_pydata(pts,[],[tuple(reversed(poly)) for poly in faces] if flip else faces)
    m.materials.append(material)
    m.update()
    if smooth:m.polygons.foreach_set('use_smooth',[True]*len(m.polygons))
    if uv:
        layer=m.uv_layers.new()
        layer.data.foreach_set('uv',[n for corner in m.loops for n in uv[corner.vertex_index]])
    return parent_obj(bpy.data.objects.new(name,m),parent)

def orb(name,x,y,h,rx,ry,rh,material,parent,angle=0,steps=20):
    verts=[]; faces=[]
    n=steps; m=max(7,n//2)
    for j in range(m+1):
        b=pi*(j/m-.5)
        for i in range(n):
            a=tau*i/n
            u=rx*cos(a)*cos(b); v=ry*sin(a)*cos(b)
            verts.append(pt(x+u*cos(angle)-v*sin(angle),y+u*sin(angle)+v*cos(angle),h+rh*sin(b)))
            if j:
                k=(j-1)*n+i
                l=(j-1)*n+(i+1)%n
                faces.append((k,k+n,l+n,l))
    return solid(name,verts,faces,material,parent)

def parse(path):
    numbers=re.findall(r'[-+]?(?:\d*\.)?\d+',path)
    nums=[float(x) for x in numbers]
    p=list(zip(nums[::2],nums[1::2]))
    assert (len(p)-1)%3==0 and len(p)>1,(len(p),path[:40])
    return p

def cut(name,paths,mat,parent,base,top,rim,offset=0.,res=16):
    # Extruded Bezier silhouettes with continuous rolled rims and open counters.
    if isinstance(paths,str):paths=[paths]
    c=bpy.data.curves.new(name,'CURVE')
    c.dimensions='2D'
    c.resolution_u=res
    c.fill_mode='BOTH'
    c.extrude=(top-base)*U/2.
    c.bevel_depth=rim*U
    c.bevel_resolution=5
    c.offset=offset*U
    for path in paths:
        data=parse(path)
        assert data[0]==data[-1]
        sp=c.splines.new('BEZIER')
        sp.bezier_points.add(len(data)//3-1)
        sp.use_cyclic_u=True
        for i,bp in enumerate(sp.bezier_points):
            x=3*i
            bp.co=pt(*data[x])
            bp.handle_left_type=bp.handle_right_type='FREE'
            bp.handle_left=pt(*data[x-1 if x else -2])
            bp.handle_right=pt(*data[x+1])
    c.materials.append(mat)
    obj=parent_obj(bpy.data.objects.new(name,c),parent)
    obj.location.z+=U*(base+top)/2
    return obj

def tube(name,points,r,material,parent,ring=False,fine=3,smooth=True):
    c=bpy.data.curves.new(name,'CURVE')
    c.dimensions='3D'
    c.resolution_u=6
    c.bevel_depth=r*U
    c.bevel_resolution=fine
    c.use_fill_caps=True
    sp=c.splines.new('BEZIER' if smooth else 'POLY')
    group_points=sp.bezier_points if smooth else sp.points
    group_points.add(len(points)-1)
    for bp,knot in zip(group_points,points):
        v=pt(*knot[:3])
        if smooth:
            bp.co=v
            bp.handle_left_type=bp.handle_right_type='AUTO'
        else:bp.co=(*v,1)
        if len(knot)>3:bp.radius=knot[3]
    sp.use_cyclic_u=ring
    c.materials.append(material)
    return parent_obj(bpy.data.objects.new(name,c),parent)

def bead(parent,x,y,h,r,mat=milk):
    orb('Foam pearl',x,y,h,r,r,r,mat,parent,steps=12)

def spark(parent,x,y,h,r):
    for angle in (0,pi/2):
        orb('Gold spark',x,y,h,r,r*.2,r*.25,pearl,parent,angle+.37,12)

def box(name,x,y,z,hx,hy,hz,mat,parent,radius):
    bpy.ops.mesh.primitive_cube_add(size=1,location=pt(x,y,z))
    o=bpy.context.object;o.name=name
    o.dimensions=(hx*U,hy*U,hz*U)
    bpy.ops.object.transform_apply(location=False,rotation=False,scale=True)
    o.parent=parent
    o.location-=Vector(parent['pivot'])
    o.data.materials.append(mat)
    bev=o.modifiers.new('Soft bevel','BEVEL');bev.width=radius*U;bev.segments=5
    o.modifiers.new('Planed faces','WEIGHTED_NORMAL')
    return o
def light(name,p,energy,diameter,color):
    d=bpy.data.lights.new(name,'AREA')
    d.energy=energy;d.shape='DISK';d.size=diameter
    d.color=rgb(color)[:3]
    o=bpy.data.objects.new(name,d)
    scene.collection.objects.link(o)
    o.location=p
    o.rotation_euler=(Vector((0,0,.02))-o.location).to_track_quat('-Z','Y').to_euler()
def deliver(name,out,customize=None,where=(.115,-.084,1.4)):
    out=Path(out)
    out.mkdir(exist_ok=True,parents=True)
    # Convert moulds without flattening any of the movable assemblies.
    bpy.ops.object.select_all(action='DESELECT')
    for ob in list(scene.objects):
        if ob.type in {'CURVE','MESH'}:ob.select_set(True)
    bpy.context.view_layer.objects.active=bpy.context.selected_objects[0]
    bpy.ops.object.convert(target='MESH')
    groups={}
    for ob in list(scene.objects):
        if ob.type!='MESH':continue
        m=ob.data
        if len(ob.material_slots)==1 and ob.material_slots[0].material in (cyan,lapis,deep,lagoon):
            layer=m.uv_layers.active if m.uv_layers else m.uv_layers.new()
            layer.data.foreach_set('uv',[v for corner in m.loops for v in (
                .5+m.vertices[corner.vertex_index].co.x/(U*1240),.5+m.vertices[corner.vertex_index].co.y/(U*1420))])
        if customize:customize(ob)
        groups.setdefault(ob.parent,[]).append(ob)
    for owner,parts in groups.items():
        bpy.ops.object.select_all(action='DESELECT')
        for ob in parts:ob.select_set(True)
        a=parts[0]
        bpy.context.view_layer.objects.active=a
        if len(parts)>1:bpy.ops.object.join()
        a.name=owner.name+'-surface'
        a.data.name=a.name
        a.data.transform(a.matrix_basis)
        a.matrix_basis.identity()
        a.data.update()
    for ob in list(scene.objects):
        if 'pivot' in ob:del ob['pivot']
    bpy.context.view_layer.update()
    print('Meshes',[(o.name,len(o.data.polygons)) for o in scene.objects if o.type=='MESH'])
    bpy.ops.export_scene.gltf(filepath=str(EXPORT/(name.lower()+'.glb')),export_format='GLB',export_yup=False,
         export_image_format='JPEG',export_jpeg_quality=95,export_animations=False,export_cameras=False,
         export_tangents=False,export_lights=False,export_apply=True,export_extras=False)

    world=scene.world=bpy.data.worlds.new('Shore light')
    world.color=(.36,.4,.48)
    light('Window',(-.32,.53,.54),7.5,.34,'fff0de')
    light('Skylight',(.40,.21,.28),3.7,.38,'b6e3ff')
    light('Morning',(.05,-.4,.26),1.6,.23,'ffdab7')
    light('Silk',(-.42,.11,.16),3.1,.28,'fffce8')
    cam=bpy.data.cameras.new('Camera')
    cam.type='ORTHO';cam.ortho_scale=.415
    camera=bpy.data.objects.new('Camera',cam)
    scene.collection.objects.link(camera)
    scene.camera=camera
    def position(where):
        camera.location=where
        x,y,z=where;z-=.009
        camera.rotation_euler=(-atan2(y,sqrt(x*x+z*z)),atan2(x,z),0)
    position(where)
    floor=finish('Warm porcelain','fff4d9',.82)
    bpy.ops.mesh.primitive_plane_add(size=3,location=(0,0,-.0155))
    plane=bpy.context.object;plane.name='Studio';plane.data.materials.append(floor)
    scene.render.film_transparent=False
    bpy.ops.object.select_all(action='DESELECT')
    bpy.ops.file.pack_all()
    bpy.ops.wm.save_as_mainfile(filepath=str(ART/(name+'.blend')),compress=True)
    if 'skip' not in sys.argv:
        scene.render.resolution_percentage=64 if 'draft' in sys.argv else 100
        scene.cycles.samples=6 if 'draft' in sys.argv else 18
        scene.render.filepath=str(out/(name.lower()+'.png'))
        bpy.ops.render.render(write_still=True)
