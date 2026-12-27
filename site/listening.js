const sounds=[
  ['一楼','街口的橘猫','cat.mp3','bell.wav','sparrows.mp3'],
  ['二楼','风把被单吹鼓了','billow.wav','lane.mp3'],
  ['三楼','开饭的汽笛','horn.mp3','boil.mp3','spoon.wav'],
  ['四楼','扶手上的回声','banister.wav','chimes.wav','landing_air.wav'],
  ['五楼','那台红色座机','phone.mp3','pencil.mp3','paper.wav'],
  ['六楼','电扇旁的床单','fold.wav','fan.mp3']
];
const score=[
  ['封面','起风之前','cover.mp3'],['街角','铁皮涨潮','harbour.mp3'],['晾衣巷','海光','sea_light.mp3'],
  ['餐桌','出航','channel.mp3'],['傍晚','落日','setting.mp3'],['床边','你拉好那头','home.mp3'],['回浪','一针一线','sewn.mp3']
];
export function setUpSound(icon,notice) {
  const buttons = [...document.querySelectorAll('[data-sound]')];
  const trackList = document.querySelector('.tracks');
  const tabs = [...document.querySelectorAll('[data-side]')];
  const house = document.querySelector('#windows');
  const windows = sounds.map(([floor,title],i)=>{
    const b = document.createElement('button');
    b.setAttribute('aria-label','听'+floor+'的'+title);
    b.style.top=[84,68,56,41,28,14][i]+'%';
    b.style.setProperty('--lamp',[45,62,36,57,60,49][i]+'%');
    b.onclick=()=>{
      if(side!==0) list(0);
      trackList.children[i].click();
    };
    house.append(b);
    return b;
  });
  const rail = document.querySelector('#knock');
  let enabled=false, suspended=false, side=0, active=null, playing=[], timers=[], rhythm=[], echo=[];
  const sea=new Audio();
  sea.loop=true;
  sea.volume=.16;

  function quiet(){
    timers.forEach(clearTimeout);
    echo.forEach(clearTimeout);
    playing.forEach(a=>a.pause());
    playing=[];timers=[];echo=[];rhythm=[];
    windows.forEach(w=>w.classList.remove('lit','answered'));
    if(active){
      active.classList.remove('playing');
      active.setAttribute('aria-pressed',false);
      active.lastElementChild.outerHTML=icon('play');
      active=null;
    }
    sea.pause();
    window.dispatchEvent(new Event('sea:silence'));
  }
  function ambience(){
    if(enabled && !suspended && !document.hidden && !active){
      if(!sea.src) sea.src='./sound/sea.mp3';
      sea.play().catch(()=>{});
    }
  }
  function enable(value){
    enabled=value;
    buttons.forEach(b=>{
      b.setAttribute('aria-pressed',value);
      b.title=value?'关闭声音':'开启海风声';
      b.setAttribute('aria-label',b.title);
    });
    if(!value) quiet();
    else ambience();
  }
  function unmute(){
    if(!enabled) window.dispatchEvent(new Event('sea:unmute'));
  }
  window.addEventListener('sea:unmute',()=>enable(true));
  buttons.forEach(b=>b.onclick=()=>enabled?enable(false):unmute());
  document.addEventListener('visibilitychange',()=>document.hidden?quiet():ambience());
  window.addEventListener('pagehide',quiet);
  const sound = (file,volume)=>{
    if(!enabled || suspended || document.hidden) return;
    const audio=new Audio('./sound/'+file);
    playing.push(audio);
    audio.volume=volume;
    audio.play().catch(error=>{
      if(error.name!=='AbortError') notice('未能播放，点一下再试。');
    });
    return audio;
  };
  function track(b,files,index){
    const stop=active===b;
    quiet();
    if(stop) return ambience();
    unmute();
    sea.pause();
    active=b;
    windows[side===0 ? index : [1,0,1,2,2,5,5][index]].classList.add('lit');
    b.classList.add('playing');
    b.setAttribute('aria-pressed',true);
    b.lastElementChild.outerHTML=icon('pause');
    const finish=()=>{ quiet();ambience() };
    if(side===1){
      const music=sound(files[0],.72);
      if(music) music.onended=finish;
    }else{
      files.forEach((f,i)=>{
        if(i===0) sound(f,.8);
        else timers.push(setTimeout(()=>sound(f,i===1?.48:.68),i===1?590:2600));
      });
      timers.push(setTimeout(finish,8500));
    }
  }
  function list(i){
    side=i;
    tabs.forEach((tab,j)=>tab.setAttribute('aria-pressed',i===j));
    trackList.replaceChildren();
    (i===0?sounds:score).forEach(([floor,title,...files],index)=>{
      const b=document.createElement('button');
      b.className='track';
      b.setAttribute('aria-pressed','false');
      b.innerHTML='<small>'+floor+'</small><span>'+title+'</span>'+icon('play');
      b.onclick=()=>track(b,files,index);
      trackList.append(b);
    });
  }
  tabs.forEach((b,i)=>b.onclick=()=>{quiet();list(i);ambience()});
  list(0);
  function pulse(el,cls) {
    el.getAnimations().filter(a=>['answer','flash'].includes(a.animationName)).forEach(a=>a.cancel());
    el.classList.remove(cls);
    void el.offsetWidth;
    el.classList.add(cls);
  }
  const respond=()=>{
    const last=rhythm.at(-1);
    const intervals=rhythm.map(t=>t-rhythm[0]);
    intervals.push(last-rhythm[0]+560);
    rhythm=[];
    intervals.forEach((t,i)=>echo.push(setTimeout(()=>{
      const lastNote=i===intervals.length-1;
      pulse(windows[5],'answered');
      pulse(trackList.children[5],'answer');
      sound('board_soft.wav',lastNote?.38:.7);
    },t+425)));
  };
  rail.onclick=()=>{
    unmute();
    pulse(windows[3],'answered');
    if(active || side!==0) {quiet();list(0);ambience()}
    echo.forEach(clearTimeout);
    echo=[];
    playing=playing.filter(a=>!a.ended);
    pulse(rail,'hit');
    sound('iron_tap.wav',.68);
    rhythm.push(performance.now());
    if(rhythm.length===3) respond();
    else echo.push(setTimeout(respond,840));
  };
  return {
    get enabled(){return enabled},
    suspend(){suspended=true;quiet()},
    returnToPage(){suspended=false;ambience()}
  };
}
