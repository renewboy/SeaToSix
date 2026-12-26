"""Build the joint-ready game mesh in Blender without collapsing Tripo part borders."""
from pathlib import Path
import sys
import bpy
import bmesh

source, destination = map(Path, sys.argv[sys.argv.index('--') + 1:])
bpy.ops.wm.read_factory_settings(use_empty=True)
bpy.ops.import_scene.gltf(filepath=str(source),merge_vertices=False,import_shading="NORMALS")
bpy.ops.object.select_all(action="DESELECT")
for o in bpy.context.scene.objects:
    if o.type != 'MESH':
        continue
    i = int(o.name.split('_')[-1]) if o.name.startswith('tripo_part_') else 0
    n = len(o.data.polygons)
    # The eyelids, cheeks, nose and lips are the control surface for the facial rig.
    if source.stem == "Grandmother":
        # Each complete arm, from the cuff through every fingertip, is one
        # connected part. Dedicate the highest density to hands and face.
        ratio = .43 if i == 0 else .68 if i in (4,5) else .11 if i in (2,3,8,10,12,13) else .28 if i in (1,6,7,9) else .95
    else:
        ratio = .40 if n > 25000 else .67
    if n < 4500 or ratio >= 1:
        continue
    bpy.context.view_layer.objects.active = o
    o.select_set(True)
    # Import duplicates vertices at UV islands. Weld those before protecting
    # the silhouettes. Blender keeps the UV data at the loop level.
    bm = bmesh.new()
    bm.from_mesh(o.data)
    bmesh.ops.remove_doubles(bm, verts=list(bm.verts), dist=0.000001)
    bm.to_mesh(o.data)
    bm.free()
    locked = o.vertex_groups.new(name="part_boundaries")
    bm = bmesh.new()
    bm.from_mesh(o.data)
    locked.add([v.index for v in bm.verts if v.is_boundary], 1., 'REPLACE')
    bm.free()
    mod = o.modifiers.new(name="Web",type="DECIMATE")
    mod.ratio = ratio
    mod.use_collapse_triangulate = True
    mod.vertex_group = locked.name
    mod.invert_vertex_group = True
    mod.vertex_group_factor = 100.
    bpy.ops.object.modifier_apply(modifier=mod.name)
    o.vertex_groups.clear()
    for face in o.data.polygons:
        face.use_smooth = True
    o.select_set(False)
    print("Detail:", o.name, n, len(o.data.polygons))
bpy.ops.export_scene.gltf(filepath=str(destination), export_format="GLB",
    export_image_format="JPEG",export_jpeg_quality=94,export_tangents=False,
    export_normals=True,export_materials="EXPORT",export_animations=False)
