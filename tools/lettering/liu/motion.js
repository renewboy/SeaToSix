export function createMotion(root, THREE) {
  const parts={
    Sun:'太阳', Window:'窗框', East:'右窗扇', West:'左窗扇', Sail:'小帆船',
    Home:'左撇', Wall:'右捺', Drawing:'蜡笔小屋', Rays:'蜡笔太阳', Star:'绿星', Ruler:'身高刻度',
  };
  const actions=[['Window','开窗看海'], ['Ruler','量量身高'], ['Sun','转动太阳']];
  const nodes=Object.fromEntries(Object.keys(parts).map(k => [k,root.getObjectByName(k)]));
  const home=new Map(Object.values(nodes).map(o => [o,o.position.clone()]));
  const {Sun, Window, East, West, Sail, Home, Wall, Drawing, Rays, Star, Ruler}=nodes;
  const {sin, cos, PI, max, min, round, exp}=Math;
  const clamp=t=>max(0,min(t,1));
  const ease=t=>t*t*(3-2*t);
  const pulse=t=>sin(PI*clamp(t))**2;
  const strokes=[];
  Ruler.traverse(mesh=>{
    if(!mesh.isMesh) return;
    const p=mesh.geometry.attributes.position;
    const base=p.array.slice();
    const groups=Array.from({length:5},()=>[]);
    // Each mark is a pair of wax strokes. Both use the same pencil start.
    for(let i=0;i<p.count;i++) {
      const row=round((57-p.getY(i)/.00075)/27.5);
      groups[row].push(i);
    }
    strokes.push({p,base,groups});
    mesh.frustumCulled=false;
  });
  const light=[];
  Sun.traverse(mesh=>{
    if(!mesh.isMesh || !mesh.material.map) return;
    mesh.material.emissive=new THREE.Color(0xffaa20);
    mesh.material.emissiveIntensity=0;
    light.push(mesh.material);
  });
  let measure=10, sunrise=10, journey=10, opening=0, reveal=0;
  let start=null;
  function drag(key,x) {
    if(key!=='West' && key!=='East')return false;
    if(start===null)start=reveal;
    reveal=clamp(start+(key==='West'?-x:x)/.073);
    journey=0;
    return true;
  }
  function release(cancel) {
    opening=round(cancel?start:reveal);
    start=null;
  }
  function reset(){opening=0;journey=10}
  function tap(key) {
    switch(key) {
      case 'West': case 'East': case 'Window':
        opening=opening ? 0 : 1;
        journey=0;
        break;
      case 'Sail': opening=1; journey=0; break;
      case 'Sun': case 'Rays': sunrise=0; break;
      default: measure=0;
    }
  }
  function update(t,dt,spread) {
    const previous=measure;
    measure+=dt; sunrise+=dt; journey+=dt;
    if(journey>4.7) opening=0;
    if(start===null)reveal+=(opening-reveal)*(1-exp(-4.5*dt));
    const view=ease(reveal), swing=pulse(journey/4.3);
    const grow=pulse(measure/1.8), glow=pulse(sunrise/2.1);
    for(const obj of Object.values(nodes)) obj.position.copy(home.get(obj));
    Window.position.z-=.037*spread;
    West.position.z+=.11*spread;
    East.position.z+=.077*spread;
    West.position.x-=.028*spread;
    East.position.x+=.029*spread;
    West.rotation.y=-1.47*view-.009*(1-cos(t*1.34))-.21*spread;
    East.rotation.y=1.47*view**1.26+.009*(1-cos(t*1.54))+.22*spread;
    Sail.position.z+=.048*spread;
    Sail.position.y+=.0013*sin(t*2.87);
    Sail.position.x+=.029*swing*sin(journey*1.78-1.35);
    Sail.rotation.z=.056*sin(t*2.87)+.06*swing*sin(journey*6);
    Sun.position.y+=.028*spread+.016*glow+.0017*sin(t*1.9);
    Sun.position.z+=.066*spread+.021*glow;
    Sun.rotation.z=.018*sin(t*1.56)+PI*2*ease(clamp(sunrise/2.1));
    Rays.rotation.z=PI*2*ease(clamp((sunrise-.16)/1.8));
    Rays.position.z+=.051*spread+.008*glow;
    Rays.scale.setScalar(1+.11*glow);
    for(const m of light) m.emissiveIntensity=.47*glow;
    Home.position.x-=.031*spread;
    Wall.position.x+=.03*spread;
    for(const o of [Home,Wall]) {
      o.position.z-=.036*spread;
      o.position.y-=.021*spread;
    }
    Home.rotation.z=-.025*grow;
    Wall.rotation.z=.025*grow;
    Drawing.position.z+=.084*spread+.006*grow;
    Drawing.rotation.z=.047*grow*sin(measure*14);
    Drawing.scale.y=1+.19*grow;
    Star.position.z+=.048*spread+.012*grow;
    Star.rotation.z=PI*2*ease(clamp((measure-.6)/1.19));
    Star.scale.setScalar(1+.21*grow);
    Ruler.position.z+=.086*spread;
    if(previous<=2.1) {
      for(const {p,base,groups} of strokes) {
        for(let row=0;row<5;row++) {
          const start=(4-row)*.24+.17;
          const scale=1-.94*pulse((measure-start+.16)/.51);
          const anchor=(-15.5+row*1.7)*.00075;
          const lift=.008*pulse((measure-start-.12)/.53);
          for(const i of groups[row]) {
            p.setXYZ(i,anchor+(base[3*i]-anchor)*scale,base[3*i+1],base[3*i+2]+lift);
          }
        }
        p.needsUpdate=true;
      }
    }
  }
  return {parts,actions,tap,update,drag,release,reset};
}
