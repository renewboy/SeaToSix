"""Bake the floor rosettes and workshop labels for both sides of the sampler."""
from pathlib import Path
from math import pi
import numpy as np
from PIL import Image, ImageDraw, ImageFont
from scipy.ndimage import distance_transform_edt, gaussian_filter, minimum_filter, maximum_filter

ROOT = Path(__file__).resolve().parents[2]
MEDIA = ROOT / "site/media"
S = 4
WORDS = ("鲸影", "小城", "角色", "回声", "创作")

# Centre lines in a 100-unit hoop. Each entry is one continuous run of silk.
NUMERALS = (
    [[(25,51),(42,50),(59,50),(75,49)]],
    [[(32,35),(50,34),(68,34)], [(26,66),(52,65),(74,65)]],
    [[(30,31),(52,30),(70,30)], [(35,50),(55,49),(65,49)], [(26,70),(47,69),(74,69)]],
    [[(43,32),(43,43),(42,49),(39,54),(35,57)], [(56,32),(56,49),(57,53),(61,55),(69,55)],
     [(33,69),(29,68),(28,65),(28,35),(29,32),(32,31),(68,31),(71,32),(72,35),(72,65),(71,68),(68,69),(33,69)]],
    [[(30,29),(48,29),(70,28)], [(48,31),(40,69)],
     [(33,47),(62,46),(64,48),(64,68)], [(26,70),(47,69),(74,69)]],
    [[(47,26),(53,32)], [(26,41),(42,40),(74,39)],
     [(41,53),(38,59),(33,65),(27,70)], [(59,52),(66,60),(73,70)]],
)


def glyph(index, width, height):
    image = Image.new('L', (width*S, height*S))
    pen = ImageDraw.Draw(image)
    if width != height:
        font = ImageFont.truetype(str(ROOT/'design/trailer/NotoSansSC.ttf'), 45*S)
        font.set_variation_by_axes([700])
        for x, char in zip([100, 153], WORDS[index]):
            a,b,c,d = font.getbbox(char)
            pen.text((x*S-(a+c)/2, 40*S-(b+d)/2), char, fill=255, font=font)
        # Round the corners where the direction of the satin stitches turns.
        dy,dx = np.mgrid[-5:6,-5:6]
        needle = dx*dx+dy*dy <= 25
        ink = minimum_filter(np.asarray(image), footprint=needle)
        return maximum_filter(ink, footprint=needle) > 127
    if index == 6:
        pen.rounded_rectangle((37*S,24*S,63*S,63*S), 13*S, outline=255, width=6*S)
        pen.rounded_rectangle((30*S,43*S,70*S,73*S), 6*S, fill=255)
        pen.ellipse((46*S,50*S,54*S,58*S), fill=0)
        pen.line((50*S,55*S,50*S,63*S), fill=0, width=5*S)
    else:
        radius = (4.6,4.3,3.7,3.45,3.5,3.9)[index]
        for stroke in NUMERALS[index]:
            run = [(50+.94*(x-50), 50+.94*(y-50)) for x,y in stroke]
            pen.line([(x*S,y*S) for x,y in run], 255, round(2*radius*S), joint='curve')
            for x,y in [run[0],run[-1]]:
                pen.ellipse(((x-radius)*S,(y-radius)*S,(x+radius)*S,(y+radius)*S),fill=255)
    return np.asarray(image)>127


def rgb(color):
    return np.frombuffer(bytes.fromhex(color),dtype=np.uint8).astype(float)


def patch(i, selected=False, tag=False):
    w,h = (210,80) if tag else (100,100)
    y,x = (np.mgrid[:h*S,:w*S]+.5)/S
    u,v = x-w/2,y-h/2
    # A softly scalloped edge and a row of small backstitches.
    if tag:
        # Distance along the top and bottom edges continues around each end.
        dx,dy = np.maximum(abs(u)-78,0),np.maximum(abs(v)-13,0)
        edge = 25-np.hypot(dx,dy)
        a = np.arctan2(dx,dy)
        along = np.minimum(abs(u),78)+13*a+np.maximum(13-abs(v),0)
        edge += .65*np.cos(along*pi/8)+.5*np.sin(x*.081+1.2*i+v*.04)
        stitches = along*(2*pi/10.2)
    else:
        a = np.arctan2(v,u)
        scallop = np.cos(10*a)
        edge = 46.7-np.hypot(u,v)+1.65*scallop
        stitches = 22*a
    edge += .17*np.sin(2*x+1.7*y)+.13*np.sin(3*y-.8*x)
    rim = np.exp(-((edge-4)/2.25)**2)
    piping = np.exp(-((edge-7.3)/1.15)**2)
    stitch = np.clip((np.cos(stitches)+.67)*2.2,0,1)*np.exp(-((edge-10.7)/1.15)**2)
    # Over-under cotton weave with individual threads catching the window light.
    warp = np.cos(3.5*x+.28*np.sin(.37*y))
    weft = np.cos(3.7*y+.24*np.cos(.46*x))
    weave = .5*(warp+weft)+.6*warp*weft
    twist = np.cos((stitches*4 if not tag else stitches*5)+1.24*edge)
    locked = i==6 and not tag
    base = 'c64024' if selected else '476564' if locked else 'fff0cf'
    trim = 'f4b654' if selected else 'd1bc91' if locked else '22645f'
    seam = 'ffe8a4' if selected else 'ffedc2' if locked else 'ba6234'
    yarn = 'fffae3' if selected or locked else '114e51'
    color = np.broadcast_to(rgb(base),(*x.shape,3)).copy()
    relief = .18*weave + .92*np.clip(edge/9,0,1)
    def sew(mask, dye):
        t = np.clip(mask,0,1)[:,:,None]
        color[:] = color*(1.-t)+rgb(dye)*t
    sew(3-edge,'895635')
    sew(1.6-abs(edge-2),'ffedbb')
    sew(rim*1.75,trim)
    sew(piping*1.35,'ffe8aa' if selected else 'f5c77b')
    sew(stitch*1.6,seam)
    relief += (1.65+.37*twist)*rim+.85*piping+.94*stitch
    letters = glyph(i,w,h)
    if tag:
        # A small red fish worked into the left end of the label.
        mid = 40-.1*(x-45)
        body = ((x-47)/13.6)**2+((y-mid)/9.5)**2 < 1
        tail = (x>24+.035*(y-mid)**2)&(x<39)&(abs(y-mid)<(39-x)*.8)
        fish = body|tail
        sew(fish,'ce4324')
        sew(fish & (y>mid+4.5),'ed783d')
        sew((x-52)**2+(y-37.5)**2<2.2**2,'fff4bd')
        relief += np.minimum(distance_transform_edt(fish)/S,3)*.64
    # A shallow raised edge, a slanting strand highlight and a thread shadow.
    distance = distance_transform_edt(letters)/S
    thread = np.clip(distance/3.4,0,1)**.56
    silk = np.cos(3.8*x+2.2*y+.4*distance)
    shadow = gaussian_filter(letters.astype(float),1.15*S)
    color *= 1.-.32*np.roll(shadow,S,axis=0)[:,:,None]
    sew(letters,yarn)
    relief += thread*(2.+.32*silk)
    gy,gx = np.gradient(gaussian_filter(relief,.36*S)*S)
    light = (1+.48*gx+.72*gy)/np.sqrt(1+gx*gx+gy*gy)
    grain = np.random.default_rng(i+31).normal(0,.026,x.shape)
    brightness = .59+.41*light-.0013*v+.044*weave+grain
    color = color*brightness[:,:,None]+(np.maximum(0,light-1)*42)[:,:,None]
    alpha = np.clip(edge*S,0,1)*255
    rgba = np.dstack([color,alpha]).clip(0,255).astype('uint8')
    return Image.fromarray(rgba).resize((2*w,2*h), Image.Resampling.LANCZOS)


def atlas(name, columns, rows, tile):
    w,h = tile(0,0).size
    sheet = Image.new('RGBA',(w*columns,h*rows))
    for row in range(rows):
        for col in range(columns):
            sheet.paste(tile(col,row),(w*col,h*row))
    sheet.save(MEDIA/name,quality=89,method=6)


if __name__=='__main__':
    atlas('floor-stitches.webp',7,2,lambda col,row:patch(col,selected=row))
    atlas('story-stitches.webp',5,1,lambda col,row:patch(col,tag=True))
