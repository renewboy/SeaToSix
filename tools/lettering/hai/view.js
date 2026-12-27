import * as T from 'three';
import {createFoley} from '../../../site/hai/foley.js';
import { GLTFLoader } from 'three/addons/loaders/GLTFLoader.js';
import { RoomEnvironment } from 'three/addons/environments/RoomEnvironment.js';
import {createMotion as ba} from '../ba/motion.js';
import {createMotion as song} from '../song/motion.js';
import {createMotion as shang} from '../shang/motion.js';
import {createMotion as liu} from '../liu/motion.js';
import {createMotion as lou} from '../lou/motion.js';

const $ = id=>document.querySelector(id);
const canvas = $('canvas'), frame = $('#frame'), loading = $('#loading'), hint = $('#clue');
const reduced = matchMedia('(prefers-reduced-motion: reduce)');
const {sin,cos,exp,PI,min,max,abs} = Math;
const limit=(x,l,h)=>min(h,max(l,x));
const letters={
  ba:['把','一楼','铁皮涨潮','谁在篷下','摇尾巴？',ba],
  hai:['海','二楼','晾衣巷','一方手帕，','一头蓝鲸。',null],
  song:['送','三楼','有人把落日夹走了','青花碗里','驶出一艘船。',song],
  shang:['上','四楼','整栋楼是一枚海螺','敲敲扶手，','谁在应声？',shang],
  liu:['六','五楼','把墙往回翻二十年','推开窗，','我又长高了。',liu],
  lou:['楼','六楼','你拉好那头','牵住红线，','鱼就游起来。',lou]
};
const letter=new URLSearchParams(location.search).get('letter');
const slug=Object.hasOwn(letters,letter)?letter:'hai';
const [glyph,floor,chapter,first,second,build]=letters[slug];
document.title=glyph+' · '+chapter+' | 把海送上六楼';
$('.chapter').replaceChildren(floor,document.createElement('span'),chapter);
$('h1').replaceChildren(first,document.createElement('br'),second);
canvas.setAttribute('aria-label',glyph+'字立体模型，拖动空白处旋转，双指或滚轮缩放');
$('#still').alt=glyph+'字立体模型的正面';
for(const [name,[title,level,story]] of Object.entries(letters)){
  const a=document.createElement('a');
  a.href='?letter='+name;a.textContent=title;
  a.setAttribute('aria-label',title+'，'+level+' · '+story);
  if(slug===name) a.setAttribute('aria-current','page');
  $('nav').append(a);
}
if(window.frameElement?.id==='letter-model'){
  $('.back').onclick=e=>{
    e.preventDefault();
    window.frameElement.closest('dialog').close();
  };
  $('nav').onclick=e=>{
    const next=e.target.closest('a');
    if(!next||e.ctrlKey||e.metaKey||e.shiftKey||e.altKey)return;
    e.preventDefault();
    location.replace(next.href);
  };
}
const effects=createFoley(slug,$('#effects'));
let motion,buttons=[];
const clue='拖动空白处转动字身 · 双指或滚轮缩放';
const seaNames={'Spray-1':'水花','Spray-2':'水花','Spray-3':'水花',Rain:'三点水',Current:'小浪',Whale:'蓝鲸',Fluke:'尾鳍',Flipper:'胸鳍',Eye:'鲸眼',Tide:'横浪',Undertow:'回浪',Kerchief:'手帕',Peg:'木夹',Backbone:'字身'};
const spring=(k=150,damp=19)=>({x:0,v:0,goal:0,step(dt) {
  this.v+=(this.goal-this.x)*k*dt;
  this.v*=exp(-damp*dt);
  this.x+=this.v*dt;
}});
const state = {open:false,spin:false,yaw:-.126,pitch:.086,zoom:1};
const damp=(a,b,v,dt)=>a+(b-a)*(1-exp(-v*dt));
let scene,camera,renderer,root,model,controls;
let zoom=1,aspect=1,halfH=.222,scale=1,shift=0;
const parts={},cloth=[],drops=[],rest=new Map(), pointer=new T.Vector2(),ray=new T.Raycaster();
let active=null,dragging=null,pinch=0,spin=0,spinBase=0,focus='',messageClock=0;
const pointers=new Map();
const sep=spring(72,15),pull=spring(113,12),toward=spring(115,15),lift=spring(80,13);
const swell=spring(107,10),kick=spring(90,11),snap=spring(115,13),tail=spring(62,7);
let leap=50,now=0,last=0,raf=0;
const ease=t=>t*t*(3-2*t);
function status(text,duration=2.5){
  messageClock=now+duration;hint.textContent=text;
}
function reset(){
  state.yaw=-.126;state.pitch=.086;state.zoom=1;
  if(state.open) split();
  if(state.spin) stopSpin();
  resetDrag();
  effects.hush();effects.play('reset');
  motion?.reset?.();alignTurn();leap=50;status(clue);
}
function alignTurn(){
  root.rotation.y-=Math.round((root.rotation.y-state.yaw)/(2*PI))*2*PI;
}
function split(){
  state.open=!state.open;
  effects.play(state.open?'split':'close');
  sep.goal=state.open?1:0;
  state.yaw=state.open?.73:-.126;
  alignTurn();
  state.pitch=state.open?.20:.086;
  state.zoom=1;
  if(state.spin) stopSpin();
  $('#pieces').setAttribute('aria-pressed',state.open);
  $('#pieces span').textContent=state.open?'合起来':'拆开看';
  status(state.open?'拖动空白处，看看每一层的厚度':clue);
}
function stopSpin(){
  state.spin=false;
  $('#turn').setAttribute('aria-pressed','false');
  $('#turn span').textContent='转一圈';
}
function revolve(){
  effects.play(state.spin?'stop':'rotate');
  if(state.spin){stopSpin();return}
  state.spin=true;spin=0;spinBase=state.yaw;
  $('#turn').setAttribute('aria-pressed','true');
  $('#turn span').textContent='停住';
}
function fit(){
  const w=frame.clientWidth,h=frame.clientHeight;
  aspect=w/h;
  halfH=max(.222,.182/aspect);
  if(matchMedia('(orientation: portrait)').matches) halfH=max(.194,.17/aspect);
  renderer.setPixelRatio(min(2.35,devicePixelRatio));
  renderer.setSize(w,h,false);
}
function normalize(e){
  const r=canvas.getBoundingClientRect();
  pointer.set(2*(e.clientX-r.left)/r.width-1,1-2*(e.clientY-r.top)/r.height);
}
function selected(e){
  normalize(e);
  ray.setFromCamera(pointer,camera);
  let item=ray.intersectObject(model,true)[0]?.object;
  while(item && !parts[item.name])item=item.parent;
  return item?.name;
}
function distance(){
  const [a,b]=[...pointers.values()];
  return a&&b ? Math.hypot(a[0]-b[0],a[1]-b[1]):0;
}
function zoomTo(value){state.zoom=limit(value,.6,2.4)}
function resetDrag(cancel=true){
  if(active?.hinged)motion.release?.(cancel);
  if(active?.far)effects.release(active.key,cancel);
  if(dragging){dragging.x.goal=0;dragging.y.goal=0}
  pull.goal=0;toward.goal=0;lift.goal=0;tail.goal=0;
  active=null;dragging=null;
  canvas.dataset.cursor='grab';
}
function tap(key){
  if(!key)return;
  effects.play(key,parts[key]?.node.getWorldPosition(new T.Vector3()).x*2.7||0);
  if(motion){motion.tap(key);return}
  if(key==='Whale'||key==='Eye'){
    leap=0;tail.v=1.7;
    status('蓝鲸从横画里跃了出来');
  }else if(key==='Kerchief'||key==='Peg'){
    snap.v=9.8;pull.v=-11;lift.v=5.3;
    status('按住手帕下摆，向两边牵动');
  }else if(key==='Fluke'||key==='Flipper'){
    tail.v=4.65;kick.v=2.6;
  }else if(key.startsWith('Spray')||key==='Rain'){
    parts[key].y.v=1.5;
    spray(key,9,.075);
  }else{
    swell.v=1.0;kick.v=1.7;
    spray(key,15,.054);
    status('浪花沿着笔画游了过去');
  }
}
function namesForPart(key){return (motion?.parts??seaNames)[key]}
function input(){
  $('#pieces').onclick=split;$('#turn').onclick=revolve;
  $('#reset').onclick=reset;
  buttons.forEach(b=>b.onclick=()=>tap(b.dataset.pick));
  canvas.addEventListener('pointerdown',e=>{
    if(e.button!==0)return;
    effects.unlock();
    pointers.set(e.pointerId,[e.clientX,e.clientY]);
    canvas.setPointerCapture(e.pointerId);
    if(state.spin)stopSpin();
    if(pointers.size>1){resetDrag();pinch=distance();return}
    const key=selected(e)||'';
    active={key,id:e.pointerId,x:e.clientX,y:e.clientY,yaw:state.yaw,pitch:state.pitch,far:false};
    const handle=key==='Eye'?'Whale':key.replace(/Tail$/,'');
    dragging=parts[handle]??parts[key];
    if(dragging&&key!=='Backbone')status(namesForPart(key),1.3);
    canvas.dataset.cursor='grabbing';
  });
  canvas.addEventListener('pointermove',e=>{
    if(pointers.has(e.pointerId))pointers.set(e.pointerId,[e.clientX,e.clientY]);
    if(pointers.size>1){
      const next=distance();
      if(pinch>0 && next>0) zoomTo(state.zoom*next/pinch);
      pinch=next;
      return;
    }
    if(!active){
      const s=selected(e);
      canvas.dataset.cursor=!s||s==='Backbone'?'grab':'pointer';
      if(s!==focus){
        focus=s;buttons.forEach(b=>b.classList.toggle('hit',s===b.dataset.pick));
      }
      return;
    }
    if(e.pointerId!==active.id)return;
    const x=e.clientX-active.x,y=e.clientY-active.y;
    const size=frame.clientHeight;
    if(Math.hypot(x,y)>4)active.far=true;
    if(!active.far)return;
    const dx=x*2*scale/size,dy=-y*2*scale/size;
    effects.slide(active.key,dx,dy);
    if(!state.open&&motion?.drag?.(active.key,dx,dy)){
      active.hinged=true;
      return;
    }
    switch(active.key){
      case '':case 'Backbone':
        state.yaw=active.yaw+x*4.8/size;
        state.pitch=limit(active.pitch+y*3.6/size,-1.23,1.23);
        break;
      case 'Kerchief':
      case 'Peg':
        pull.goal=limit(dx/.055,-1.37,1.37);
        lift.goal=limit(dy/.045,-.68,1.24);
        toward.goal=limit(Math.hypot(dx,dy)*10,0,1);
        break;
      case 'Flipper':case 'Fluke':
        tail.goal=limit(dy*13,-.53,.53);break;
      default:
        const reach=state.open?.065:(motion?.028:.043);
        dragging.x.goal=limit(dx,-reach,reach);
        dragging.y.goal=limit(dy,-reach,reach);
    }
  });
  function release(e) {
    pointers.delete(e.pointerId);
    if(!active || e.pointerId!==active.id)return;
    const key=active.key;
    if(e.type==='pointerup'){
      if(!active.far)tap(key);
      else if(key==='Kerchief'||key==='Peg'){snap.v=2.55;kick.v=.97}
      else if(key==='Whale' && dragging.y.goal>.016)leap=0;
      else if(key.startsWith('Spray')||key==='Rain')spray(key,7,.052);
    }
    resetDrag(e.type!=='pointerup');
  }
  for(const event of ['pointerup','pointercancel','lostpointercapture'])canvas.addEventListener(event,release);
  canvas.addEventListener('pointerleave',()=>{focus='';buttons.forEach(b=>b.classList.remove('hit'))});
  canvas.addEventListener('wheel',e=>{e.preventDefault();zoomTo(state.zoom*exp(-e.deltaY*.0012))},{passive:false});
  canvas.addEventListener('dblclick',e=>{if(!selected(e))reset()});
  window.addEventListener('keydown',e=>{
    if(e.ctrlKey||e.metaKey||e.altKey)return;
    if(e.key.toLowerCase()==='m'&&!e.repeat)$('#effects').click();
    if(e.key==='Escape'||e.key==='0'){
      if(e.key==='0'||state.spin||state.open||active||state.zoom!==1) e.preventDefault();
      reset();
    }
    if(e.key==='ArrowRight')state.yaw+=.23;
    if(e.key==='ArrowLeft')state.yaw-=.23;
    if(e.key==='ArrowUp')state.pitch=max(-1.23,state.pitch-.2);
    if(e.key==='ArrowDown')state.pitch=min(1.23,state.pitch+.2);
    if(e.key==='+'||e.key==='=')zoomTo(state.zoom*1.18);
    if(e.key==='-')zoomTo(state.zoom/1.18);
  });
  window.addEventListener('blur',()=>{resetDrag();pointers.clear();tail.goal=0});
}
function spray(key,count,power){
  const at=parts[key].node.getWorldPosition(new T.Vector3());
  if(key==='Whale')at.add(new T.Vector3(.022,.024,.028));
  else if(key==='Tide')at.add(new T.Vector3(-.023,.008,.022));
  else if(key==='Undertow')at.add(new T.Vector3(.045,.014,.016));
  for(let i=0;i<count;i++){
    const p=drops.find(o=>!o.mesh.visible);
    if(!p)break;
    p.mesh.visible=true;
    p.mesh.position.copy(at);
    const a=(Math.random()-.5)*2.6;
    p.speed.set(Math.sin(a)*power*1.15,power*(1.2+Math.random()*1.5),Math.random()*.084);
    p.age=0;p.life=.58+Math.random()*.33;
    p.size=.00066+.0028*Math.random();
  }
}
function pullFabric(t,tilt,h){
  // All five materials (eyelets, running stitch and embroidered fish included)
  // share a continuous surface measured from the two jaws of the peg.
  for(const {mesh,base} of cloth){
    const p=mesh.geometry.attributes.position;
    for(let i=0;i<p.count;i++) {
      const x=base[3*i],y=base[3*i+1],z=base[3*i+2];
      const v=limit(-y/.069,0,1);
      const edge=v*v*(3-2*v);
      const fold=sin(142*x+8*v-t*3.2);
      const a=v*tilt+edge*fold*.05;
      const xx=x*(1-.18*h*v);
      p.setXYZ(i, xx*cos(a)-y*sin(a),xx*sin(a)+y*cos(a)+edge*(.00076*fold+h*.025),z+edge*(.0026*fold+h*.021+toward.x*.012));
    }
    p.needsUpdate=true;
    mesh.geometry.computeVertexNormals();
  }
}
function tick(timestamp){
  const dt=min(.033,(timestamp-last)/1000);last=timestamp;now+=dt;
  const old=leap;leap+=dt;
  if(now>=messageClock&&hint.textContent!==clue)hint.textContent=clue;
  if(state.spin){
    spin=min(spin+dt/6,1);state.yaw=spinBase+PI*2*ease(spin);
    if(spin===1)stopSpin();
  }
  for(const s of [sep,pull,lift,toward,swell,kick,tail,snap])s.step(dt);
  const u=limit(sep.x,0,1), t=reduced.matches?0:now;
  const sub=limit((leap-.1)/1.55,0,1);
  const swim=sin(PI*sub)**2;
  if(old<.64&&leap>=.64) spray('Whale',20,.075);
  if(old<1.35&&leap>=1.35){swell.v=.65;spray('Tide',9,.041)}
  root.rotation.y=damp(root.rotation.y,state.yaw,14,dt);
  root.rotation.x=damp(root.rotation.x,state.pitch,14,dt);
  zoom=damp(zoom,state.zoom,11,dt);
  const boost=1+.285*u;
  scale=halfH*boost/zoom;
  shift=aspect>1?.047:0;
  camera.left=-scale*(aspect+shift);camera.right=scale*(aspect-shift);
  camera.top=scale*1.03;camera.bottom=-scale*.97;camera.updateProjectionMatrix();
  if(motion) {
    motion.update(t,dt,u);
    for(const {node,x,y} of Object.values(parts)){
      x.step(dt);y.step(dt);
      node.position.x+=x.x;node.position.y+=y.x;
    }
    motion.afterDrag?.();
  } else animateSea(t,dt,u,swim,sub);
  plane.position.z=-.018-abs(sin(root.rotation.y))*.143-abs(sin(root.rotation.x))*.165-.111*u;
  shadow.opacity=.34*exp(9*(plane.position.z+.033));
  shadeRadius.value=.012-.063*plane.position.z;
  renderer.render(scene,camera);
  raf=requestAnimationFrame(tick);
}
function animateSea(t,dt,u,swim,sub){
  for(const [key,obj] of Object.entries(parts)){
    const {node,x,y}=obj;
    const b=rest.get(node);
    node.position.copy(b);
    x.step(dt);y.step(dt);
    node.position.x+=x.x;node.position.y+=y.x;
    node.rotation.set(0,0,0);
    switch(key){
      case 'Backbone':node.position.z-=.034*u;break;
      case 'Whale':
        node.position.x+=.023*u-.009*swim;
        node.position.y+=.047*u+.029*swim+.0021*sin(t*1.88);
        node.position.z+=.075*u+.009*swim+.002*sin(t*2.28+.4);
        node.rotation.z=.02*sin(2.26*t)+.174*sin(2*PI*sub)*swim+.026*pull.x;
        node.rotation.x=-.026*cos(t*1.63)-.05*swim;
        break;
      case 'Eye':
        node.scale.y=1-.92*Math.exp(-Math.pow((t%5.7-4.85)/.064,2));
        break;
      case 'Fluke':
        node.rotation.z=-.095*sin(t*2.38)-.31*sin(PI*sub*3)*swim-.22*kick.x-tail.x;
        node.rotation.x=.17*sin(2.99*t);
        node.position.x-=.022*u;
        break;
      case 'Flipper':
        node.rotation.z=.081*sin(3.28*t)+swim*.52-tail.x;
        node.rotation.y=.26*sin(t*2.19)+.15;
        node.position.z+=.037*u;break;
      case 'Peg':
        node.rotation.z=-.043*sin(2.3*t)+snap.x*.18+pull.x*.13;
        node.position.z+=.052*u;break;
      case 'Kerchief':
        node.position.z+=.051*u;
        node.rotation.z=.033*sin(t*1.62)+.013*pull.x;break;
      case 'Tide':case 'Undertow':case 'Current':{
        const n=key==='Tide'?1:key==='Current'?2:3;
        node.position.z+=(key==='Current'?.024:n==1?.088:.049)*u;
        node.position.x+=n===1?-.013*u:n===3?.022*u:-.054*u;
        node.position.y+=.0019*sin(t*2.01+n)+.073*swell.x-(n===3?.032:0)*u;
        node.rotation.z=.009*sin(t*1.6+n)+.075*swell.x;
        break;
      }
      default:{
        const i=Number(key.slice(-1))||4;
        node.position.z+=(.009+.012*i)*u;
        node.position.x-=.032*u;
        node.position.y+=.0038*sin(t*2.31-i)+.026*swim+.01*kick.x+(i<3?.024:0)*u;
        node.rotation.z=.049*sin(t*2.8+i)+.54*y.x;
      }
    }
  }
  pullFabric(t,.045*sin(t*2.33)+pull.x*.82+swim*.33,lift.x);
  for(const dot of drops) {
    if(!dot.mesh.visible)continue;
    dot.age+=dt;
    if(dot.age>dot.life){dot.mesh.visible=false;continue}
    dot.speed.y-=.45*dt;
    dot.mesh.position.addScaledVector(dot.speed,dt);
    dot.mesh.scale.setScalar(dot.size*sin(PI*dot.age/dot.life)**.65);
  }
}
let plane,shadow;
const shadeRadius={value:.012};
// Per-material diffuse corrections, compared to the front light pass.
const dyes={
  'Quilted cotton':[.736,.853,1.073], 'Apricot cord':[.65,.84,1.12],
  'Patina floss':[.84,.83,.94], 'Celadon floss':[.88,.86,.94],
  'Turned beech':[.56,.55,.59], 'Vermilion · satin stitch':[.75,.85,.91],
  'Turkey red cotton':[.76,.85,.89], 'Cinnabar':[.75,.84,.89],
  'Sea green · cypress':[.74,.65,.78], 'Limewash · old wall':[.76,.82,1.04],
  'Sunlight · amber':[.85,.78,.78], 'Poppy · gouache':[.84,.91,.92],
  'Vermilion · awning':[.89,.97,.98], 'Ecru · awning':[.84,.93,.99],
  'Tabby · brush marks':[.83,.8,.97], 'Underglaze · blue peony':[.8,.84,.94],
  '05 · Turquoise glass':[1,.69,.72], '23 · Lagoon':[1,.68,.74],
  '10 · Sea foam':[.8,.86,.97], '21 · Warm shell':[.79,.91,1.07],
  'Spiral · nacre':[.8,.89,1.02], 'Steps · glazed peacock':[.93,.78,.85],
  '09 · Mother of pearl':[.81,.92,1.06], 'Vitreous sunset':[.86,.86,.96]
};
const pigment=new Set(['Sea green · cypress','Poppy · gouache','Vermilion · awning','Tabby · brush marks',
  'Underglaze · blue peony','Vitreous sunset','05 · Turquoise glass','23 · Lagoon',
  'Steps · glazed peacock','Vermilion · satin stitch','Prussian blue · satin stitch',
  'Red stripe · sailcloth','Sunlight · amber','Poppy · chalk']);

async function start(){
  controls=[...document.querySelectorAll('button')];controls.forEach(b=>b.disabled=true);
  renderer=new T.WebGLRenderer({canvas,alpha:true,antialias:true,powerPreference:'high-performance'});
  renderer.shadowMap.enabled=true;
  renderer.shadowMap.type=T.PCFSoftShadowMap;
  renderer.outputColorSpace=T.SRGBColorSpace;
  renderer.toneMapping=T.NeutralToneMapping;renderer.toneMappingExposure=.98;
  camera=new T.OrthographicCamera(-.3,.3,.3,-.3,.01,3);
  camera.position.set(0,0,1.1);
  scene=new T.Scene();
  root=new T.Group();scene.add(root);
  const incoming=new GLTFLoader().loadAsync('./'+slug+'.glb?v=3');
  const studio=new RoomEnvironment();
  const source=new T.PMREMGenerator(renderer);
  scene.environment=source.fromScene(studio,.024).texture;
  scene.environmentIntensity=.66;
  source.dispose();studio.dispose();
  scene.add(new T.HemisphereLight(0xfff4e6,0x8eb6d6,.64));
  const key=new T.DirectionalLight(0xfff6e9,2.36);
  key.position.set(-.336,.468,1.25);
  key.castShadow=true;
  key.shadow.mapSize.set(2048,2048);
  Object.assign(key.shadow.camera,{left:-.33,right:.33,top:.33,bottom:-.33,near:.18,far:2.9});
  key.shadow.normalBias=.0004;key.shadow.bias=-.00013;
  scene.add(key);
  const rim=new T.DirectionalLight(0xb2eeff,1.36);rim.position.set(.86,.44,-.25);scene.add(rim);
  shadow=new T.ShadowMaterial({color:0x331e14,opacity:.28});
  shadow.onBeforeCompile=shader=>{
    // A wider penumbra for the distant desk than between ceramic pieces.
    shader.uniforms.shadeRadius=shadeRadius;
    shader.fragmentShader=shader.fragmentShader
      .replace('#include <shadowmask_pars_fragment>', `
        uniform float shadeRadius;
        float getShadowMask() {
          vec3 p=vDirectionalShadowCoord[0].xyz / vDirectionalShadowCoord[0].w;
          if(any(greaterThan(abs(p.xy-.5),vec2(.49)))) return 1.;
          float phi=6.283*fract(52.982*fract(dot(gl_FragCoord.xy,vec2(.06711,.00584))));
          vec2 d=vec2(cos(phi),sin(phi));
          float total=0.;
          for(int i=0;i<24;i++){
            float radius=shadeRadius*sqrt((float(i)+.5)/24.);
            total+=texture2DCompare(directionalShadowMap[0],p.xy+d*radius,p.z-.0005);
            d=mat2(-.73737,.67549,-.67549,-.73737)*d;
          }
          return total/24.;
        }`);
  };
  plane=new T.Mesh(new T.PlaneGeometry(1,1),shadow);
  plane.receiveShadow=true;scene.add(plane);
  const glb=await incoming;
  model=glb.scene.getObjectByName(slug[0].toUpperCase()+slug.slice(1));
  root.add(model);
  if(build) motion=build(model,T);
  const names=motion?.parts??seaNames;
  const actions=motion?.actions??[['Whale','碰鲸背'],['Kerchief','牵手帕'],['Tide','拨海浪'],['Spray-2','弹水滴']];
  for(const [key,label] of actions){
    const b=document.createElement('button');
    b.dataset.pick=key;b.textContent=label;
    $('#parts').append(b);buttons.push(b);
  }
  for(const name of Object.keys(names)){
    const node=model.getObjectByName(name);
    rest.set(node,node.position.clone());
    parts[name]={node,x:spring(159,16),y:spring(159,16)};
  }
  const coated=new Set();
  model.traverse(mesh=>{
    if(!mesh.isMesh)return;
    mesh.castShadow=true;mesh.receiveShadow=true;
    if(parts.Kerchief?.node.getObjectById(mesh.id)) {
      const base=mesh.geometry.attributes.position.array.slice();
      cloth.push({mesh,base});mesh.frustumCulled=false;
    }
    const mat=mesh.material;
    if(coated.has(mat))return;
    coated.add(mat);
    if(mat.map)mat.map.anisotropy=8;
    const dye=dyes[mat.name];
    if(dye)mat.color.multiply(new T.Color(...dye));
    // Keep the material's specular reflection separate from the dyed pigment.
    if(pigment.has(mat.name)) {
      mat.onBeforeCompile=shader=>{
        shader.fragmentShader=shader.fragmentShader.replace('#include <map_fragment>',`
          #include <map_fragment>
          float value = dot(diffuseColor.rgb,vec3(.2126,.7152,.0722));
          diffuseColor.rgb = mix(vec3(value),diffuseColor.rgb,.84);
        `);
      };
    }
  });
  const dot=new T.SphereGeometry(1,13,10);
  const bubble=new T.MeshPhysicalMaterial({color:0x8becea,clearcoat:.7,metalness:.11,roughness:.19});
  for(let i=0;!motion&&i<42;i++){
    const mesh=new T.Mesh(dot,bubble);mesh.visible=false;scene.add(mesh);
    drops.push({mesh,speed:new T.Vector3()});
  }
  fit();input();
  new ResizeObserver(fit).observe(frame);
  document.addEventListener('visibilitychange',()=>{
    cancelAnimationFrame(raf);
    if(!document.hidden)raf=requestAnimationFrame(tick);
  });
  controls.forEach(b=>b.disabled=false);
  loading.hidden=true;
  tick(performance.now());
}
start().catch(error=>{
  console.error(error);
  loading.hidden=true;
  const still=$('#still');still.src='./'+slug+'.webp';still.hidden=false;
  hint.textContent='此浏览器无法显示三维互动，当前为 Blender 渲染图。';
});
