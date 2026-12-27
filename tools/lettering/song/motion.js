export function createMotion(root, THREE) {
  const parts = {
    Flare:'一点金光', Path:'走之旁', Harbor:'晚霞', Sunset:'夕阳',
    Boat:'帆船', Mainsail:'红帆', Foresail:'白帆', China:'青花碗沿',
  };
  const actions = [['Boat','扬帆出海'],['Sunset','捧起夕阳'],['China','轻叩碗沿']];
  const nodes = Object.fromEntries(Object.keys(parts).map(k => [k,root.getObjectByName(k)]));
  const {Flare, Path, Harbor, Sunset, Boat, Mainsail, Foresail, China} = nodes;
  const home = new Map(Object.values(nodes).map(o => [o, o.position.clone()]));
  const {PI,sin,cos,min,max} = Math;
  const pulse = (s,duration) => sin(PI*min(1,max(0,s/duration)))**2;
  const spar = new THREE.Vector3(.109,1,0).normalize();
  let voyage = 10, dusk = 10, ring = 10;
  let held='',slide=0,sunHeight=0;
  function drag(key,x,y){
    if(['Boat','Foresail','Mainsail'].includes(key)){
      held='Boat';voyage=10;slide=max(-.085,min(.014,x));
    } else if(key==='Sunset'){
      held=key;dusk=10;sunHeight=min(.069,max(0,y));
    } else return false;
    return true;
  }
  function release(){held=''}
  function tap(key) {
    if (['Boat','Mainsail','Foresail'].includes(key)) voyage=0;
    else if (['Sunset','Flare','Harbor'].includes(key)) dusk=0;
    else ring=0;
  }
  function update(t,dt,spread) {
    const oldRing=ring;
    voyage+=dt; dusk+=dt; ring+=dt;
    if (oldRing<.44 && ring>=.44 && voyage>2.4) voyage=0;
    if(held!=='Boat') slide*=Math.exp(-5*dt);
    if(held!=='Sunset') sunHeight*=Math.exp(-5*dt);
    const sail=pulse(voyage,2.7), lift=pulse(dusk,2.1)+sunHeight/.069;
    const tapWave=pulse(ring,1.25)*sin(ring*13.1);
    const swing=pulse(dusk-.27,1.4)*sin(dusk*5.9);
    for (const node of Object.values(nodes)) node.position.copy(home.get(node));
    Harbor.position.z-=.052*spread;
    Path.position.x-=.041*spread;
    Path.position.y+=.006*tapWave;
    Path.position.z+=.012*spread;
    Path.rotation.z=.038*tapWave;
    Flare.position.x-=.068*spread+.006*lift;
    Flare.position.y+=.016*spread+.02*lift+.0016*sin(t*2.2);
    Flare.position.z+=.047*spread+.023*lift;
    Flare.rotation.z=.019*sin(t*1.9)-.26*swing;
    Sunset.position.y+=.066*lift+.015*spread;
    Sunset.position.z+=.014*lift+.089*spread;
    Sunset.rotation.y=.26*swing;
    // The lower rail stays behind the porcelain. The sail cloth bellies
    // forward as the boat heels, then luffs when the wind eases.
    Boat.position.x+=slide-.048*sail;
    Boat.position.y-=slide*.18;
    Boat.position.y+=.0016*sin(t*2.7)+.013*sail+.005*tapWave;
    Boat.position.z+=.063*spread+.004*sail;
    Boat.rotation.z=.024*sin(t*2.27)-.12*sin(voyage*4.65)*sail+.049*tapWave;
    const wind=.022*sin(t*2.42)-slide*3+sail*(.24+.07*sin(voyage*9.3));
    Mainsail.quaternion.setFromAxisAngle(spar,-wind);
    Foresail.quaternion.setFromAxisAngle(spar,wind*.74);
    Mainsail.scale.z=1+.043*cos(t*3.02)+sail*.32;
    Foresail.scale.z=1+.047*sin(t*3.02)+sail*.21;
    Mainsail.position.z+=.047*spread;
    Foresail.position.z+=.023*spread;
    China.position.y-=.039*spread-.004*tapWave;
    China.position.z+=.108*spread;
    China.rotation.z=.057*tapWave-.017*sail;
  }
  return {parts,actions,tap,update,drag,release};
}
