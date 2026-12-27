// Game recordings. Each layer specifies gain, playback rate, time into the
// recording, duration and a delay from the gesture (in seconds).
const gestures = {
  ba:[
    ['Awning Lintel Minnows', ['awning',.45,1.16,.22,1.06],['cat',.37,1.1,0,.77,.48]],
    ['Tabby Shop', ['cat',.85,1,0,.84],['hand',.47,1.06,0,.3,.38]],
    ['Palm Stem',['toss',.88],['billow',.61,1.4,.18,.55,.11]]
  ],
  hai:[
    ['Whale Eye', ['jump',.9,1.18,.12,.81],['call',.27,1.31,.72,2.46,.04],
                  ['spray',.26,1.23,0,.58,.56],['water',.31,1.06,.01,.43,1.3]],
    ['Kerchief Peg',['hand',.72],['billow',.75,1.25,.15,.84,.08],['sticks',.59,1.28,.035,.23,.61]],
    ['Tide Current Undertow Backbone',['spray',.49,1.15,0,1.08],['water',.31,.89,0,.32,.06]],
    ['Fluke Flipper Rain Spray-1 Spray-2 Spray-3',['water',.51,1.34,0,.31],['glass_tap',.27,1.32,0,.35,.11]]
  ],
  song:[
    ['Boat Mainsail Foresail',['billow',.77,1.26,.17,.74],['horn',.63,1.1,.16,.91,.25],['pour',.21,1.35,.29,1.5,.35]],
    ['Sunset Flare Harbor',['glass_tap',.42,.88],['chimes',.64,.9,.1,1.55,.12]],
    ['China Path',['spoon',.7,1.1],['glass_tap',.34,1.21,0,.63,.13],['billow',.52,1.12,.18,.83,.46]]
  ],
  shang:[
    ['Railing Steps Backbone',['banister',.4],['iron_tap',.16,1.07,0,.43,.32],
                             ['board_soft',.36,1,0,.73,.99],['board_soft',.24,.91,0,.61,1.55]],
    ['Lamp Landing',['chimes',.72,1.15,.071,1.4],['board_soft',.25,1.08,0,.55,.99]],
    ['Nautilus Waves',['hollow',.27,1.11],['shell',.61,1.2,.07,1.93,.09]]
  ],
  liu:[
    ['Window East West Sail',['gate',.58,1.26,.07,.94],['sticks',.68,.94,.03,.26,.57],['water',.19,.85,0,.41,.78]],
    ['Ruler Home Wall Drawing Star',['pencil',.77,1.25,.03,1.19],['sticks',.71,1.19,.04,.22,1.23]],
    ['Sun Rays',['chimes',.72,1.16,.073,1.68],['toss',.65,.74]]
  ],
  lou:[
    ['Needlefish NeedlefishTail Silverfish SilverfishTail LittleRed LittleRedTail',
      ['water',.42,1.04,0,.25],['water',.36,1.21,0,.26,.22],['water',.35,.92,0,.32,.63]],
    ['Bobbin RedThread',['thread',.51,.96],['sticks',.64,.84,.04,.21,.73],['thread',.29,1.18,.02,.57,1.09]],
    ['Warp Hem Fold Grain',['hand',.75],['billow',.74,1.1,.16,1.04,.065],['fold',.7,1.16,.37,.48,.91]]
  ]
};
const common={
  split:[['toss',.76,.81],['sticks',.78,1.32,.043,.21,.16],['glass_tap',.28,1.17,0,.36,.25]],
  close:[['hand',.61,.91],['board_soft',.38,1.22,0,.4,.24]],
  rotate:[['toss',.81,.95],['paper_edge',.52,1.24,.025,.54]],
  stop:[['sticks',.71,.93,.04,.22]],
  reset:[['hand',.52,.91],['glass_tap',.34,.99,0,.48,.12]],
  turn:[['paper',.42,1.15,.055,.24]],
  touch:[['hand',.5,1.13,0,.24]],
  release:[['sticks',.74,1.03,.04,.19]],
  unlock:[['glass_tap',.43,1.12,0,.53]]
};
const mp3=new Set(['cat','call','horn','pencil']);
const storageKey='sea:letter-effects';
export function isQuiet(){
  try{return sessionStorage.getItem(storageKey)==='off'}catch{return false}
}
export function quietLetters(quiet){
  try{sessionStorage.setItem(storageKey,quiet?'off':'on')}catch{}
}

export function createFoley(slug,button){
  const routes=new Map(),samples=new Map(),live=new Set();
  const layers=gestures[slug];
  for(const [names,...fx] of layers)for(const name of names.split(' '))routes.set(name,fx);
  const voice=(key)=>routes.get(key)??common[key]??common.touch;
  let context,output,muted=isQuiet(),epoch=0,dragging=false,lastMotion=0;
  let decoder;
  function sample(name){
    if(!samples.has(name)){
      const file=name+(mp3.has(name)?'.mp3':'.wav');
      const url=new URL('../sound/'+file,import.meta.url);
      const task=fetch(url).then(r=>{
        if(!r.ok)throw Error(file+' '+r.status);
        return r.arrayBuffer();
      }).then(data=>{
        decoder??=new OfflineAudioContext(2,1,48000);
        return decoder.decodeAudioData(data);
      }).catch(error=>{
        samples.delete(name);
        console.warn('字模音效加载失败',file,error);
      });
      samples.set(name,task);
    }
    return samples.get(name);
  }
  function preload(){
    if(muted)return;
    for(const fx of [...routes.values(), ...Object.values(common)])for(const [name] of fx)sample(name);
  }
  function unlock(){
    if(muted||document.hidden||!window.AudioContext)return;
    if(!context){
      context=new AudioContext({latencyHint:'interactive'});
      output=context.createDynamicsCompressor();
      output.threshold.value=-10;output.knee.value=7;output.ratio.value=8;
      output.attack.value=.004;output.release.value=.18;
      output.connect(context.destination);
    }
    if(context.state==='suspended'||context.state==='interrupted')context.resume().catch(()=>{});
  }
  function cut(v){
    const t=context.currentTime;
    v.fade.gain.cancelScheduledValues(t);
    v.fade.gain.setTargetAtTime(0,t,.009);
    v.node.stop(t+.044);
    live.delete(v);
  }
  function hush(){
    ++epoch;
    for(const v of live)cut(v);
    dragging=false;
  }
  async function play(key,pan=0){
    if(muted||document.hidden)return;
    unlock();
    if(!context)return;
    const stamp=++epoch,when=context.currentTime,fx=voice(key);
    // A second gesture takes over the current sound, including unplayed echoes.
    for(const v of live)if(v.fx===fx || v.start>when || v.drag)cut(v);
    const buffers=await Promise.all(fx.map(([name])=>sample(name)));
    if(epoch!==stamp || muted || document.hidden || context.currentTime-when>.25)return;
    const t=context.currentTime;
    for(const [i,buf] of buffers.entries()){
      if(!buf)continue;
      const [,level,speed=1,skip=0,duration=buf.duration,delay=0]=fx[i];
      const start=t+delay,rate=speed*(.984+Math.random()*.032);
      const end=start+Math.min(duration,(buf.duration-skip)/rate);
      if(end-start<.01)continue;
      if(live.size>=8)cut(live.values().next().value);
      const node=context.createBufferSource(),amp=context.createGain(),fade=context.createGain();
      node.buffer=buf;node.playbackRate.value=rate;
      amp.gain.setValueAtTime(0,start);
      amp.gain.linearRampToValueAtTime(level,start+.004);
      amp.gain.setValueAtTime(level,end-Math.min(.143,(end-start)*.32));
      amp.gain.linearRampToValueAtTime(0,end);
      const field=context.createStereoPanner();
      field.pan.value=Math.max(-.52,Math.min(.52,pan));
      node.connect(amp).connect(fade).connect(field).connect(output);
      const v={node,fade,start,fx,drag:dragging};
      live.add(v);
      node.onended=()=>{live.delete(v);node.disconnect();amp.disconnect();fade.disconnect();field.disconnect()};
      node.start(start,skip);
      node.stop(end);
    }
  }
  // Short grains use the same materials as the action. A stopped hand leaves
  // no repeating loop. Fast pointer events share one grain.
  function slide(key,dx,dy){
    if(muted)return;
    const now=performance.now();
    if(dragging&&now-lastMotion<116)return;
    dragging=true;lastMotion=now;
    let hit='turn';
    if(key&&key!=='Backbone'){
      const name=voice(key)[0][0];
      const swatch={thread:'thread',gate:'gate',billow:'billow',water:'water',jump:'spray',
        spray:'spray',chimes:'chimes',glass_tap:'chimes',pencil:'pencil',awning:'awning',
        hand:'billow',hollow:'shell',toss:'paper',banister:'hand',cat:'hand',spoon:'hand'}[name]||'hand';
      const offset={billow:.28,gate:.21,chimes:.105,awning:.4,spray:.19,shell:.19}[swatch]||0;
      const gain={thread:.27,water:.23,spray:.24,hand:.44}[swatch]||.47;
      common.drag=[[swatch,gain,dx+dy>0?1.18:.97,offset,.157]];
      hit='drag';
    }
    play(hit,dx*2);
  }
  function release(key,cancel){
    if(!dragging)return;
    dragging=false;++epoch;
    for(const v of live)if(v.drag)cut(v);
    if(cancel)return;
    if(!key||key==='Backbone')return;
    if(key==='Whale'||key==='Eye')play('Whale');
    else if(slug==='hai'&&key!=='Peg'&&key!=='Kerchief')play('Rain');
    else if(key==='Lamp')play('Lamp');
    else if(key==='Tabby')play('Tabby');
    else if(key==='Railing')play('Railing');
    else if(key==='Nautilus')play('Nautilus');
    else play('release');
  }
  function sync(){
    button.setAttribute('aria-pressed',String(!muted));
    button.title=muted?'开启动作音效':'关闭动作音效';
    button.setAttribute('aria-label',button.title);
  }
  button.onclick=()=>{
    muted=!muted;
    quietLetters(muted);
    sync();
    if(muted)hush();
    else {unlock();preload();play('unlock')}
  };
  document.addEventListener('visibilitychange',()=>{if(document.hidden)hush()});
  window.addEventListener('pagehide',hush);
  window.addEventListener('blur',hush);
  sync();preload();
  return {unlock,play,slide,release,hush};
}
