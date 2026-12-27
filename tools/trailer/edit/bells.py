import edit,film,cv2 as cv,numpy as np
from cut import *
lookup=dict(rise=('rise',3),cotton=('white',4),bridge=('join',1),breach=('whale',1),pan=('pan',5),shell=('curl',3),bowl=('bowl',4),listen=('rail',1),pod=('spout',1),swifts=('swifts',1))
def camera(s,n):
 r=n-s.start
 name,ss=lookup[s.name]
 folder='reshoot2' if name in ['bowl','rail'] else 'reshoot3' if name in ['spout','swifts'] else 'reshoot'
 first=int(s.pos(n)) if folder=='reshoot3' else ss*r+1
 frames=[cv.imread(f'{folder}/{name}_{first+i:04d}.jpg') for i in range(ss)]
 assert all(im is not None for im in frames),(s.name,r)
 im=frames[0] if ss==1 else cv.convertScaleAbs(sum(img.astype('uint16') for img in frames),alpha=1/ss)
 h,w=im.shape[:2]
 im,M=film.fit(im,edit.lens(s,r))
 return im,s.pos(n),M@np.diag([w/1600.,h/900.,1.])
film.frame_at=camera
for i,(a,b) in enumerate([(623,936),(1211,1472),(2103,2160),(2208,2255)]):
 film.export_video(f'bell{i}.mp4',a,b)
