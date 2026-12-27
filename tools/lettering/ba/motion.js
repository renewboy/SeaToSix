export function createMotion(root, THREE) {
  const parts = {
    Stem:'竖钩', Palm:'提笔', Shop:'小店', Lintel:'檐口', Minnows:'小鱼', Awning:'遮雨篷', Tabby:'橘猫尾巴',
  };
  const actions = [['Awning','掀起雨篷'], ['Tabby','逗逗猫尾'], ['Palm','挥挥手']];
  const nodes = Object.fromEntries(Object.keys(parts).map(k => [k, root.getObjectByName(k)]));
  const home = new Map(Object.values(nodes).map(o => [o, o.position.clone()]));
  const hinge = new THREE.Vector3(1, .172, 0).normalize();
  const {sin, cos, PI, min, max} = Math;
  const {Stem, Palm, Shop, Lintel, Minnows, Awning, Tabby} = nodes;
  let wind=8, flick=8, wave=8;

  // The hinge follows the sloped lintel. The tips of the scallops receive
  // the breeze after the first lift, with the same weight on cloth and thread.
  const fabric = [];
  Awning.traverse(mesh => {
    if (!mesh.isMesh) return;
    const p = mesh.geometry.attributes.position;
    const base = p.array.slice(), weights = new Float32Array(p.count);
    for (let i=0; i<p.count; i++) {
      const distance = .172*p.getX(i) - p.getY(i);
      weights[i] = min(1, max(0, (distance-.018)/.042))**2;
    }
    fabric.push({p,base,weights});
    mesh.frustumCulled = false;
  });

  let held=false,lift=0;
  function drag(key,x,y) {
    if(!['Awning','Lintel','Minnows'].includes(key))return false;
    held=true;
    lift=min(1,max(0,y/.048));
    return true;
  }
  function release(cancel) {
    if(!cancel&&lift>.6)flick=0;
    held=false;
  }
  function tap(k) {
    if (k==='Awning' || k==='Lintel' || k==='Minnows') wind=0;
    else if (k==='Tabby' || k==='Shop') flick=0;
    else wave=0;
  }

  function update(t,dt,spread) {
    const prev=wind;
    wind+=dt; flick+=dt; wave+=dt;
    if (prev<.42 && wind>=.42 && flick>1.25) flick=0;
    if(!held) lift*=Math.exp(-6*dt);
    const gust = held?lift:max(lift,sin(PI*min(wind/1.69,1))**2);
    const wag = sin(PI*min(flick/1.84,1))**2;
    const hello = sin(PI*min(wave/1.36,1))**2;
    for (const obj of Object.values(nodes)) obj.position.copy(home.get(obj));
    Stem.position.x -= .038*spread;
    Stem.position.z -= .033*spread;
    Stem.rotation.z = -.036*hello;
    Palm.position.z += .098*spread+.015*hello;
    Palm.rotation.z = -.254*hello*sin(wave*12.3);
    Palm.rotation.y = .23*hello;
    Shop.position.x += .026*spread;
    Shop.position.z -= .049*spread;
    Tabby.position.z += .095*spread;
    Tabby.position.y -= .018*spread;
    Tabby.rotation.z = .020*sin(2.33*t)+wag*(.093-.187*sin(10.4*flick));
    Tabby.rotation.y = -.033*(1-cos(2.33*t))-wag*(.28+.094*cos(10.4*flick));
    Tabby.rotation.x = -.10*wag;
    Lintel.position.y += .032*spread;
    Lintel.position.z += .033*spread;
    Minnows.position.z += .029*spread+.0017*gust;
    Minnows.position.x += .009*gust*sin(wind*6.1);
    Minnows.position.y += .0016*gust*sin(wind*12.6);
    Awning.position.z += .068*spread;
    Awning.quaternion.setFromAxisAngle(hinge, -.02*(1-cos(2.95*t))-gust*(.56+.088*sin(12*wind)));
    for (const {p,base,weights} of fabric) {
      for (let i=0; i<p.count; i++) {
        if (!weights[i]) continue;
        const x=base[3*i], y=base[3*i+1], z=base[3*i+2];
        const puff=weights[i]*(.00082*sin(x*47-t*3.8)+.0056*gust*sin(x*60-wind*13));
        p.setXYZ(i, x, y+.55*puff, z+puff);
      }
      p.needsUpdate=true;
    }
  }
  return {parts,actions,tap,update,drag,release};
}
