"""Generate the cover mesh from the six packed Blender assemblies.
Background and foreground parts have their own orthographic light maps.
Run in Blender with --background --factory-startup --python-exit-code 1.
"""
import struct
import sys
from pathlib import Path
import bpy, bmesh
import numpy as np

sys.path.insert(0,str(Path(__file__).resolve().parent))
from assemble import ROOT, UNIT, meshes, PIVOTS

mesh_path=ROOT/'godot/ui/title/summer.meshdata'
for i,track,node in meshes:
    # Keep the rolled edges of the broad strokes. Tiny stitches and pearls
    # have their relief and colour baked in the two Cycles passes.
    bm=bmesh.new()
    bm.from_mesh(node.data)
    bmesh.ops.remove_doubles(bm,verts=list(bm.verts),dist=UNIT*.05)
    tiny=[]
    for v in bm.verts:
        if v.tag:continue
        v.tag=True
        component=[v]
        for current in component:
            for e in current.link_edges:
                other=e.other_vert(current)
                if not other.tag:
                    other.tag=True
                    component.append(other)
        x,y,z=(max(axis)-min(axis) for axis in zip(*(u.co[:] for u in component)))
        if min(x*y,x*z+y*z)<UNIT*UNIT*75 or max(x,y)<UNIT*13:
            tiny.extend(component)
    if len(tiny)<len(bm.verts):
        bmesh.ops.delete(bm,geom=tiny,context='VERTS')
    bm.normal_update()
    bm.to_mesh(node.data)
    bm.free()
    faces=sum(len(p.vertices)-2 for p in node.data.polygons)
    modifier=node.modifiers.new('Cover','DECIMATE')
    modifier.ratio=min(.8,max(.084,930/max(1,faces)))
    modifier.use_collapse_triangulate=True
graph=bpy.context.evaluated_depsgraph_get()
fields=[[] for _ in range(5)]
count=0
for i,track,node in meshes:
    reduced=node.evaluated_get(graph)
    mesh=reduced.data
    vcount=len(mesh.vertices)
    mesh.calc_loop_triangles()
    positions=np.empty(vcount*3,dtype=np.float32)
    normals=np.empty_like(positions)
    mesh.vertices.foreach_get('co',positions)
    mesh.vertices.foreach_get('normal',normals)
    basis=np.array(reduced.matrix_world)
    xyz=(positions.reshape(-1,3)@basis[:3,:3].T+basis[:3,3])/UNIT
    normals=normals.reshape(-1,3)@np.linalg.inv(basis[:3,:3])
    normals/=np.maximum(np.linalg.norm(normals,axis=1,keepdims=True),1e-8)
    uv=xyz[:,:2]/[2500.,-660.]+.5
    xyz[:,0]-=PIVOTS[i]
    xyz[:,2]-=18
    index=np.zeros(len(mesh.loop_triangles)*3,dtype=np.int32)
    mesh.loop_triangles.foreach_get('vertices',index)
    for chunks,arr in zip(fields,[xyz,normals,uv,np.full(vcount,i+10*track),index+count]):
        chunks.append(arr)
    count+=vcount
indices=sum(len(x) for x in fields[-1])
print('Title mesh:',count,'vertices,',indices//3,'triangles')
with mesh_path.open('wb') as out:
    out.write(struct.pack('<II',count,indices))
    for k,chunks in enumerate(fields):
        out.write(np.concatenate(chunks).astype('<u4' if k==4 else '<f4').tobytes())
