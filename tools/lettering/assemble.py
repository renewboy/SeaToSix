"""Load the six Blender assemblies in their own coordinate systems.
Use Cycles for the title lettering, its separated colour passes and the end shot.
"""
from pathlib import Path
import json
import sys
from math import sin,cos,pi,exp
from mathutils import Vector
import bpy

ROOT=Path(__file__).resolve().parents[2]
ART=ROOT/'design/lettering'
CACHE=ROOT/'.local/letterpress'
CACHE.mkdir(exist_ok=True,parents=True)
NAMES=['Ba','Hai','Song','Shang','Liu','Lou']
PIVOTS=[-1007,-605,-200,189,562,979]
UNIT=1./1320
# Moving parts in the front light pass. Track 0 holds the fixed strokes.
TRACKS=[
    dict(Awning=1,Tabby=2,Palm=3),
    dict(Whale=1,Eye=1,Flipper=1,Fluke=2,Kerchief=3,Peg=1,**{'Spray-1':4,'Spray-2':5,'Spray-3':6}),
    dict(Boat=1,Mainsail=1,Foresail=1,Sunset=2,China=3),
    dict(Lamp=1,Nautilus=2),
    dict(West=1,East=2,Sun=3),
    dict(Needlefish=1,NeedlefishTail=1,Silverfish=2,SilverfishTail=2,LittleRed=3,LittleRedTail=3,Bobbin=4,RedThread=4)
]
bpy.ops.wm.read_factory_settings(use_empty=True)
scene=bpy.context.scene
scene.view_settings.view_transform='AgX'
scene.view_settings.look='AgX - Medium High Contrast'
scene.render.engine='CYCLES'
scene.cycles.samples=18
scene.cycles.max_bounces=5
scene.cycles.use_denoising=True
scene.render.film_transparent=True
scene.render.resolution_percentage=100
scene.render.image_settings.file_format='PNG'
scene.render.image_settings.color_mode='RGBA'
scene.render.image_settings.compression=20
scene.render.resolution_x=3500
scene.render.resolution_y=924
scene.render.fps=30
scene.render.use_persistent_data=True
if 'metal' in sys.argv:
    cycles=bpy.context.preferences.addons['cycles'].preferences
    cycles.compute_device_type='METAL'
    cycles.refresh_devices()
    for device in cycles.devices:device.use=device.type=='METAL'
    scene.cycles.device='GPU'
objects=[]
meshes=[]
for i,name in enumerate(NAMES):
    with bpy.data.libraries.load(str(ART/(name+'.blend'))) as (src,dst):
        names=list(src.objects)
        dst.objects=names[:]
    parts={k:o for k,o in zip(names,dst.objects) if o is not None and (o.parent or k==name)}
    objects.append(parts)
    for key,obj in parts.items():
        obj.name=name+'.'+key
        scene.collection.objects.link(obj)
    for key,obj in parts.items():
        if obj.type=='MESH':
            track=TRACKS[i].get(obj.parent.name[len(name)+1:],0)
            meshes.append((i,track,obj))
    parts[name].location.x+=PIVOTS[i]*UNIT

bpy.context.view_layer.update()
world=scene.world=bpy.data.worlds.new('Harbour')
world.color=(.42,.47,.56)
def area(name,p,energy,r,col,target=(0,0,.02)):
    d=bpy.data.lights.new(name,'AREA')
    d.energy=energy;d.shape='DISK';d.size=r
    d.color=col
    o=bpy.data.objects.new(name,d)
    scene.collection.objects.link(o)
    o.location=p
    o.rotation_euler=(Vector(target)-o.location).to_track_quat('-Z','Y').to_euler()
area('Window',(-1.34,1.92,2.12),110,1.15,(1,.86,.71))
area('Sky',(1.52,1.18,1.22),50,1.45,(.46,.79,1))
area('Glow',(.08,-1.7,1.1),26,1.12,(1,.71,.51))
area('White silk',(-1.91,.5,.9),31,1.18,(1,.97,.85))
cam=bpy.data.cameras.new('Title camera')
cam.type='ORTHO';cam.ortho_scale=2500*UNIT
camera=bpy.data.objects.new('Title camera',cam)
scene.collection.objects.link(camera)
scene.camera=camera;camera.location=(0,0,1.9)
def draw(dest):
    scene.render.filepath=str(dest)
    bpy.ops.render.render(write_still=True)

if 'passes' in sys.argv:
    for layer,path in enumerate(('letters','ornaments')):
        for i,track,o in meshes:
            o.hide_render=bool(track) and layer==0
            o.visible_camera=(track!=0)==bool(layer)
        draw(CACHE/(path+'.png'))
elif 'proof' in sys.argv:
    draw(CACHE/'beauty.png')

if 'film' in sys.argv:
    sys.path.insert(0,str(Path(__file__).parent))
    import tide
    proof='draft' in sys.argv
    folder=CACHE/('poses' if proof else 'frames')
    folder.mkdir(exist_ok=True)
    home={o:o.matrix_basis.copy() for group in objects for o in group.values() if o.type=='EMPTY'}
    scene.render.resolution_x=1920
    scene.render.resolution_y=1080
    scene.render.resolution_percentage=65 if proof else 100
    scene.cycles.samples=4 if proof else 9
    scene.cycles.max_bounces=4
    scene.cycles.seed=17
    tide.setup(cam.ortho_scale/1920)
    frames=[72,103,39,90,113,131,155,10,20,49,58,82,220,268] if proof else range(tide.FRAMES)
    # Keep the camera and part transforms with the Cycles plates. The final
    # colour pass uses this same pose to depth-test the porcelain and the sails.
    poses={}
    for frame in frames:
        path=folder/('%04d.png'%frame)
        for o,m in home.items():o.matrix_basis=m
        tide.step(frame,objects,NAMES)
        poses[path.name]={key:[list(col[:3]) for col in obj.matrix_basis.col]
                          for key,obj in objects[NAMES.index('Song')].items() if obj.type=='EMPTY'}
        if 'poses-only' in sys.argv or ('resume' in sys.argv and path.exists()):continue
        draw(path)
    (folder/'song.json').write_text(json.dumps(dict(width=cam.ortho_scale,unit=UNIT,frames=poses)))
