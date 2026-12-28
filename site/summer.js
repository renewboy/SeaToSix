import { quietLetters, isQuiet } from './hai/foley.js?v=5';
import { lightTitle } from './title.js?v=apricot';
import { embroider } from './linen.js';
import { initAtelier } from './atelier/atelier.js';
import { setUpSound } from './listening.js';
import { makePostcard, stitchJourney } from './postcard.js';

const $ = s => document.querySelector(s);
const $$ = s => [...document.querySelectorAll(s)];
const icon = id => '<svg aria-hidden="true"><use href="#'+id+'"/></svg>';
const reduced = matchMedia('(prefers-reduced-motion: reduce)');
const film = $('#film'), video = $('#film video'), game = $('#game'), map = $('#map');
const landing = $('#handkerchief');
const flip = embroider(landing);
lightTitle($('h1')).catch(()=> $('h1').classList.remove('live'));
const floors = [
  null,
  ['铁皮涨潮','铁皮上的浪',15.57,84, '杂货铺门前的浪没有退。<br>橘猫在等你掀起第一片铁皮。',0],
  ['晾衣巷','晾衣巷的鲸',22.3,67.4,'鲸鱼只能在布里游泳。<br>可是今天，有人收走了一张床单。',1],
  ['有人把落日夹走了','碗里的船',31.2,54.8,'一束金光落进碗里。<br>一艘小船从青花瓷上驶了出来。',3],
  ['整栋楼是一枚海螺','楼道回声',43.23,42.2,'把耳朵贴近扶手，轻轻敲几下。<br>整栋楼都在听。',3],
  ['把墙往回翻二十年','二十年前',50.53,29.6,'从同一扇窗望出去，<br>小时候的大海离家更近一些。',2],
  ['你拉好那头','窗边的风',56.6,17,'外婆收回了晒暖的床单。<br>她捏着一角，给你留了另一角。',4]
];
const numbers = '〇一二三四五六';
const nameOf = i => numbers[i]+'楼';
const closing=2507/30;
const chapters=[...floors.slice(1).map(f=>[f[1],f[2]]),['一朵浪上楼',closing]];
const timecode = t => '0'+Math.floor(t/60)+':'+String(Math.floor(t%60)).padStart(2,'0');
let noticeTimer;
function notice(text) {
  const message = $('#notice');
  clearTimeout(noticeTimer);
  message.textContent = text;
  message.classList.add('on');
  noticeTimer = setTimeout(()=>message.classList.remove('on'),2500);
}
function show(dialog) {
  menu(false);
  if (!dialog.open) dialog.showModal();
}
function menu(open) {
  $('#bar').classList.toggle('expanded',open);
  $('#hamburger').setAttribute('aria-expanded',open);
  $('#hamburger').setAttribute('aria-label',open?'收起目录':'打开目录');
}
// Preserve a paused journey while the player handles a letter.
const sculpture=$('#sculpture');
$('.glyphs').onclick=e=>{
  const link=e.target.closest('a');
  if(!link||e.ctrlKey||e.metaKey||e.shiftKey||e.altKey)return;
  e.preventDefault();
  const model=document.createElement('iframe');
  model.id='letter-model';
  model.title='把海送上六楼 · 立体片名';
  model.src=link.href;
  sound.suspend();
  show(sculpture);
  sculpture.replaceChildren(model);
  model.focus();
};
sculpture.onclose=()=>{
  sculpture.replaceChildren();
  sound.returnToPage();
};
const hamburger = $('#hamburger');
hamburger.onclick = event => {
  const open = hamburger.getAttribute('aria-expanded') === 'false';
  menu(open);
  if (open && event.detail === 0) $('#links button').focus();
};
document.addEventListener('click',event=>{
  if (!event.target.closest('#hamburger')) menu(false);
  const close = event.target.closest('[data-close]');
  if(close) close.closest('dialog').close();
  if(event.target instanceof HTMLDialogElement && event.target!==game && event.target!==film){
    const r=event.target.getBoundingClientRect();
    if(event.clientX<r.left || event.clientX>r.right || event.clientY<r.top || event.clientY>r.bottom) event.target.close();
  }
});
document.onkeydown = e => {
  if (e.key==='Escape' && hamburger.getAttribute('aria-expanded') === 'true') {
    if ($('#links').contains(document.activeElement)) hamburger.focus();
    menu(false);
  }
  if (map.open && !film.open && !$('#restart').open && ['ArrowUp','ArrowDown'].includes(e.key)){
    e.preventDefault();
    selectFloor(selected+(e.key==='ArrowUp'?1:-1));
  }
};
const profile = $('meta[name="bilibili-video"]').content.trim();
if (profile) {
  const link = $('.bilibili');
  link.href = profile;
  link.removeAttribute('aria-disabled');
  link.insertAdjacentHTML('beforeend',icon('open'));
}

const bar = $('#bar');
const anchor = new IntersectionObserver(entries=>{
  for(const e of entries) if(e.isIntersecting) {
    $$('#links a').forEach(a=>a.toggleAttribute('aria-current',a.hash==='#'+e.target.id));
  }
},{rootMargin:'-20% 0px -65% 0px'});
$$('main>section').forEach(s=>anchor.observe(s));
const topSentinel = document.createElement('span');
topSentinel.style.cssText='position:absolute;top:0;left:0;height:32px;width:1px';
$('#home').append(topSentinel);
new IntersectionObserver(([e])=>bar.classList.toggle('lifted', !e.isIntersecting)).observe(topSentinel);

let turned=false;
const knots=$('.knots');
// Keep the text and lock symbols visible until the stitched artwork is ready.
function embroiderLabels(group, file) {
  const sheet = new Image();
  sheet.onload=()=>{
    group.style.setProperty('--stitches','url("'+sheet.src+'")');
    group.classList.add('stitched');
  };
  sheet.src='./media/'+file+'.webp';
}
embroiderLabels(knots,'story-stitches');
embroiderLabels($('.pins'),'floor-stitches');
const sites=[['鲸影',74,20],['小城',63,69],['角色',24,17],['回声',20,41],['创作',37,80]];
for(const [i,[label,x,y]] of sites.entries()){
  const button=document.createElement('button');
  button.style.left=x+'%';
  button.style.top=y+'%';
  button.style.setProperty('--cell',i*100/(sites.length-1)+'%');
  button.innerHTML='<span>'+label+'</span>';
  button.onclick=()=>{
    $('#at-tab-'+i).click();
    $('#atelier').scrollIntoView();
    $('#at-tab-'+i).focus({preventScroll:true});
  };
  knots.append(button);
}
$('#reverse').onclick=()=>{
  turned=!turned;
  flip(turned);
  knots.hidden=!turned;
  landing.setAttribute('aria-label',turned?'看手帕背后的制作故事':'展开刺绣手帕，探索六层楼');
  $('#reverse span').textContent=turned?'翻回正面':'翻到背面';
  $('#unfold').innerHTML=turned?icon('open')+'看幕后工作室':icon('open')+'展开手帕';
};
function explore() {
  if(turned) $('#atelier').scrollIntoView();
  else showMap();
}
landing.onclick=explore;
$('#unfold').onclick=explore;
$('#links [data-map]').onclick=$('#bay [data-map]').onclick=()=>showMap();
$('.spark').onclick=()=>$('#home').scrollIntoView();
$('#show-credits').onclick=()=>show($('#credits'));
$('#share-page').onclick=()=>{
  show($('#share'));
  $('#url').value=location.href;
  $('#url').select();
};
$('#copy-url').onclick=async()=>{
  $('#url').select();
  try {
    if (navigator.clipboard) await navigator.clipboard.writeText($('#url').value);
    else if(!document.execCommand('copy')) throw Error();
    $('#share').close();
    notice('链接已复制');
  } catch { $('#copy-url').textContent='请复制选中的网址'; }
};

const sound=setUpSound(icon,notice);
for(const b of $$('[data-sound]'))b.addEventListener('click',()=>quietLetters(!sound.enabled));
// Only the homepage's explicitly enabled soundscape responds to hover.
const touches=['awning.wav','water.wav','spoon.wav','banister.wav','gate.wav','thread.wav'];
let hoverAudio,hoverAt=-1000;
$$('.glyphs a').forEach((link,i)=>link.addEventListener('pointerenter',e=>{
  if(e.pointerType!=='mouse'||!sound.enabled||isQuiet()||performance.now()-hoverAt<350)return;
  hoverAt=performance.now();
  hoverAudio?.pause();
  hoverAudio=new Audio('./sound/'+touches[i]);
  hoverAudio.volume=[.24,.26,.44,.18,.32,.23][i];
  hoverAudio.play().catch(()=>{});
}));
window.addEventListener('sea:silence',()=>hoverAudio?.pause());
initAtelier($('#atelier'), {playFilm,sound:()=>sound.enabled});
function playFilm(n){
  if(!video.getAttribute('src')) video.src=video.dataset.src;
  const loop=$('.scene video');
  if(loop && !loop.paused){loop.dataset.resume='yes'; loop.pause()}
  show(film);
  sound.suspend();
  $('.last').hidden=true;
  video.hidden=false;
  const position=n ? chapters[n-1][1] : 0;
  video.onloadedmetadata=null;
  if (video.readyState) video.currentTime=position;
  else video.onloadedmetadata=()=>{ video.currentTime=position };
  video.play().catch(()=>{ /* Playback controls remain visible on restricted devices. */ });
}
for (const strip of $$('.reels')) strip.innerHTML = chapters.map(([name,at],i)=>
  '<button data-film="'+(i+1)+'"><small>'+timecode(at)+'</small><b>'+name+'</b></button>').join('');
document.addEventListener('click',event=>{
  const filmLink=event.target.closest('[data-film]');
  if(filmLink) playFilm(Number(filmLink.dataset.film));
  else if(event.target.closest('[data-launch]')) play();
});
video.ontimeupdate=()=>{
  const section=1+chapters.findLastIndex(([,time])=>time<=video.currentTime);
  $$('.film-links .reels button').forEach((b,i)=>b.toggleAttribute('aria-current',i+1===section));
};
video.onended=()=>{
  video.hidden=true;
  $('.last').hidden=false;
  if(document.fullscreenElement===video) document.exitFullscreen();
};
film.onclose=()=>{
  video.pause();
  const loop=$('.scene video');
  if(map.open && loop?.dataset.resume){
    delete loop.dataset.resume;
    loop.play().catch(()=>{});
  }
  if(!game.open) sound.returnToPage();
};

function highest(){
  const bits=window.SeaNeedle.read();
  if((bits&0x3fffff)===0x3fffff) return 6;
  for(let i=6;i>1;i--) if (bits & (1<<(21+i))) return i;
  return 1;
}
let selected=1;
// One stitch for each picture in the sampler. Each point belongs to an
// object in the embroidery, independent of the current floor selection.
const glints=[
  [59,88],[56,75],[84,80],[63,82],[23,31],[39,68],[35,79],[52,64],
  [70,54],[59,53],[11,56],[28,65],[71,45],[76,39],[65,31],[76,26],
  [74,21],[66,15],[65,17],[77,11],[41,26],[72,84]
];
function showStitches(){
  const bits=window.SeaNeedle.read(), sheet=$('.map-art');
  sheet.querySelectorAll('.gold-thread').forEach(e=>e.remove());
  glints.forEach(([x,y],i)=>{
    if(!(bits & (1<<i))) return;
    const glint=document.createElement('i');
    glint.className='gold-thread';
    glint.style.cssText='left:'+x+'%;top:'+y+'%;animation-delay:-'+i*.83+'s';
    sheet.append(glint);
  });
}
$('.pins').innerHTML=floors.slice(1).map((f,i)=>
  '<button style="top:'+f[3]+'%;--cell:'+i*100/(floors.length-1)+'%" data-select="'+(i+1)+'"><span></span></button>').join('');
for(const b of $$('.pins button')) b.onclick=()=>selectFloor(Number(b.dataset.select));
$('#above').onclick=()=>selectFloor(selected+1);
$('#below').onclick=()=>selectFloor(selected-1);
function showMap(){
  show(map);
  showStitches();
  selectFloor(highest());
}
function showScene(n) {
  const names=['','提起卷闸门','牵着鲸游过去','送小船出海','沿着回声上楼','翻动旧时光','抬起床单'];
  const scene=$('.scene');
  scene.innerHTML='<video muted loop playsinline preload="metadata" poster="media/'+n+'.webp" aria-label="'+floors[n][0]+'" src="media/view-'+n+'.mp4"></video>'+
    '<div class="scrub"><button aria-label="播放或停住这一幕"></button><label>'+names[n]+'<input aria-label="左右拖动，'+names[n]+'" type="range" min="0" max="1000" value="0"></label></div>';
  const clip=scene.querySelector('video');
  const range=scene.querySelector('input');
  const toggle=scene.querySelector('button');
  function update(){
    toggle.innerHTML=icon(clip.paused?'play':'pause');
    toggle.title=clip.paused?'接着播放':'在这里停住';
  }
  toggle.onclick=()=>clip.paused ? clip.play().catch(update) : clip.pause();
  range.oninput=()=>{
    clip.pause();
    if (clip.duration) clip.currentTime=(clip.duration-.04)*range.valueAsNumber/1000;
  };
  clip.ontimeupdate=()=>{
    if(!clip.paused && clip.duration) range.value=clip.currentTime*1000/clip.duration;
  };
  clip.onplaying=clip.onpause=update;
  update();
  if(!reduced.matches) clip.play().catch(update);
}
function selectFloor(n){
  if(n<1||n>6) return;
  selected=n;
  const allowed=highest(), f=floors[n];
  const locked=n>allowed;
  for(const b of $$('.pins button')){
    const i=Number(b.dataset.select);
    b.classList.toggle('locked',i>allowed);
    b.setAttribute('aria-pressed',i===n);
    b.setAttribute('aria-label',nameOf(i)+(i>allowed?'，尚未解锁':'，'+floors[i][0]));
    b.firstElementChild.innerHTML=i>allowed?icon('lock'):numbers[i];
  }
  $('#below').disabled=n===1;
  $('#above').disabled=n===6;
  $('.place-nav strong').textContent=nameOf(n)+(locked?'':' · '+f[0]);
  $('.scene video')?.pause();
  if(locked){
    $('.scene').innerHTML='<img src="./media/back.webp" alt=""><span class="lock-sign">'+icon('lock')+'</span>';
    $('.hint').innerHTML='这扇窗还没有打开。<br>先走完'+nameOf(n-1)+'，再来这里。';
    $('.choices').innerHTML='<button class="enter">'+icon('wind')+'去'+nameOf(allowed)+'</button>';
  }else{
    showScene(n);
    $('.hint').innerHTML=f[4];
    $('.choices').innerHTML='<button class="enter">'+icon('wind')+'去这一层玩</button>'+
      '<button data-film="'+n+'">'+icon('play')+'看片段 '+timecode(f[2])+'</button>'+
      '<button class="journal-link">读创作手记 '+icon('next')+'</button>';
    $('.journal-link').onclick=()=>{
      map.close();
      note(f[5]);
      $('#journal').scrollIntoView();
    };
  }
  $('.enter').onclick=()=>play(locked?allowed:n);
}
map.onclose=()=>{$('.scene').replaceChildren()};
window.addEventListener('sea:stitches',()=>{
  if(map.open){
    showStitches();
    selectFloor(selected);
  }
});

// Keep one canvas for the life of this visit. Only an explicit new start
// replaces the journey. A paused tab keeps its drawings, route and timing.
let frame, entry=0, send, pending=false, paused=false, post=null, lastPosted=null, nextTrip=0;
function relabel(){
  $$('[data-launch]').forEach(b=>{
    if(b.querySelector('b')) b.querySelector('b').textContent=paused?'继续游戏':'开始游戏';
    else b.firstChild.data=paused?'继续游戏':'开始游戏';
  });
}
function play(index,consent=false) {
  if (typeof index==='number' && index>highest()) return;
  if (paused && index!==undefined && !consent) {
    nextTrip=index;
    show($('#restart'));
    return;
  }
  for(const d of [$('#restart'),film,map,$('#postcard')]) if(d.open) d.close();
  video.pause();
  sound.suspend();
  show(game);
  const resume=paused && index===undefined;
  if(!resume) entry=index??1;
  pending=!resume;
  paused=false;
  if(!frame){
    frame=document.createElement('iframe');
    frame.title='把海送上六楼';
    frame.allow='autoplay; fullscreen';
    frame.src='./play.html'+new URL(import.meta.url).search;
    game.append(frame);
  }else if(send){
    send(resume?'resume':'play:'+entry);
    pending=false;
  }
  frame.focus();
}
function leave(finished=false) {
  if(!game.open) return;
  send?.('pause');
  paused=!finished;
  game.close();
  sound.returnToPage();
  relabel();
  if(post && post!==lastPosted) showPostcard();
}
window.SummerGame={
  start(){
    pending=false;
    return entry<=highest()?entry:0;
  },
  ready(listener){
    send=listener;
    // JavascriptBridge can be inside its own registration call here.
    setTimeout(()=>{
      if(!game.open) send('pause');
      else if(pending) send('play:'+entry);
      pending=false;
      if(game.open) frame.focus();
    },0);
  },
  leave(){leave()},
  home(){
    // Keep the in-game cover and its sea camera available between trips.
    if(post && post!==lastPosted) leave(true);
  },
  postcard(data){
    post=data;
    const route=$('#stitched-route');
    const ctx=route.getContext('2d');
    ctx.setTransform(2,0,0,2,0,0);
    ctx.clearRect(0,0,818,654);
    stitchJourney(ctx,post);
    $('.post-open').hidden=false;
  }
};
game.oncancel=e=>{e.preventDefault();leave()};
$('#start-over').onclick=()=>play(nextTrip,true);
function showPostcard(){
  lastPosted=post;
  show($('#postcard'));
  makePostcard(post,$('#postcard'));
}
$('.post-open').onclick=showPostcard;

const notes=[
  {short:'一朵浪',title:'海浪能离开水吗？',floor:1,
   text:['最早摆在桌上的有六个游戏构想。有一把永远等着弹反的剑，也有一座先听见声音、才长出街道的城市。第二个，叫《把海送上六楼》。',
     '海水退下去，浪却留在了卷闸门上。只要接受这一件怪事，后面的路就好走了。铁皮会起伏，衬衫会鼓起来，汤勺里一道晃动的亮光也能把浪送上楼。',
     '可到了六楼，谁来接它呢？'],
   images:[['1','一楼，浪留在了铁皮上'],['ship','三楼，小船开进了一碗汤']],link:'看浪上岸'},
  {short:'一块手帕',title:'一头鲸，怎么穿过一块手帕？',floor:2,
   text:['这栋楼从二楼开始搭。最早能玩的那一段，只有一条晾衣巷。巷子里有头很大的鲸，它游不过去的地方，只有半米宽。',
    '试着把手帕拉到一半，停住。布边还在动，鲸停在了缺口前。你松开一边，它就等。两边搭上，它才接着游。',
    '一张画里的鲸可以一直游。游戏里的这头，还得学会等人。'],
   compare:['today','early','晾衣巷实机','第一版实机'],split:77,sketch:2,link:'看鲸穿过手帕'},
  {short:'一根电线',title:'“这根线悬空了。”',floor:2,
   text:['第一轮看图时，一根没接到墙上的电线被圈了出来。沿着线去找另一头，目光又落在了水管、细小的金属管卡、邻居窗台上的花盆。',
   '海风吹过同一条巷子，有人家的落水管晒褪了色，有人刚补过漆。阳台拐角的一排瓷砖，要能沿着墙数到背面去。','站在晾衣绳旁边，向海的方向望。住在这里的人一个也没露面。你会认出哪一户？'],
   compare:['old-street','street','最初的街道','今天的街道'],link:'听听窗外的海'},
  {short:'三条鱼',title:'慢点儿，还有一条呢。',floor:4,
   text:['两条银鱼先走。小一点的那条尾巴有点歪，出发总要晚半拍。','布一抖就能送走两条鱼。第三条留在原地，给你一个机会，回过头来看看它。','这点迟疑也写进了声音里。两声靠得很近，空出一口气，再轻轻响一下。到楼道里，演奏的手就交给你了。'],
   images:[['fish','床头画里，一条红鱼落在后面'],['4','眼睛也能听见的楼道']],link:'听楼上的回应'},
  {short:'另一头',title:'外婆在另一头',spoiler:true,floor:6,
   text:['整趟路上，你一直在把两样相隔很远的东西拉到一起。两块布，两片倒影，两个夏天。最后，只剩下床单的两角。','外婆在床沿上敲的是你在四楼敲过的那几下。连你中间犹豫了多久，她都记住了。','小时候，外婆抖一抖床单，就能给我一片海。现在，轮到我了。'],
   images:[['sketch-6','六楼的场景概念图'],['6','你拉好那头 · 实机']],link:'看看外婆的手'}
];
let currentNote=0;
$('.notes').innerHTML=notes.map(n=>'<button>'+n.short+'</button>').join('');
$$('.notes button').forEach((b,i)=>b.onclick=()=>note(i));
$('#prev-note').onclick=()=>page(-1);
$('#next-note').onclick=()=>page(1);
function page(step){
  note(currentNote+step);
  $('.notes').scrollIntoView({block:'start'});
}
function note(which, reveal=false) {
  currentNote=which;
  $$('.notes button').forEach((b,i)=>b.setAttribute('aria-pressed',i===which));
  $('#prev-note').disabled=which===0;
  $('#next-note').disabled=which===notes.length-1;
  const item=notes[which], photo=$('#keepsake'), article=$('#writing');
  if(item.spoiler && !reveal){
    photo.innerHTML='<figure><div class="photos"><img loading="lazy" src="./media/sketch-4.webp" alt="楼梯间的场景概念图"></div><figcaption>四楼，整栋楼是一枚海螺 · 概念图</figcaption></figure>';
    article.innerHTML='<h3>门后还有一篇手记。</h3><p>这里会讲到六楼的结尾。可以先上楼，等回来的时候再读。</p><button class="thread-link">展开含剧透的手记</button>';
    article.querySelector('button').onclick=()=>note(which,true);
    return;
  }
  article.innerHTML='<h3>'+item.title+'</h3>'+item.text.map(t=>'<p>'+t+'</p>').join('')+
    '<button class="thread-link" data-film="'+item.floor+'">'+icon('play')+item.link+'</button>';
  function present(index=0){
    const toggle=(text,action)=>{
      const b=document.createElement('button');
      b.textContent=text;
      b.onclick=action;
      photo.querySelector('figcaption').append(b);
    };
    if(item.compare && !index){
      const [left,right,a,b]=item.compare;
      photo.innerHTML='<figure><div class="photos"><img loading="lazy" src="media/'+left+'.webp" alt="'+a+'"><img loading="lazy" src="media/'+right+'.webp" alt="'+b+'"><output></output>'+
        '<input class="slider" aria-label="拖动分界线对照两次实机" type="range" min="0" max="100" value="'+(item.split??50)+'"></div><figcaption><span>'+a+'　↔　'+b+'</span></figcaption></figure>';
      const slider=photo.querySelector('input');
      slider.oninput=()=>slider.parentElement.style.setProperty('--split',slider.value+'%');
      slider.oninput();
      if(item.sketch) toggle('看概念图',()=>present(1));
    }else{
      const [img,label]=item.sketch?['sketch-2','晾衣巷 · 场景概念图']:item.images[index];
      photo.innerHTML='<figure><div class="photos"><img loading="lazy" src="media/'+img+'.webp" alt="'+label+'"></div><figcaption>'+label+'</figcaption></figure>';
      toggle(item.sketch?'回到实机':index?'上一张':'下一张',()=>present(index?0:1));
    }
  }
  present();
}
note(0);
function openClosing(){
  if(location.hash!=='#closing')return;
  show(film);
  sound.suspend();
  $('.last').hidden=true;
  video.hidden=false;
  video.pause();
  video.preload='auto';
  video.removeAttribute('poster');
  video.onloadedmetadata=()=>{video.currentTime=closing};
  video.src=video.dataset.src;
  film.addEventListener('close',()=>{
    if(location.hash==='#closing')history.replaceState(null,'',location.pathname+location.search+'#cinema');
  },{once:true});
}
window.addEventListener('hashchange',openClosing);
openClosing();
