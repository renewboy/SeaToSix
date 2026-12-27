const routes={wire:'麻雀',fruit:'橘子',awning:'雨棚',wheels:'车铃'};
const threadAt={wire:255,fruit:70,awning:186,wheels:135};

// The drawing lives in the same 1200 × 1200 coordinate system as the wall.
function sewSketch(c, sketch, x, y, size) {
  c.save();
  c.translate(x,y);
  c.beginPath();c.rect(0,0,size,size);c.clip();
  c.scale(size/1200,size/1200);
  c.lineCap=c.lineJoin='round';
  for(const {color,dots} of sketch) {
    if(!dots.length) continue;
    c.strokeStyle='#'+color;
    c.lineWidth=16;
    c.beginPath();
    c.moveTo(dots[0],dots[1]);
    c.lineTo(dots[0]+.1,dots[1]);
    for(let i=2;i<dots.length;i+=2) c.lineTo(dots[i],dots[i+1]);
    c.stroke();
  }
  c.restore();
}

export function stitchJourney(c, m){
  c.save();
  c.translate(409,327);
  c.lineWidth=4;c.lineCap='round';c.strokeStyle='#ab2c1a';c.fillStyle='#ffedae';
  c.setLineDash([8,6]);
  c.beginPath();
  if(m.routes.length) {
    c.moveTo(-346,207);
    m.routes.forEach((route,i)=>{
      const x=-308+76*i;
      c.bezierCurveTo(x-8,276,x+74,threadAt[route],x+118,227);
    });
    c.quadraticCurveTo(16,213,86,215);
  }
  if(m.whale) {
    c.moveTo(-177,116);
    c.bezierCurveTo(-297,148,-377,34,-352,-58);
    const dive=m.whale==='down';
    c.bezierCurveTo(-251,dive?34:-241,-101,dive?-207:47,32,-149);
  }
  c.stroke();
  const heights=[0,84,66.3,55,42.2,28.5,17];
  c.beginPath();
  m.floors.forEach((n,i)=>{
    const y=heights[n]*6.54-327;
    const x=96+(n%2?32:-12);
    if(i===0)c.moveTo(x,y);
    else c.quadraticCurveTo(x+(n%2?-51:63),y+41,x,y);
  });
  c.stroke();
  c.setLineDash([]);
  for (const n of m.floors) {
    c.beginPath();c.arc(96+(n%2?32:-12),heights[n]*6.54-327,7,0,Math.PI*2);c.fill();c.stroke();
  }
  c.restore();
}
function recollections(m) {
  const list=[];
  if(m.routes.length) list.push(m.routes.map(r=>routes[r]).join('、'));
  if(m.whale) list.push(m.whale==='up'?'鲸跃出了海面':'鲸往深处游去');
  if(m.supper) list.push(m.supper==='steam'?'穿过蒸汽':'绕过葱花岛');
  if(m.taps) list.push('敲了'+'〇一二三'[m.taps]+'下扶手');
  if(m.drawing) list.push('墙上的画');
  if(m.measured) list.push('铅笔印');
  if(m.rescued) list.push('等到了小红鱼');
  return list;
}
export async function makePostcard(m,dialog) {
  const canvas=dialog.querySelector('canvas'), c=canvas.getContext('2d');
  const save=dialog.querySelector('#save-card'), share=dialog.querySelector('#share-card');
  save.disabled=share.disabled=true;
  const linen=new Image(),mark=new Image(),map=new Image();
  linen.src='media/linen.webp';mark.src='title/sign.webp';map.src='media/map.webp';
  await Promise.all([linen.decode(),mark.decode(),map.decode()]);
  c.drawImage(linen,0,0,1600,1050);
  c.save();
  c.translate(1126,512);
  c.rotate(.046);
  c.shadowColor='#4a280859';c.shadowOffsetY=13;c.shadowBlur=24;
  c.drawImage(map,-409,-327,818,654);
  c.shadowBlur=c.shadowOffsetY=0;
  c.translate(-409,-327);
  stitchJourney(c,m);
  c.restore();
  c.drawImage(mark,126,226,535,141);
  c.fillStyle='#a63b29';c.font='600 30px "PingFang SC",sans-serif';
  c.fillText('夏 日 明 信 片',246,206);
  c.fillStyle='#17434b';c.font='600 43px "PingFang SC",sans-serif';
  c.fillText('今天的浪，已经送到了。',143,452);
  c.font='32px "PingFang SC",sans-serif';
  let line='',y=541;
  for(const word of recollections(m)){
    const next=line?line+'  ·  '+word:word;
    if (c.measureText(next).width>535){
      c.fillText(line,146,y);line=word;y+=57;
    }else line=next;
  }
  if(line)c.fillText(line,146,y);
  sewSketch(c,m.sketch,472,694,218);
  c.fillStyle='#a63b29';c.font='30px "PingFang SC",sans-serif';
  c.fillText(new Date().toLocaleDateString('zh-CN',{year:'numeric',month:'long',day:'numeric'}),146,826);
  const blob=await new Promise(ok=>canvas.toBlob(ok,'image/png'));
  const file=new File([blob],'把海送上六楼·夏日明信片.png',{type:'image/png'});
  save.onclick=()=>{
    const a=document.createElement('a');
    a.href=URL.createObjectURL(blob);a.download=file.name;a.click();
    setTimeout(()=>URL.revokeObjectURL(a.href),4000);
  };
  share.hidden=!navigator.canShare?.({files:[file]});
  share.onclick=()=>navigator.share({files:[file],title:'把海送上六楼'}).catch(e=>{
    if(e.name!=='AbortError') save.click();
  });
  save.disabled=share.disabled=false;
}
