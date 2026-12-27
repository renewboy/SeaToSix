"""Shot positions are measured in frames at 30 fps."""
from pathlib import Path
from dataclasses import replace
from runpy import run_path
source=run_path(str(Path(__file__).resolve().parents[1]/'cut.py'))
FPS,Shot,index=source['FPS'],source['Shot'],source['shots']
total=0
shots={}
plates={
    'egg':('stairs/egg',3),'bowl':('stairs/bowl',4),'listen':('stairs/rail',1),
    'catch':('follow/catch',3),'throw':('bed/lift',3),'parade':('bed/concert',2)
}
def add(s):
    global total
    shots[s.name]=replace(s,start=total)
    total+=s.n
for s in source['sequence']:
    if s.name=='listen':
        add(Shot('egg','stairs/egg',954.2,1066.,85,0,[(1.23,.531,.449),(1.,.5,.5)]))
        add(Shot('bowl','stairs/bowl',1.3,114.9,86,0,[(1.,.5,.5),(1.52,.604,.539)]))
    if s.name=='throw':
        add(Shot('catch','follow/catch',350.,393.,30,0,[(1.39,.575,.467),(1.04,.512,.514)]))
        add(Shot('throw','bed/lift',394.,536.,143,0,[(1.04,.512,.514),(1.,.5,.5)]))
    elif s.name=='child':
        add(replace(s,a=485,n=s.b-484))
    else:add(s)
sequence=list(shots.values())
def at(name,f=None):
    s=shots[name]
    return s.start/FPS if f is None else s.at(f)
def ix(name,f=None):return round(at(name,f)*FPS)
def file(s,f):return f'{s.src}_{f:04d}.jpg'
speech=source['speech'][:4]+[
    ('welcome',at('welcome',182.4),'正好，来帮外婆抻一下。'),
    ('wait_fish',at('child',493.5),'慢点儿，还有一条呢。'),
    ('egg_line',at('egg',1036.1)+.18,'还有半个，给你留着。')
]
if __name__=='__main__':
    for s in sequence:print(f'{s.name:10} {s.start:4}  {s.start/FPS:6.2f}    {s.n} f')
    print(total,total/FPS,speech)
