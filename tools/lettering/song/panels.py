"""Shape the curved faces and rolled borders for 送 and 楼 in drawing coordinates.

The mould follows an offset of the artwork, so its lip stays round and a
constant width even where several arms of a stroke meet. Output is a set
of control rings and a triangulated, softly crowned face for each piece.
"""
from pathlib import Path
import re
import cv2
import numpy as np
from scipy.ndimage import gaussian_filter1d
from scipy.spatial import Delaunay

OUT=Path(__file__).resolve().parents[3]/'.local/song_lou'
OUT.mkdir(parents=True,exist_ok=True)


def trace(path):
    coords=np.array([float(n) for n in re.findall(r'-?[0-9.]+',path)]).reshape(-1,2)
    assert (len(coords)-1)%3==0 and np.array_equal(coords[0],coords[-1]),path
    t=np.linspace(0.,1.,75,endpoint=False)[:,None]
    weights=np.hstack(((1-t)**3,3*(1-t)**2*t,3*(1-t)*t*t,t**3))
    return np.vstack([weights@coords[i:i+4] for i in range(0,len(coords)-1,3)])


def even(p,gap):
    p=np.vstack((p,p[0]))
    offsets=np.cumsum(np.r_[0,np.linalg.norm(np.diff(p,axis=0),axis=1)])
    n=max(8,round(offsets[-1]/gap))
    d=np.linspace(0,offsets[-1],n,endpoint=False)
    return np.column_stack([np.interp(d,offsets,q) for q in p.T])


def shape(path,quilt=False,rim=31,spacing=10):
    curve=trace(path)
    origin=(curve.min(axis=0)-62).astype(int)
    mask=np.zeros(tuple(2*((curve.max(axis=0)-origin).astype(int)[::-1]+62)),np.uint8)
    cv2.fillPoly(mask,[np.rint((curve-origin)*2).astype(np.int32)],1)
    def dist(m):
        return cv2.distanceTransform(m,cv2.DIST_L2,5)
    inside=dist(mask)
    field=cv2.GaussianBlur(inside-dist(1-mask),(0,0),5.2)*.5
    def sample(f,points):
        return cv2.remap(f,((points-origin)*2).astype(np.float32).reshape(-1,1,2),None,
                         cv2.INTER_LINEAR).reshape(-1)
    def rings(depth,gap):
        c,_=cv2.findContours((field>=depth).astype(np.uint8),cv2.RETR_EXTERNAL,cv2.CHAIN_APPROX_NONE)
        for v in c:
            if abs(cv2.contourArea(v))<32:continue
            p=even(v[:,0,:]*.5+origin,1.)
            a=gaussian_filter1d(p,sigma=5 if depth<0 else 2.8,axis=0,mode='wrap')
            yield even(a,gap)
    lip=next(rings(-rim,9.4))
    edge=next(rings(0.,7.2))
    grid=np.mgrid[0:mask.shape[1]*.5:spacing,0:mask.shape[0]*.5:spacing*.866]
    grid[0,:,::2]+=spacing*.5
    pts=grid.reshape(2,-1).T+origin
    pts=pts[sample(field,pts)>22+spacing*.6]
    p=np.vstack([edge,*rings(3.4,7.7),*rings(11.,8.4),*rings(21.,9.6),pts])
    f=Delaunay(p).simplices
    border=(f<len(edge)).all(axis=1)
    # Discard slivers outside concave bends, including triangles whose
    # centroid lies within a fraction of a pixel of the contour.
    f=f[~border | (sample(field,p[f].mean(axis=1))>1.2)]
    # Constrain the boundary to a single closed ring.
    edges=np.sort(np.vstack((f[:,[0,1]],f[:,[1,2]],f[:,[2,0]])),axis=1)
    e,count=np.unique(edges,return_counts=True,axis=0)
    assert len(e[count==1])==len(edge) and np.max(e[count==1])<len(edge),(len(e[count==1]),len(edge),np.max(e[count==1]))
    # Depth is measured into the cushion, with no ridge down the centre.
    d=np.maximum(sample(field,p)-.2,0)
    d[:len(edge)]=0.
    h=22+39*np.sqrt(1-np.exp(-d/14.))
    h+=np.minimum(6.,.08*d)
    seam=np.empty((0,2))
    if quilt:
        seam=next(rings(27,4))
        # The same quilting folds are painted into the cotton texture.
        x,y=p.T
        relief=filling(x,y)
        h+=(relief-.4)*10*np.minimum(1,d/19)-4*np.exp(-((d-27)/6.)**2)
    # Unroll the edge of the colour layer so a dot, or one weft thread,
    # keeps its size when it runs around a nearly vertical bevel.
    grad=np.column_stack([sample(cv2.Sobel(field,cv2.CV_32F,*axis,scale=.25),p)
                          for axis in ((1,0),(0,1))])
    margin=np.interp(d,[0,3.4,11,21],[17,6.5,2.,0])
    uv=p-grad*margin[:,None]
    return dict(plate=lip,rim=len(edge),top=np.c_[p,h],triangles=f,seam=seam,uv=uv)


def filling(x,y):
    u=(x+4*np.sin(y/192)+y)*np.pi/111
    v=(x-y-6*np.sin(x/139))*np.pi/111
    return np.abs(np.sin(u)*np.sin(v))**.72


def mould(shapes,**kwargs):
    for key,path in shapes.items():
        np.savez(OUT/(key+'.npz'),**shape(path,**kwargs))
