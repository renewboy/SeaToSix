// A tap lights the treads in order. The lamp answers once, then softly again.
export function createMotion(root, THREE) {
  const parts = {
    Backbone:'楼道', Landing:'平台', Waves:'海面', Steps:'台阶',
    Railing:'扶手', Lamp:'楼道灯', Nautilus:'海螺'
  };
  const actions = [['Railing','轻敲扶手'],['Lamp','摇摇楼道灯'],['Nautilus','唤醒海螺']];
  const {sin, cos, exp, min, max, PI} = Math;
  const nodes = Object.fromEntries(Object.keys(parts).map(k => [k,root.getObjectByName(k)]));
  const {Backbone, Landing, Waves, Steps, Railing, Lamp, Nautilus} = nodes;
  const home = new Map(Object.values(nodes).map(node => [node,node.position.clone()]));
  const clamp = x => min(1,max(0,x));
  const smooth = x => x*x*(3-2*x);
  const rise = age => age<0 || age>.28 ? 0 : sin(PI*age/.28)**2;

  function lightable(node) {
    const glazes = [];
    node.traverse(mesh => {
      if (!mesh.isMesh) return;
      const m = mesh.material = mesh.material.clone();
      m.emissive.set(0xffb74b);
      m.emissiveIntensity = 0;
      glazes.push(m);
    });
    return strength => {
      for (const m of glazes) m.emissiveIntensity = strength;
    };
  }

  const steps = Steps.children.map(node => ({
    node, home:node.position.clone(), light:lightable(node)
  })).sort((a,b) => a.node.position.y-b.node.position.y);
  const glowRail = lightable(Railing);
  const glowShell = lightable(Nautilus);
  const wallLight = new THREE.PointLight(0xffb039,.0014,.064,2);
  wallLight.position.set(0,-.029,0);
  Lamp.add(wallLight);
  let bulb;
  Lamp.traverse(mesh => {
    if (mesh.isMesh && mesh.material.name==='Light · opal') bulb=mesh.material;
  });
  const lampPower = bulb.emissiveIntensity;

  // Wind the inner spiral while fixing the outer lip to the plinth.
  const shell = Nautilus.getObjectByProperty('isMesh',true).geometry.attributes;
  const p = shell.position, n = shell.normal;
  const positions = p.array.slice(), normals = n.array.slice();
  const curl = new Float32Array(p.count);
  for (let i=0; i<p.count; i++) {
    const radius = Math.hypot(p.getX(i),p.getY(i));
    curl[i] = smooth(clamp((.044-radius)/.032))*smooth(clamp((p.getZ(i)+.009)/.022));
  }
  let turning = false;
  function turn(amount) {
    if (!turning && !amount) return;
    turning = !!amount;
    for (let i=0; i<p.count; i++) {
      if (!curl[i]) continue;
      const j=i*3, a=amount*curl[i], c=cos(a), s=sin(a);
      p.setXYZ(i,c*positions[j]-s*positions[j+1],s*positions[j]+c*positions[j+1],positions[j+2]+.003*a);
      n.setXYZ(i,c*normals[j]-s*normals[j+1],s*normals[j]+c*normals[j+1],normals[j+2]);
    }
    p.needsUpdate=n.needsUpdate=true;
  }

  let angle=0, velocity=0, knock=10, shellAge=10, landingAge=10, flash=10;
  const pulses = [];
  let angleAtGrab=null;
  function drag(key,x){
    if(key!=='Lamp')return false;
    if(angleAtGrab===null)angleAtGrab=angle;
    angle=min(.47,max(-.47,angleAtGrab+x/.064));
    velocity=0;
    return true;
  }
  function release(cancel) {
    if(!cancel&&Math.abs(angle)>.12){
      pulses.push({age:0,down:true});
      flash=0;
    }
    angleAtGrab=null;
  }
  function tap(key) {
    const fromLamp = key==='Lamp' || key==='Landing';
    const fromShell = key==='Nautilus' || key==='Waves';
    if (fromLamp) {
      velocity = angle>0 ? -3.7 : 3.7;
      flash=0;
      if (key==='Landing') landingAge=0;
    } else if (fromShell) shellAge=0;
    else knock=0;
    pulses.push({age:fromShell ? -.24 : 0,down:fromLamp});
  }

  function update(t,dt,spread) {
    knock+=dt; shellAge+=dt; landingAge+=dt; flash+=dt;
    for (const [node,rest] of home) node.position.copy(rest);

    // Space the assemblies along the viewer's axis to expose the brackets.
    Backbone.position.z-=.049*spread;
    Landing.position.x+=.045*spread;
    Landing.position.z-=.013*spread;
    Landing.rotation.z=.19*sin(landingAge*14)*exp(-landingAge*3);
    Waves.position.y-=.036*spread;
    Waves.position.z-=.023*spread;
    Steps.position.z+=.019*spread;
    Railing.position.z+=.096*spread;
    Lamp.position.z+=.077*spread;
    Lamp.position.y+=.018*spread;
    Nautilus.position.y-=.036*spread;
    Nautilus.position.z+=.084*spread;

    for (const pulse of pulses) {
      const old=pulse.age;
      pulse.age+=dt;
      if (old<.99 && pulse.age>=.99) {
        if (pulse.down) shellAge=0;
        else { velocity+=1.95; flash=0; }
      }
      if (!pulse.down && old<1.55 && pulse.age>=1.55) velocity-=.95;
    }
    while (pulses.length && pulses[0].age>2) pulses.shift();
    steps.forEach(({node,home,light},i) => {
      let amount=0;
      for (const pulse of pulses) {
        const age=pulse.age-.087*(pulse.down ? steps.length-1-i : i);
        amount+=rise(age)+.46*rise(age-.56);
      }
      amount=min(amount,1.25);
      node.position.copy(home);
      node.position.y+=(i-5)*.0023*spread;
      node.position.z+=(5-i)*.0015*spread+.0019*amount;
      light(.84*amount);
    });

    const ringing = exp(-3.35*knock)*sin(24*knock);
    Railing.rotation.z=.018*ringing;
    Railing.position.z+=.0033*Math.abs(ringing);
    glowRail(.57*rise(knock)+.24*rise(knock-.56));

    // Keep repeated knocks within the travel of the bracket.
    const maxSpeed=Math.sqrt(max(0,15-132*(1-cos(angle))));
    velocity=min(maxSpeed,max(-maxSpeed,velocity));
    velocity=(velocity-66*sin(angle)*dt)*exp(-2.65*dt);
    if(angleAtGrab===null)angle+=velocity*dt;
    else velocity=0;
    Lamp.rotation.z=angle+.019*sin(1.72*t);
    const answer = rise(flash)+.53*rise(flash-.56);
    const light = 1+.058*sin(2.2*t)+1.35*answer;
    bulb.emissiveIntensity=lampPower*light;
    wallLight.intensity=.0014*light;

    const tide=sin(PI*min(1,shellAge/1.25))**2;
    const swell=shellAge<1.25 ? tide : 0;
    Nautilus.position.z+=.008*swell;
    Nautilus.rotation.z=.027*swell*sin(shellAge*7.5);
    Waves.rotation.z=.012*swell;
    glowShell(.34*swell);
    turn(swell*(1.15+.55*sin(shellAge*7.5)));
  }
  return {parts,actions,tap,update,drag,release};
}
