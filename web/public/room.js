// Perspective projection in room coordinates. Positive Z points away from the player.
const canvas = document.querySelector('#room');
const ctx = canvas.getContext('2d');
const reduced = matchMedia('(prefers-reduced-motion: reduce)');
const backdrop = document.createElement('canvas');
let state, picks, width, height, focal, center, start, last = 0, pan = 0, target = 0;
const project = (x,y,z) => [center + (x-pan)*focal/z, height*.19 + (1.13-y)*focal/z];
const tau = Math.PI*2;
function path(c,points,fill) {
  c.beginPath();
  points.forEach(([x,y])=>c.lineTo(x,y));
  c.closePath(); c.fillStyle=fill; c.fill();
}
function gradient(c,x,y,u,v,...colors) {
  const g=c.createLinearGradient(x,y,u,v);
  colors.forEach((s,i)=>g.addColorStop(i/(colors.length-1),s));
  return g;
}
function glow(c,x,y,w,h,color) {
  c.save(); c.translate(x,y); c.scale(w,h);
  const g=c.createRadialGradient(0,0,0,0,0,1);
  g.addColorStop(0,color); g.addColorStop(1,'transparent');
  c.fillStyle=g; c.fillRect(-1,-1,2,2); c.restore();
}
function buildRoom(){
  const c=backdrop.getContext('2d'), w=width,h=height,m=center;
  let seed=47;
  const rand=()=> (seed=seed*16807%2147483647)/2147483647;
  c.fillStyle='#060c11'; c.fillRect(0,0,w,h);
  glow(c,m,h*.34,h*.93,h*.72,'#557881');
  for(let i=-6;i<=6;i++){
    const x=m+(i-.5)*h*.29;
    c.fillStyle='#03090d55'; c.fillRect(x,0,3,h);
    for(let j=0;j<7;j++) c.fillRect(x+8,j*h*.16,3,3);
  }
  for(const s of [-1,1]){
    const x=m+s*h*.48;
    c.fillStyle='#10191ec9'; c.fillRect(x-h*.095,h*.085,h*.19,h*.38);
    for(let j=0;j<11;j++){
      const y=h*(.1+j*.032);
      c.fillStyle=gradient(c,x-h*.08,y,x+h*.08,y,'#283c48','#a0c5cd','#405661');
      c.fillRect(x-h*.08,y,h*.16,h*.009);
      path(c,[[x-h*.08,y],[x+h*.08,y],[m+h*.2*s,h*.64],[m,h*.64]],'#b4ebff04');
    }
    glow(c,x,h*.23,h*.2,h*.35,'#7db2ce44');
  }
  // A pendant and a warm pool of light on the boards.
  const r=h*.115;
  path(c,[[m-r,0],[m+r,0],[m+r*.75,h*.044],[m-r*.75,h*.044]],'#070a0b');
  glow(c,m,h*.045,r*2.7,r*2.1,'#ffb76899');
  c.fillStyle='#fff5cb'; c.fillRect(m-r*.74,h*.04,r*1.48,h*.008);
  path(c,[[m-r*.75,h*.047],[m+r*.75,h*.047],[m+h*.5,h*.57],[m-h*.5,h*.57]],gradient(c,0,0,0,h*.58,'#ffdc983b','#ffcb7d00'));
  const top=project(0,0,3.8)[1];
  c.save();
  path(c,[project(-2,0,3.8),project(2,0,3.8),project(2,0,1),project(-2,0,1)],'#42271b');
  c.clip();
  glow(c,m,h*.59,h*.87,h*.51,'#e29e56');
  for(let i=0;i<1700;i++){
    const z=1.2+rand()*2.6,x=rand()*4-2;
    c.strokeStyle=rand()>.5?'#230d0560':'#ffd29330';
    c.lineWidth=rand()*1.4;
    c.beginPath();c.moveTo(...project(x,0,z));
    c.bezierCurveTo(...project(x+.012,0,z-.06),...project(x-.014,0,z-.15),...project(x,0,z-rand()*.6));c.stroke();
  }
  for(let i=-6;i<=6;i++){
    const x=(i+.5)*.32;
    path(c,[project(x,0,3.8),project(x+.005,0,3.8),project(x+.005,0,1),project(x,0,1)],'#210e09a0');
  }
  c.fillStyle=gradient(c,0,top,0,h,'#110b0655','#110b0600','#05070aef');c.fillRect(0,top,w,h);
  c.restore();
  for(let i=0;i<w*h/18;i++){
    c.fillStyle=rand()>.5?'#ffffff0a':'#00000014';c.fillRect(rand()*w,rand()*h,1,1);
  }
}
// Each ring gives height, horizontal radius and depth of a cross section.
// Project the front faces in strips, using their angle for rim lighting.
function body(rings,z,dy,material){
  const n=40;
  const rows=rings.map(([y,r,d])=>Array.from({length:n+1},(_,i)=>{
    const a=Math.PI*(i/n-.5);
    return project(r*Math.sin(a),y+dy,z-d*Math.cos(a));
  }));
  for(let i=0;i<n;i++){
    const a=i/n, edge=Math.pow(Math.abs(a*2-1),5);
    const shade=material+edge*95+8*Math.cos(23*a);
    const fill='rgb('+[shade*.93,shade,shade*1.09].join(',')+')';
    path(ctx,[...rows.map(row=>row[i]),...rows.map(row=>row[i+1]).reverse()],fill);
    ctx.strokeStyle=fill;ctx.lineWidth=1;ctx.stroke();
  }
}
function figure(t){
  const lift=.011*Math.sin(t*.0016);
  body([[-.2,.65,.28],[.38,.67,.31],[.62,.58,.27],[.74,.32,.19],[.83,.18,.17]],4,lift,16);
  body([[.61,.34,.14],[.86,.29,.23],[1.23,.245,.24],[1.32,.18,.16],[1.38,.04,.03]],3.91,lift,23);
  body([[.72,.06,.06],[.82,.16,.135],[1.02,.205,.17],[1.19,.185,.15],[1.26,.09,.08],[1.28,0,0]],3.76,lift,6);
  for(const s of [-1,1]){
    const p=(x,y,z)=>project(s*x,y+lift,z);
    path(ctx,[p(.015,.835,3.56),p(.16,1.08,3.63),p(.145,1.03,3.62)],'#b78e56');
    path(ctx,[p(.33,.69,3.66),p(.14,.32,3.61),p(.21,.65,3.6)],'#293037');
    limb([s*.54,.53+lift,3.95],[s*.81,.12,3.56],.16,cloth);
  }
}
const cloth=['#070b10','#252d32','#111419','#07090b'];
const leather=['#191519','#845336','#c28b56','#48271c','#201616'];
const ivory=['#3a3028','#c29d72','#efd6a2','#98734f','#443225'];
function limb(a,b,r,palette){
  const [x,y]=project(...a),[u,v]=project(...b);
  const radius=focal*r*2/(a[2]+b[2]);
  ctx.save();ctx.translate(x,y);ctx.rotate(Math.atan2(v-y,u-x));
  ctx.strokeStyle=gradient(ctx,0,-radius,0,radius,...palette);
  ctx.lineCap='round';ctx.lineWidth=2*radius;ctx.beginPath();
  ctx.moveTo(0,0);ctx.lineTo(Math.hypot(v-y,u-x)+.01,0);ctx.stroke();ctx.restore();
}
function hand(side,slot,t,progress){
  const ai=side===1, s=slot?1:-1, which=slot?'right':'left';
  const gesture=state?.pairs?.[side]?.[slot] ?? (ai?null:picks?.[which]);
  const gone=state?.result?.withdrawn[side]===which;
  const pull=gone?progress:0;
  if(ai && pull>0){
    // Fold the forearm behind the table when the opponent retracts it.
    ctx.save();
    ctx.globalAlpha=pull;
    ctx.beginPath();ctx.rect(0,0,width,project(0,0,3.8)[1]+height*.043);ctx.clip();
    limb([s*.81,.12,3.56],[s*.51,-.2,3.89],.108,cloth);
    ctx.restore();
  }
  if(pull===1)return;
  const z=ai?3.02+pull*.65:1.77-pull*.48;
  const x=s*(ai?.47:.435)*(1+pull*.65);
  const y=(ai?.23:.21)+.006*Math.sin(t*.002+slot)-pull*.21;
  const scale=ai?1.16:.95;
  const point=(u,v,d=0)=>[x+s*u*scale,y+v*scale,z+d*scale];
  const [cx,cy]=project(x,0,z);
  ctx.save();ctx.globalAlpha=1-pull;
  glow(ctx,cx,cy,focal*.36/z,focal*.094/z,'#000000db');
  limb(ai?[s*.81,.12,3.56]:[s*.72,-.12,1.08],point(0,-.09),.105,cloth);
  const color=ai?leather:ivory;
  limb(point(0,-.106),point(0,.028),.082*scale,color);
  for(let i=0;i<4;i++){
    const dx=(i-1.5)*.044;
    const open=gesture==='paper'||(gesture==='scissors'&&i<2);
    const spread=gesture==='scissors'?(i-.5)*.12:dx*.46;
    const l=[.176,.199,.18,.135][i];
    const root=point(dx,.04);
    const mid=point(dx+(open?spread*.57:0),open?.05+l*.52:.092,open?0:-.025);
    const end=point(dx+(open?spread:0),open?.05+l:.046,open?-.015:-.078);
    limb(root,mid,.022*scale,color);limb(mid,end,.021*scale,color);
  }
  limb(point(-.057,-.054,-.04),point(-.097,.014,-.062),.031*scale,color);
  limb(point(-.097,.014,-.062),gesture==='paper'?point(-.15,.062):point(-.011,.034,-.104),.026*scale,color);
  if(!gesture && state){
    const [u,v]=project(...point(0,-.034,-.11));
    ctx.fillStyle='#11151a';ctx.font='bold '+Math.round(focal*.078/z)+'px Georgia';
    ctx.textAlign='center';ctx.fillText('?',u,v);
  }
  ctx.restore();
}
function draw(now){
  const t=reduced.matches?0:now;
  pan+=(target-pan)*.13;
  ctx.drawImage(backdrop,0,0);
  figure(t);
  const k=reduced.matches?1:Math.min(1,(now-start)/360);
  for(const side of [1,0])for(const slot of [0,1])hand(side,slot,t,k*k*(3-2*k));
  for(let i=0;i<54;i++){
    const x=center+Math.sin(i*53+t*.00014)*height*.43;
    const y=((i*.371+t*.000024)%1)*height*.62;
    ctx.fillStyle='#ffe5aa60';ctx.fillRect(x,y,1.4,1.4);
  }
}
function resize(){
  const ratio=Math.min(1.5,devicePixelRatio,1700/canvas.clientWidth);
  width=canvas.width=backdrop.width=Math.round(canvas.clientWidth*ratio);
  height=canvas.height=backdrop.height=Math.round(canvas.clientHeight*ratio);
  center=width*(!state && innerWidth>700?.65:.5);
  focal=Math.min(height*1.04,width*1.36);
  for (const [id,z,x,y] of [['ai',3.02,.47,.07],['own',1.77,.435,.05]]) {
    document.documentElement.style.setProperty('--'+id+'-y',project(0,y,z)[1]/ratio+'px');
    document.documentElement.style.setProperty('--'+id+'-gap',2*x*focal/z/ratio+'px');
  }
  pan=0;buildRoom();draw(performance.now());
}
export function showRoom(next,choices){
  if(next?.round!==state?.round || next?.phase!==state?.phase)start=performance.now();
  const changed=Boolean(state)!==Boolean(next);
  state=next;picks=choices;
  if(changed)resize();
  if(reduced.matches)draw(performance.now());
}
function frame(now){
  if(!document.hidden && !reduced.matches && now-last>=33){last=now;draw(now)}
  requestAnimationFrame(frame);
}
window.addEventListener('pointermove',e=>{target=reduced.matches?0:(e.clientX/innerWidth-.5)*.056});
new ResizeObserver(resize).observe(canvas);
reduced.addEventListener('change',resize);
start=performance.now();resize();requestAnimationFrame(frame);

