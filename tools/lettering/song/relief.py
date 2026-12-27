"""Blender construction helpers for layered enamel and stuffed panels."""
from pathlib import Path
import sys
import numpy as np
from mathutils.bvhtree import BVHTree
import bmesh
sys.path.insert(0,str(Path(__file__).resolve().parents[1]))
import studio as st
OUT=st.ROOT/'.local/song_lou'
X=636
Y=740
S=.976


def pos(x,y,z=0):
    return (580+(x-X)*S,720+(y-Y),z)


def at(*p):
    return st.pt(*pos(*p))


def pivot(key,x,y,z,parent):
    return st.group(key,pos(x,y,z),parent)


def orb(key,mat,owner,x,y,z,rx,ry,rz,ang=0,n=16):
    return st.orb(key,*pos(x,y,z),rx*S,ry,rz,mat,owner,ang,n)


def line(key,mat,owner,r,knots,ring=False,smooth=True,fine=1):
    points=[(*pos(*k[:3]),*k[3:]) for k in knots]
    return st.tube(key,points,r,mat,owner,ring=ring,smooth=smooth,fine=fine)


def surface(key,mat,owner,points,faces,uv=None):
    o=st.solid(key,[at(*p) for p in points],faces,mat,owner,uv=uv)
    bm=bmesh.new()
    bm.from_mesh(o.data)
    bmesh.ops.recalc_face_normals(bm,faces=list(bm.faces))
    bm.to_mesh(o.data)
    bm.free()
    return o


def join_rings(n,rings,closed=False,caps=True):
    faces=[]
    for j in range(rings if closed else rings-1):
        a=j*n
        b=((j+1)%rings)*n
        for i in range(n):
            k=(i+1)%n
            faces.append((a+i,a+k,b+k,b+i))
    if not closed and caps:
        faces.extend([tuple(reversed(range(n))),tuple(range((rings-1)*n,rings*n))])
    return faces


def outward(path):
    # OpenCV's exterior loops run counter-clockwise in drawing coordinates.
    direction=np.roll(path,-1,axis=0)-np.roll(path,1,axis=0)
    direction/=np.linalg.norm(direction,axis=1)[:,None]
    return np.column_stack((-direction[:,1],direction[:,0]))


class Panel:
    def __init__(self,key,group,material,uv,offset=0,back=-54,trim=1,bulge=1):
        a=np.load(OUT/(key+'.npz'))
        self.group=group
        self.offset=offset
        lip=a['plate']
        normal=outward(lip)
        base=[]
        rings=[(18,back),(10,back+1),(4,back+5),(1,back+10),(0,back+17),
               (0,offset+4),(1,offset+11),(5,offset+18),(11,offset+22),(18,offset+23)]
        for distance,z in rings:
            base.extend([(x,y,z) for x,y in lip-normal*distance*trim])
        body=surface(key+' · lacquer',st.navy,group,base,join_rings(len(lip),len(rings)))
        # Flat closing faces and rolled edges have separate normals.
        for poly in body.data.polygons:
            if len(poly.vertices)>4:poly.use_smooth=False
        self.p=a['top']
        self.p[:,2]=(self.p[:,2]-22)*bulge+22+offset
        self.seam=a['seam']
        n=int(a['rim'])
        self.edge=self.p[:n,:2]
        v=len(self.p)
        points=self.p.tolist()+[(x,y,offset+9.) for x,y,z in self.p[:n]]
        faces=a['triangles'].tolist()
        faces.extend([(i,(i+1)%n,(i+1)%n+v,i+v) for i in range(n)])
        faces.append(tuple(range(v,v+n)))
        coords=np.vstack((a['uv'],a['uv'][:n]))
        top=surface(key+' · crown',material,group,points,faces,[uv(x,y) for x,y in coords])
        for poly in top.data.polygons:
            if len(poly.vertices)>4:poly.use_smooth=False
        self.skin=BVHTree.FromPolygons(self.p.tolist(),a['triangles'].tolist(),all_triangles=True)
    def z(self,x,y):
        hit=self.skin.ray_cast((x,y,400.),(0.,0.,-1.))[0]
        return hit.z if hit else self.offset+22
    def pearl(self,mat,x,y,r):
        orb('Firefly',mat,self.group,x,y,self.z(x,y),r,r,.81*r,n=10)
    def streak(self,mat,r,points):
        line('Reflected light',mat,self.group,r,
             [(x,y,self.z(x,y)+.6,w) for x,y,w in points])


def prepare_uv(ob):
    # Each first mesh keeps an active UV layer when Blender joins the group.
    layers=ob.data.uv_layers
    uv=layers.active if len(layers) else layers.new()
    uv.active_render=True
