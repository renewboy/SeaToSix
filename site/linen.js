// Rectangular linen, resting on the table. The free edges catch the breeze.
// Lift, normals and projected coordinates are evaluated on the same grid.
const vertex = `
attribute vec2 grid;
uniform float turn, time;
uniform vec3 finger;
varying vec2 uv;
varying float light;
float height(vec2 p) {
  vec2 rim = pow(abs(p * 2. - 1.), vec2(5.));
  vec2 d = p - finger.xy;
  float wind = sin(p.x * 10. - time * 1.47 + sin(p.y * 5. + time * .51));
  float edge = .009 * (rim.x + rim.y);
  float fold = .0035 * (1. + sin(25. * p.x - 10. * p.y + .28 * time));
  float curl = .11 * sin(turn) * sin(p.x * 3.14159) * (.65 + .35*p.y);
  return edge * (1.25 + wind) + fold + curl +
    finger.z * exp(-dot(d,d) * 34.) * (.013 + edge * 3.2);
}
vec3 surface(vec2 p) {
  float h = height(p);
  vec2 xy = (p - .5) * vec2(1.,-.8);
  xy += h * (.5 - p) * vec2(.32,-.35);
  return vec3(xy, h);
}
void main() {
  vec3 v = surface(grid);
  vec3 n = normalize(cross(surface(grid+vec2(0,.003))-v, surface(grid+vec2(.003,0))-v));
  float theta = turn + .21*sin(turn)*(grid.y - .5);
  mat3 r = mat3(cos(theta),0.,sin(theta),0.,1.,0.,-sin(theta),0.,cos(theta));
  v = r * v;
  n = r * n;
  if (n.z < 0.) n *= -1.;
  light = .75 + .29 * dot(n,normalize(vec3(-.5,.42,1.)));
  uv = grid;
  gl_Position = vec4(v.xy * vec2(1.8868,2.3585), -v.z, 1.0 - v.z * .38);
}`;
const fragment = `
precision highp float;
uniform sampler2D front, back;
varying vec2 uv;
varying float light;
void main(){
  vec4 c = gl_FrontFacing ? texture2D(front,uv) : texture2D(back,vec2(1.-uv.x,uv.y));
  if (c.a<.01) discard;
  gl_FragColor = vec4(c.rgb * light, c.a);
}`;

export function embroider(button) {
  const canvas = button.querySelector('canvas');
  const image = button.querySelector('img');
  const original = image.src;
  const reverse = new Image();
  const motion = matchMedia('(prefers-reduced-motion: reduce)');
  const gl = motion.matches ? null : canvas.getContext('webgl',{
    alpha:true,antialias:true,premultipliedAlpha:false,depth:true
  });
  let back = false, active = false, visible = false, frame, last, turn = 0;
  let pointer = [.5,.5], lift = 0, touching = false, backReady = false;
  let pos, angle, time, count;
  function texture(unit,source) {
    gl.activeTexture(gl.TEXTURE0+unit);
    gl.bindTexture(gl.TEXTURE_2D,gl.createTexture());
    gl.texParameteri(gl.TEXTURE_2D,gl.TEXTURE_WRAP_S,gl.CLAMP_TO_EDGE);
    gl.texParameteri(gl.TEXTURE_2D,gl.TEXTURE_WRAP_T,gl.CLAMP_TO_EDGE);
    gl.texParameteri(gl.TEXTURE_2D,gl.TEXTURE_MIN_FILTER,gl.LINEAR);
    gl.texImage2D(gl.TEXTURE_2D,0,gl.RGBA,gl.RGBA,gl.UNSIGNED_BYTE,source);
  }
  function draw(now) {
    frame = 0;
    if (!visible || !active || document.hidden || document.querySelector('dialog[open]')) return;
    const dt = Math.min(.05, (now-(last||now))/1000);
    last = now;
    const delta = (back && backReady ? Math.PI : 0) - turn;
    turn += Math.sign(delta) * Math.min(Math.abs(delta), dt*5);
    lift += ((touching ? 1 : 0)-lift) * (1-Math.exp(-dt*7));
    gl.clear(gl.COLOR_BUFFER_BIT|gl.DEPTH_BUFFER_BIT);
    gl.uniform1f(angle, turn);
    gl.uniform1f(time, (now%120000)/1000);
    gl.uniform3f(pos,back ? 1-pointer[0] : pointer[0],pointer[1],lift);
    gl.drawElements(gl.TRIANGLES,count,gl.UNSIGNED_SHORT,0);
    if (!motion.matches) frame = requestAnimationFrame(draw);
    button.classList.add('flying');
  }
  function wake() {
    if (!frame) frame = requestAnimationFrame(draw);
  }
  function fallback() {
    active = false;
    button.classList.remove('flying');
    image.src = back ? reverse.src : original;
  }
  if (gl) image.decode().then(() => {
    const program = gl.createProgram();
    for (const [kind,source] of [[gl.VERTEX_SHADER,vertex],[gl.FRAGMENT_SHADER,fragment]]) {
      const stage = gl.createShader(kind);
      gl.shaderSource(stage,source);
      gl.compileShader(stage);
      if (!gl.getShaderParameter(stage, gl.COMPILE_STATUS)) throw Error(gl.getShaderInfoLog(stage));
      gl.attachShader(program,stage);
    }
    gl.linkProgram(program);
    if (!gl.getProgramParameter(program,gl.LINK_STATUS)) throw Error(gl.getProgramInfoLog(program));
    gl.useProgram(program);
    gl.enable(gl.DEPTH_TEST);
    const xy = [], triangles = [], cols = 64, rows = 52;
    for (let r=0; r<=rows; r++) for (let c=0; c<=cols; c++) {
      xy.push(c/cols,r/rows);
      const i = r*(cols+1)+c;
      if (c && r) triangles.push(i,i-cols-1,i-1,i-1,i-cols-1,i-cols-2);
    }
    count = triangles.length;
    gl.bindBuffer(gl.ARRAY_BUFFER,gl.createBuffer());
    gl.bufferData(gl.ARRAY_BUFFER,new Float32Array(xy),gl.STATIC_DRAW);
    gl.bindBuffer(gl.ELEMENT_ARRAY_BUFFER,gl.createBuffer());
    gl.bufferData(gl.ELEMENT_ARRAY_BUFFER,new Uint16Array(triangles),gl.STATIC_DRAW);
    const grid = gl.getAttribLocation(program,'grid');
    gl.vertexAttribPointer(grid,2,gl.FLOAT,false,0,0);
    gl.enableVertexAttribArray(grid);
    angle = gl.getUniformLocation(program,'turn');
    time = gl.getUniformLocation(program,'time');
    pos = gl.getUniformLocation(program,'finger');
    texture(0,image);
    gl.uniform1i(gl.getUniformLocation(program,'front'),0);
    gl.uniform1i(gl.getUniformLocation(program,'back'),0);
    reverse.onload = () => {
      texture(1,reverse);
      gl.uniform1i(gl.getUniformLocation(program,'back'),1);
      backReady = true;
      wake();
    };
    canvas.addEventListener('webglcontextlost',fallback);
    button.onpointermove = e => {
      const rect = button.getBoundingClientRect();
      pointer = [(e.clientX-rect.left)/rect.width,(e.clientY-rect.top)/rect.height];
      touching = true;
    };
    button.onpointerleave = () => touching = false;
    new ResizeObserver(() => {
      const width = Math.min(1824,Math.round(1.06 * button.clientWidth * Math.max(1.5,devicePixelRatio)));
      if (!width) return;
      canvas.width = width;
      canvas.height = Math.round(width*.8);
      gl.viewport(0,0,width,canvas.height);
      wake();
    }).observe(button);
    new IntersectionObserver(([entry]) => {visible=entry.isIntersecting;wake()}).observe(button);
    active = true;
    document.addEventListener('visibilitychange',wake);
    document.addEventListener('close',wake,true);
    motion.onchange = fallback;
    wake();
  }).catch(fallback);
  return value => {
    back = value;
    if (!reverse.src) reverse.src='./media/back.webp';
    if (!active) fallback();
    else wake();
  };
}
