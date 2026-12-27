"""Cotton weave, painted stitch ridges and turned beech grain for 楼."""
from pathlib import Path
import sys
import numpy as np
import cv2
from PIL import Image
sys.path.insert(0,str(Path(__file__).resolve().parents[1]/'song'))
from panels import mould,filling,OUT

shapes={
'Warp':"""252 216 C223 136 427 89 448 172
C464 228 380 411 417 522 C455 627 546 699 569 762
C603 853 492 925 458 878 C441 855 429 805 406 771
C414 886 432 1127 444 1230 C467 1350 218 1403 226 1275
C240 1157 273 885 278 793 C253 897 209 1068 159 1069
C121 1076 34 956 63 904 C163 781 276 616 269 408
C268 337 267 282 252 216""",
'Hem':"""104 491 C103 426 125 407 188 396
C302 381 368 373 457 351 C528 332 543 405 535 479
C531 533 500 539 451 543 C357 551 278 566 182 602
C117 625 103 560 104 491""",
'Grain':"""570 449 C573 367 632 379 718 377
C734 376 727 368 718 364 C629 322 557 306 577 250
C591 205 672 143 708 206 C732 244 757 291 787 339
C799 350 787 267 773 177 C764 114 851 96 898 104
C995 121 941 225 944 327 C947 344 954 323 965 305
C1021 213 1048 133 1083 137 C1131 142 1226 222 1181 268
C1138 314 1094 343 1021 366 C1030 379 1123 354 1156 358
C1228 362 1239 466 1189 501 C1150 528 1011 509 1014 518
C1020 532 1177 564 1221 608 C1265 648 1172 768 1107 759
C1071 754 1013 715 995 704 C972 692 1008 750 884 748
C769 755 795 709 815 599 C816 583 799 606 792 618
C742 683 680 758 643 758 C610 758 521 665 563 630
C600 599 700 551 734 529 C701 521 629 556 593 527
C575 513 567 484 570 449""",
'Fold':"""523 914 C550 842 601 849 720 841
C741 839 688 766 809 766 C891 763 970 756 948 824
C944 841 1179 771 1217 799 C1286 841 1283 969 1228 986
C1198 996 1114 984 1120 997 C1136 1031 1104 1073 1073 1086
C1187 1121 1257 1146 1205 1230 C1077 1439 1016 1312 885 1279
C794 1270 581 1428 506 1287 C465 1206 545 1190 603 1179
C644 1172 711 1150 741 1139 C620 1148 632 1054 683 1027
C715 1007 600 1043 565 1041 C505 1037 500 966 523 914"""
}
rng=np.random.default_rng(144)
def noise(x,w,h):
    return cv2.resize(rng.standard_normal((h,w)).astype('f'),x.shape[::-1],interpolation=cv2.INTER_CUBIC)


def cotton():
    y,x=np.mgrid[:1440,:1320].astype('f')
    loft=filling(x,y)
    creases=np.clip((.125-loft)*10,0,1)
    weave=5.7*np.sin(x*1.94+.13*np.cos(y*.044))+4.8*np.cos(y*1.73+.12*np.sin(x*.05))
    fibers=(5.5*noise(x,340,811)+3.6*noise(x,1024,597)+2.4*noise(x,124,46)
        +2.8*noise(x,19,29)+4.7*noise(x,1245,1377)+weave)
    img=np.array([247.,207.,156.],dtype='f')+fibers[...,None]
    img+=loft[...,None]*[9,21,34]
    img-=creases[...,None]*[16,32,41]
    Image.fromarray(np.clip(img,0,255).astype('uint8')).save(OUT/'cotton.jpg',quality=89)
    # Tangent-space microrelief for individual over-and-under crossings.
    v,u=np.mgrid[:256,:256].astype('f')*np.pi/8
    n=2*np.cos(v)*np.cos(u)
    pile=np.maximum(np.cos(2*u)+n,np.cos(2*v)-n)+.14*np.cos(6*(u+v))
    nx=np.roll(pile,1,axis=1)-np.roll(pile,-1,axis=1)
    ny=np.roll(pile,-1,axis=0)-np.roll(pile,1,axis=0)
    norm=np.stack((nx,ny,np.ones_like(u)*2.4),axis=-1)
    norm/=np.linalg.norm(norm,axis=-1,keepdims=True)
    Image.fromarray(((norm+1)*127.5).astype('uint8')).save(OUT/'batiste.png')


def floss(name,base):
    y,x=np.mgrid[:256,:512].astype('f')
    n=noise(x,94,38)
    warp=x+.51*abs(y-128)+.8*np.sin(.11*y)+2*np.sin(.16*x)+.29*n
    paint=(6.5*np.cos(.77*warp)+9*np.sin(1.33*warp)+13*np.sin(.43*warp)+6*noise(x,511,243))
    img=np.array(base,dtype='f')+paint[...,None]*[.64,1.,1.12]
    Image.fromarray(np.clip(img,0,255).astype('uint8')).save(OUT/(name+'.jpg'),quality=93)


def wood():
    y,x=np.mgrid[:320,:512].astype('f')
    phase=x+.056*y+19*np.sin(.011*y+.013*x)+4*noise(x,41,4)
    grain=6*np.sin(.34*phase)+7*np.sin(phase)+4*noise(x,331,29)+6*noise(x,512,315)
    img=np.array([191,96,27],dtype='f')+grain[...,None]
    Image.fromarray(np.clip(img,0,255).astype('uint8')).save(OUT/'beech.jpg',quality=91)


if __name__=='__main__':
    mould(shapes,quilt=True,rim=28,spacing=9.7)
    cotton()
    floss('scarlet',[207,37,21])
    floss('indigo',[10,65,132])
    wood()
