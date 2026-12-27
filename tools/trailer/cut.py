from dataclasses import dataclass
from pathlib import Path

FPS=30
@dataclass
class Shot:
    name:str
    src:str
    a:int
    b:int
    n:int
    start:int
    keys:list
    def pos(self,frame):
        return self.a+(frame-self.start)*(self.b-self.a)/(self.n-1)
    def at(self,source):
        return (self.start+(source-self.a)*(self.n-1)/(self.b-self.a))/FPS

shots={}
total=0

def shot(name,src,a,b,*keys,n=0):
    global total
    if not n:n=b-a+1
    if not keys:keys=[(1,.5,.5)]
    if len(keys)==1:keys=[keys[0],keys[0]]
    shots[name]=Shot(name,src,a,b,n,total,keys)
    total+=n

# Lens keys are (magnification, point of interest x, y) on the actual rendered frame.
shot('eye','detail/eye',18,113)
shot('ring','rush/shop',11,159,(1.06,.523,.52),(1.133,.558,.521),(1.066,.531,.50))
shot('bay','inserts/sail',14,78,(1.04,.49,.484),(1,.5,.5))
shot('window','detail/window',31,109,(1.028,.5,.488),(1.025,.5,.50),n=79)
shot('surf','rush/shop',335,412,(1.34,.58,.534),(1.25,.56,.582),(1.33,.459,.616))
shot('shutter','rush/shop',416,463,(1.53,.427,.671),(1.49,.453,.590))
shot('paw','rush/shop',464,497,(1.87,.312,.674),(1.9,.289,.688))
shot('wheels','rush/shop',625,698,(1.47,.456,.639),(1.30,.493,.601),(1.14,.526,.556))
shot('rise','rush/t2',11,56,(1.062,.53,.509),(1.,.5,.5))
shot('cotton','rush/t2',65,105,n=23)
shot('bridge','rush/cloth',275,390,(1.,.50,.50),(1.177,.554,.463),(1.275,.599,.466))
shot('breach','rush/cloth',530,609,(1.225,.591,.446),(1.062,.526,.473),(1.028,.511,.487))
shot('pan','rush/t3',30,109,n=48)
shot('spoon','rush/table',211,251,(1.071,.475,.485),(1,.5,.5))
shot('boat','rush/table',303,357,(1.073,.471,.507),(1.161,.439,.544))
shot('sun','rush/table',834,953,(1.04,.50,.501),(1.112,.51,.467),(1.23,.531,.449),n=94)
shot('listen','rush/spiral',182,301,(1.52,.604,.539),(1.378,.603,.505),(1.30,.552,.499))
shot('shell','rush/spiral',311,405,(1.071,.53,.484),(1,.5,.5),n=55)
shot('door','rush/t5',14,85,n=44)
shot('years','rush/paper',5,78,(1.023,.498,.497),(1.045,.484,.505))
shot('picture','rush/t6',9,116,(1.042,.481,.503),(1,.5,.5))
shot('welcome','rush/room',172,267,(1.56,.586,.366),(1.481,.578,.364),(1.425,.575,.359))
shot('reply','rush/room',272,349,(1.24,.553,.49),(1.39,.575,.467))
shot('throw','rush/room',420,466,(1.04,.512,.514),(1.27,.522,.48))
shot('parade','pickup/parade',127,184,(1.28,.413,.576),(1.069,.529,.486))
shot('pod','show/spout',19,75,(1.15,.556,.44),(1.015,.5,.493))
shot('fishsong','encore/night',144,191,(1.1,.48,.467),(1.17,.538,.443))
shot('swifts','encore/swifts',554,600,(1.11,.501,.449),(1.432,.523,.364))
shot('kites','show/kites',45,103,(1.144,.518,.47),(1.019,.503,.493))
shot('glow','pickup/lamps',24,73,(1.083,.524,.48),(1.063,.526,.481))
shot('gift','pickup/lamps',107,165,(1.45,.461,.437),(1.37,.503,.476),(1.255,.534,.498))
shot('child','rush/room',467,568,(1.038,.51,.514),(1.113,.534,.532),(1.358,.554,.625))
shot('logo','inserts/title',9,201)
sequence=list(shots.values())

def at(name,f=None):
    s=shots[name]
    return s.start/FPS if f is None else s.at(f)

def ix(name,f=None):
    return round(at(name,f)*FPS)
def file(s,f):
    return f'{s.src}_{f:04d}.jpg'

# Only voiced lines are typeset. The final line belongs to the end card.
speech=[
    ('where_phone', at('ring',59), '到哪儿啦？'),
    ('big_surf', at('ring',59)+1.32,'楼下。今天浪可大了。'),
    ('no_sea',at('window')-.97, '是吗？我这儿一点都听不见。'),
    ('carry_sea',at('surf')-.09,'那我给你带上去。'),
    ('welcome',at('welcome',182.4),'正好，来帮外婆抻一下。'),
    ('wait_fish',at('child',493.5),'慢点儿，还有一条呢。')
]
if __name__=='__main__':
    for x in sequence:
        print('%-10s %5d  %6.2f - %6.2f  length %4.2f  speed %.2f'%(x.name,x.start,x.start/FPS,(x.start+x.n)/FPS,x.n/FPS,(x.b-x.a+1)/x.n))
        if not Path("camera.mkv").exists():
            for j in range(x.a,x.b+1):
                assert Path(file(x,j)).is_file(),file(x,j)
    print(total,total/30)
    print(speech)
