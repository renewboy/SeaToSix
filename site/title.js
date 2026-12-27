// The home page and the game share the solid lettering, face artwork and GLSL.
const file = name => new URL('./title/'+name+'?v=apricot', import.meta.url);
async function read(name, type) {
  const response = await fetch(file(name));
  if (!response.ok) throw new Error(name);
  return response[type]();
}
function pipeline(gl, source) {
  const program = gl.createProgram();
  for (const [stage, body] of [
    [gl.VERTEX_SHADER, `
      layout(location=0) in vec3 position_in;
      layout(location=1) in vec3 normal_in;
      layout(location=2) in vec2 uv_in;
      layout(location=3) in float glyph;
      out vec2 uv; out vec3 p; out vec3 normal; flat out float id;
      void main() {
        normal = normal_in; p = position_in; uv = uv_in; id = glyph;
        vec3 world = pose_mark(p,normal,id,time_s,aim,arrival);
        gl_Position = vec4(world / vec3(1250.,330.,-640.),1.);
      }`],
    [gl.FRAGMENT_SHADER, `
      uniform sampler2D letters;
      uniform sampler2D ornaments;
      in vec2 uv; in vec3 p; in vec3 normal; flat in float id;
      out vec4 output_color;
      void main() {
        vec4 base = texture(letters,uv);
        vec4 top = texture(ornaments,uv);
        output_color = vec4(enamel(id>9. ? top : base,normal,p,id,time_s),1.);
      }`]
  ]) {
    const shader = gl.createShader(stage);
    gl.shaderSource(shader, '#version 300 es\nprecision highp float;\nuniform float time_s,arrival; uniform vec3 aim;\n'+source+'\n'+body);
    gl.compileShader(shader);
    if (!gl.getShaderParameter(shader,gl.COMPILE_STATUS)) throw Error(gl.getShaderInfoLog(shader));
    gl.attachShader(program,shader);
    gl.deleteShader(shader);
  }
  gl.linkProgram(program);
  if (!gl.getProgramParameter(program,gl.LINK_STATUS)) throw Error(gl.getProgramInfoLog(program));
  gl.useProgram(program);
  return program;
}

export async function lightTitle(title) {
  const motion=matchMedia('(prefers-reduced-motion: reduce)');
  if (motion.matches) return;
  const canvas=title.querySelector('canvas');
  const gl=canvas.getContext('webgl2',{alpha:true, antialias:true, depth:true});
  if (!gl) return;
  const [model,source,...inks]=await Promise.all([
    read('summer.meshdata','arrayBuffer'),read('motion.gdshaderinc','text'),
    ...['letters','ornaments'].map(name=>read(name+'.webp','blob').then(blob=>createImageBitmap(blob,{premultiplyAlpha:'none'})))
  ]);
  const program=pipeline(gl,source);
  const [count,indices]=new Uint32Array(model,0,2);
  const mesh=gl.createBuffer();
  gl.bindBuffer(gl.ARRAY_BUFFER,mesh);
  gl.bufferData(gl.ARRAY_BUFFER,model,gl.STATIC_DRAW);
  let offset=8;
  [3,3,2,1].forEach((width,i)=>{
    gl.enableVertexAttribArray(i);
    gl.vertexAttribPointer(i,width,gl.FLOAT,false,0,offset);
    offset+=4*width*count;
  });
  gl.bindBuffer(gl.ELEMENT_ARRAY_BUFFER,gl.createBuffer());
  gl.bufferData(gl.ELEMENT_ARRAY_BUFFER,new Uint32Array(model,offset,indices),gl.STATIC_DRAW);
  const location = name=>gl.getUniformLocation(program,name);
  inks.forEach((bitmap,slot)=>{
    gl.activeTexture(gl.TEXTURE0+slot);
    gl.bindTexture(gl.TEXTURE_2D,gl.createTexture());
    gl.texImage2D(gl.TEXTURE_2D,0,gl.RGBA,gl.RGBA,gl.UNSIGNED_BYTE,bitmap);
    bitmap.close();
    gl.generateMipmap(gl.TEXTURE_2D);
    gl.texParameteri(gl.TEXTURE_2D,gl.TEXTURE_MIN_FILTER,gl.LINEAR_MIPMAP_LINEAR);
    gl.uniform1i(location(slot===0?'letters':'ornaments'),slot);
  });
  gl.enable(gl.DEPTH_TEST);
  const clock=location('time_s'), aim=location('aim'), arrival=location('arrival');
  let frame=0, visible=false, tick=0, last=0;
  const current=[.5,.5,0], target=current.slice();
  function render(now) {
    frame=0;
    if(!visible || document.hidden || document.querySelector('dialog[open]') || gl.isContextLost() || motion.matches) return;
    const dt=Math.min(.05,(now-last)*.001);
    tick+=dt;
    last=now;
    current.forEach((v,i)=>current[i]+=(target[i]-v)*(1-Math.exp(-dt*9)));
    gl.clear(gl.COLOR_BUFFER_BIT|gl.DEPTH_BUFFER_BIT);
    gl.uniform1f(clock,tick);
    gl.uniform3fv(aim,current);
    // The fully readable mark is present throughout initial page load.
    gl.uniform1f(arrival,2.);
    gl.drawElements(gl.TRIANGLES,indices,gl.UNSIGNED_INT,0);
    if(!title.classList.contains('live')) title.classList.add('live');
    wake();
  }
  function wake(){if(!frame)frame=requestAnimationFrame(render)}
  canvas.addEventListener('webglcontextlost',()=>title.classList.remove('live'));
  motion.addEventListener('change',()=>{title.classList.remove('live');wake()});
  new ResizeObserver(()=>{
    canvas.width=Math.min(2500,Math.round(title.clientWidth*Math.max(2,devicePixelRatio)));
    canvas.height=Math.round(canvas.width*660/2500);
    gl.viewport(0,0,canvas.width,canvas.height);
    wake();
  }).observe(title);
  new IntersectionObserver(([entry])=>{visible=entry.isIntersecting;wake()}).observe(title);
  title.addEventListener('pointermove',e=>{
    const r=title.getBoundingClientRect();
    target[0]=(e.clientX-r.left)/r.width;
    target[1]=(e.clientY-r.top)/r.height;
    target[2]=1;
  });
  title.addEventListener('pointerleave',()=>target[2]=0);
  document.addEventListener('close',wake,true);
  document.addEventListener('visibilitychange',wake);
}
