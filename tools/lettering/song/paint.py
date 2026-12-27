"""Generate the enamel, silk and hand-painted underglaze for 送.

Run with the system Python (NumPy, SciPy, OpenCV, Pillow) before Blender.
"""
from panels import mould, OUT
from PIL import Image
from scipy.interpolate import CubicSpline
import cv2
import numpy as np

forms={
'Flare':"""175 296 C188 239 239 187 299 194 C347 197 392 256 424 310
C462 373 415 444 358 462 C313 479 282 452 241 416
C189 371 159 355 175 296""",
'Path':"""96 1183 C92 1090 208 1065 240 1000 C269 941 169 961 194 890
C220 822 275 781 276 706 C253 690 212 741 172 725
C123 708 122 586 151 539 C175 498 235 529 295 523
C360 521 398 502 432 542 C484 602 413 703 373 773
C330 850 376 837 401 891 C451 995 298 1100 226 1178
C180 1217 95 1281 96 1183""",
'Harbor':"""530 213 C569 150 665 105 709 148
C745 181 712 337 772 351 C819 360 847 249 871 170
C892 98 958 104 1027 130 C1124 167 1119 213 1054 275
C1029 299 954 337 956 347 C962 361 1038 333 1086 337
C1157 343 1155 459 1096 477 C1057 491 956 485 912 491
C900 505 888 579 894 583 C943 578 1043 554 1105 560
C1199 567 1210 760 1090 753 C1012 749 942 738 905 743
C917 849 1047 952 1122 1025 C1228 1131 996 1241 677 1181
C521 1149 363 1011 453 948 C520 900 588 883 665 748
C628 750 571 764 534 769 C437 780 457 592 526 595
C593 597 654 601 691 597 C698 595 710 513 705 511
C670 504 587 524 550 523 C476 532 471 382 556 375
C610 370 664 378 663 368 C644 346 481 295 530 213""",
'China':"""97 1205 C303 969 526 1084 738 1127
C870 1155 1037 1152 1138 1048 C1183 1019 1149 1149 1093 1228
C1032 1316 944 1350 784 1364 C566 1383 439 1288 328 1271
C249 1259 209 1313 160 1291 C126 1275 80 1228 97 1205"""
}

rng=np.random.default_rng(1831)

def noise(x,w,h):
    p=rng.standard_normal((h,w)).astype('f')
    return cv2.resize(p,x.shape[::-1],interpolation=cv2.INTER_CUBIC)


def tint(a,b,f):
    a,b=np.array(a,dtype='f'),np.array(b,dtype='f')
    return a+(b-a)*np.clip(f,0,1)[...,None]


def write(name,arr):
    Image.fromarray(np.clip(arr,0,255).astype('uint8')).save(OUT/(name+'.jpg'),quality=94,subsampling=0)


def enamel():
    y,x=np.mgrid[:1440,:1280].astype('f')
    grain=(4.5*noise(x,35,41)+2.5*noise(x,91,143)+5*noise(x,287,546)+
           3*noise(x,728,711)+4*noise(x,1052,1260))
    value=(.45+.18*np.sin(.005*x-.006*y)+.11*np.cos(.014*x+.005*y)
           -.15*np.sin(.013*y+.007*x)+grain*.013)
    sky=tint([241,115,2],[255,208,14],value)
    # Two crossing sets of stamped brush marks progressively thin out toward the sun.
    u=x+.067*y+5*np.sin(.022*y)+.12*grain
    v=y-.067*x+4*np.sin(.032*x)+.09*grain
    d=np.hypot(x-798,y-461)
    size=np.clip((d-141)/259,.0,1)*8+2.8+2*np.sin(.014*x-.03*y)+grain*.15
    dash=np.hypot((u+v)%67-33.5,(u-v)%67-33.5)/1.4
    amount=np.clip((size+1-dash)*.73,0,1)*np.clip(.92+.01*grain,0,1)
    sky=tint(sky,np.array([207,55,0],dtype='f')+grain[...,None],amount)
    sky+=np.clip(1.8-np.minimum(abs((u+v)%67),abs((u-v)%67)),0,1)[...,None]*[4,15,13]
    dx=x-807;dy=y-737
    radius=np.hypot(dx,dy)
    sky=tint(sky,[255,203,28],(280-radius)/157)
    # Distant clouds and island silhouettes in the warm reflection.
    paint=noise(x,23,154)*4+noise(x,45,379)*4+noise(x,97,499)*2.2
    h=y+paint
    water=tint([252,130,8],[247,88,17],(h-756)/136)
    water=tint(water,[250,172,72],(h-884)/86)
    water=tint(water,[55,91,147],(h-945+14*np.sin(x*.009))/54)
    water=tint(water,[10,70,112],(h-977)/43)
    water=tint(water,[11,136,156],(h-1010)/99)
    spark=noise(x,17,234)+noise(x,32,416)*.59+noise(x,52,805)*.32
    mirror=np.exp(-((dx+(h-745)*.52)/143)**2)
    water=tint(water,[255,166,28],np.maximum(.0,spark+.27)*np.clip((1090-h)/120,0,1)*(.62+.67*mirror))
    water=tint(water,[255,240,152],np.maximum(.0,spark-.06)*mirror*1.5)
    sky=tint(sky,water,np.minimum((x-429)/102,(y-750)/113))
    write('amber',sky+grain[...,None]*.83)
    sun=tint([246,63,6],[255,141,8],(y[:256,:256]-11+paint[:256,:256]*.65)/131)
    sun=tint(sun,[255,222,80],(y[:256,:256]-136+paint[:256,:256]*.42)/12)
    write('sun',sun+grain[:256,:256,None]*.76)
    yy,xx=np.mgrid[:512,:512].astype('f')
    warp=(4*np.sin(xx*.69+yy*.036)+3*np.sin(yy*.72+xx*.012)+noise(xx,277,312)*3)
    canvas=tint([255,242,204],[255,211,164],.39+.19*noise(xx,18,21))
    canvas=tint(canvas,[221,37,22],np.minimum((yy-161)/2,(337-yy)/2))
    write('pennant',canvas+warp[...,None]+noise(xx,37,64)[...,None]*4)
    write('foresail',np.array([253,228,183])+warp[...,None]+noise(xx,36,45)[...,None]*5)


def porcelain():
    # Every leaf is brushed from its foot to a tip. Local light and dark
    # washes run along the vein before firing under clear glaze.
    y,x=np.mgrid[:672,:1880].astype('f')
    x=x/1.7+70
    y=y/1.7+1001
    wash=4*noise(x,64,24)+3.4*noise(x,218,143)+3.3*noise(x,963,289)
    img=np.array([255.,236.,209.],dtype='f')+wash[...,None]
    def brush(points,r,col):
        p=np.rint((np.asarray(points)-(70,1001))*1.7).astype('int32')
        if len(p)>2:
            t=np.arange(len(p))
            p=CubicSpline(t,p,bc_type='natural')(np.linspace(0,t[-1],81)).astype('int32')
        cv2.polylines(img,[p],False,col,max(1,round(1.7*r)),cv2.LINE_AA)
    def blade(x0,y0,angle,le,w,petal=False,layer=0):
        ang=np.deg2rad(angle);u,v=np.cos(ang),np.sin(ang)
        d=int((le+w)*1.78)
        i,j=np.rint((np.array([x0,y0])-(70,1001))*1.7).astype('i')
        rect=np.s_[max(0,j-d):j+d,max(0,i-d):i+d]
        dx,dy=x[rect]-x0,y[rect]-y0
        a=(dx*u+dy*v)/le
        b=(-dx*v+dy*u)/w+np.sin(np.pi*a)*.11
        left=np.clip(a,0,1)
        jitter=wash[rect]*.003
        width=np.sin(np.pi*left)**(.41 if petal else .79)
        if petal:width*=.68+.65*left
        hit=(abs(b)<width+jitter)&(a>=0)&(a<=1)
        shade=.18+.25*a+.21*np.sin(9*b+4*a)+jitter*3+.095*np.sin(b*39-a*12)
        if petal:
            shade+=.23*(abs(b)>.7*width)+.31*np.clip((a-.83)*6,0,1)+.09*layer
        else:shade+=(np.abs(b)<.046)*.54
        dest=img[rect]
        dest[hit]=tint([6,19,64],[105,152,227],shade[hit])
    for branch in [
        [(209,1262),(231,1246),(263,1219),(298,1200),(336,1187),(361,1184),(409,1196),(520,1228),(562,1253)],
        [(345,1188),(364,1153),(383,1134)],
        [(414,1197),(427,1229),(434,1257)],
        [(729,1301),(781,1301),(846,1278),(951,1261),(1040,1191),(1098,1130)],
        [(844,1280),(857,1257),(880,1234)],
        [(911,1271),(925,1291),(948,1314)],
        [(1042,1191),(1044,1212),(1028,1263)],[(523,1228),(556,1308)],
    ]:
        brush(branch,6.4,(13,39,94))
        brush([(x,y-1.6) for x,y in branch],1.4,(57,101,157))
    for x0,y0,ang,s in [
        (172,1256,-103,.48),(204,1208,-66,.46),(282,1205,-109,.64),
        (286,1210,30,.62),(338,1184,-97,.79),(358,1164,-26,.76),(391,1190,12,.47),
        (431,1258,197,.65),(511,1223,-123,.81),(511,1223,-168,.69),(556,1308,206,.62),
        (827,1284,-91,.79),(857,1267,-41,.74),(792,1304,23,.54),(919,1287,14,.68),
        (971,1241,-66,.73),(991,1227,5,.53),(1054,1187,-97,.52),(1061,1170,-39,.53),
        (1028,1263,-124,.41)
    ]:
        for delta in (-32,33,0):
            blade(x0,y0,ang+delta,(66 if delta else 88)*s,17*s)
    for i,(num,r,w) in enumerate([(16,101,24),(13,78,20),(10,52,19),(7,34,13)]):
        for a in np.linspace(0,360,num,endpoint=False)+13*i:
            blade(661,1249,a,r*rng.uniform(.87,1.09),w,True,i%2)
    for a in np.linspace(0,2*np.pi,6,endpoint=False):
        x0=661+np.cos(a)*14;y0=1249+np.sin(a)*12
        brush([(657,1246),(x0,y0)],2.9,(231,209,160))
        brush([(x0,y0),(x0+.4,y0+.4)],7,(244,214,157))
    brush([(661,1254),(661,1246)],12,(225,153,41))
    write('peony',img+(wash*.72+noise(x,1517,624)*3.3)[...,None])


if __name__=='__main__':
    mould(forms,rim=26)
    enamel()
    porcelain()
