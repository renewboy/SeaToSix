export function createMotion(root, THREE) {
  const parts = {
    Warp:'棉布', Hem:'绗缝布条', Grain:'米字绣面', Fold:'折起的被角',
    Needlefish:'小蓝鱼', NeedlefishTail:'蓝鱼尾巴', Silverfish:'银蓝鱼', SilverfishTail:'蓝鱼尾巴',
    LittleRed:'红尾鱼', LittleRedTail:'红尾巴', Bobbin:'木线轴', RedThread:'红棉线',
  };
  const actions=[['Needlefish','唤醒绣鱼'],['Bobbin','牵一牵线'],['Hem','抖一抖布']];
  const nodes=Object.fromEntries(Object.keys(parts).map(k => [k,root.getObjectByName(k)]));
  const {Warp,Hem,Grain,Fold,RedThread,Bobbin}=nodes;
  const home=new Map(Object.values(nodes).map(o => [o,o.position.clone()]));
  const fish=[nodes.Needlefish,nodes.Silverfish,nodes.LittleRed];
  const axis=new THREE.Vector3(.215,.933,.289).normalize();
  const {PI,sin,cos,min,max}=Math;
  const pulse=(time,duration)=>sin(PI*min(1,max(0,time/duration)))**2;
  let wake=10, reel=10, flutter=10;
  const pull=new THREE.Vector3(), bow=new THREE.Vector3();
  const previousPull=new THREE.Vector3(), previousBow=new THREE.Vector3();
  let lastRipple=0;
  const yarn=[];
  RedThread.traverse(mesh=>{
    if (!mesh.isMesh) return;
    const p=mesh.geometry.attributes.position;
    const base=p.array.slice(), weight=new Float32Array(p.count);
    for(let i=0;i<p.count;i++){
      const f=min(1,max(0,p.getX(i)/.116));
      weight[i]=f*f*(3-2*f);
    }
    mesh.frustumCulled=false;
    yarn.push({p,base,weight});
  });
  function tap(key) {
    if(key==='Bobbin'||key==='RedThread') reel=0;
    else if(['Warp','Hem','Grain','Fold'].includes(key)) flutter=0;
    else wake=0;
  }
  // The cloth end and tangent at the reel are pinned. Dragging the thread
  // displaces the middle of the loop while the spool moves only its own end.
  function afterDrag() {
    pull.subVectors(Bobbin.position,home.get(Bobbin));
    bow.subVectors(RedThread.position,home.get(RedThread));
    const ripple=reel<2.13?reel:0;
    if(lastRipple===ripple && previousPull.equals(pull) && previousBow.equals(bow)) return;
    lastRipple=ripple;
    previousPull.copy(pull);
    previousBow.copy(bow);
    const tug=pulse(ripple,2.13);
    for(const {p,base,weight} of yarn){
      for(let i=0;i<p.count;i++){
        const k=3*i, f=weight[i], flow=sin(PI*f)*tug, pin=1-4*f*(1-f);
        p.setXYZ(i,base[k]+f*pull.x-pin*bow.x,
          base[k+1]+f*pull.y-pin*bow.y+flow*.005*sin(9*ripple-6*f),
          base[k+2]+f*pull.z-pin*bow.z+.018*flow);
      }
      p.needsUpdate=true;
    }
  }
  function update(t,dt,spread) {
    const old=flutter;
    wake+=dt; reel+=dt; flutter+=dt;
    if(old<.36 && flutter>=.36 && wake>2.1) wake=0;
    const bump=pulse(flutter,1.4), wave=bump*sin(10.8*flutter);
    const tug=pulse(reel,2.13);
    for(const o of Object.values(nodes)) o.position.copy(home.get(o));
    Warp.position.x-=.035*spread;
    Warp.position.z-=.038*spread;
    Warp.rotation.z=.034*wave;
    Hem.position.x-=.028*spread;
    Hem.position.z+=.061*spread+.027*bump;
    Hem.rotation.x=.23*wave;
    Hem.rotation.z=-.092*wave;
    Grain.position.z-=.037*spread;
    Grain.position.y+=.028*spread+.005*wave;
    Fold.position.z+=.023*spread;
    Fold.position.y-=.023*spread+.004*wave;
    fish.forEach((body,i)=>{
      // The red fish follows the other two after a short pause.
      const s=wake-[0,.22,.63][i], swim=pulse(s,1.79);
      const beat=sin(11.3*s), idle=sin(2.56*t-i*1.83);
      body.position.x-=(i===2?.025:.038)*swim;
      body.position.y+=.007*swim*beat+.00058*idle;
      body.position.z+=(.05+.027*i)*spread+.026*swim;
      body.rotation.z=.012*idle+.136*beat*swim;
      body.rotation.y=.23*swim;
      const tail=nodes[body.name+'Tail'];
      tail.rotation.z=.061*idle+.40*cos(11.3*s)*swim;
      tail.rotation.y=-.1*idle+.23*beat*swim;
    });
    // A tangent leaving the reel travels with its centre. The fixed stitch
    // stays in the quilt while the free section tightens in a shallow loop.
    const dx=tug*.028+.012*spread, dy=.018*tug, dz=.018*tug+.085*spread;
    Bobbin.position.x+=dx;
    Bobbin.position.y+=dy;
    Bobbin.position.z+=dz;
    Bobbin.quaternion.setFromAxisAngle(axis,-1.82*tug);
    afterDrag();
  }
  return {parts,actions,tap,update,afterDrag};
}
