// Presentation-only combat juice. Never written into saves.
const reduced=()=>typeof matchMedia==='function'&&matchMedia('(prefers-reduced-motion: reduce)').matches;
let source,lastHp=null,lastTime=0,shake=0,hurt=0,seen=new Set(),bits=[];
const light=typeof document==='undefined'?null:document.createElement('canvas');

export function observeVfx(s){
 if(source!==s){source=s;lastHp=s.player.hp;lastTime=s.time;shake=0;hurt=0;seen=new Set();bits=[];}
 const dt=Math.max(0,Math.min(.08,s.time-lastTime));lastTime=s.time;
 if(lastHp!=null&&s.player.hp<lastHp){shake=Math.min(14,shake+7);hurt=.22;burst(s.player.x,s.player.y-18,'#ffb08a',10,70);}
 lastHp=s.player.hp;
 shake=Math.max(0,shake-dt*28);hurt=Math.max(0,hurt-dt);
 for(const f of s.effects){
  const id=f.kind+':'+Math.round(f.x)+':'+Math.round(f.y)+':'+Math.round((f.life||0)*100)+':'+(f.text||'');
  if(seen.has(id))continue;seen.add(id);
  if(f.kind==='slash'){shake=Math.min(12,shake+3);burst(f.x,f.y-16,'#ffe2a0',8,90);}
  else if(f.kind==='beam'){shake=Math.min(12,shake+4);burst(f.tx,f.ty-16,'#ffb15a',14,110);}
  else if(f.kind==='impact'){shake=Math.min(14,shake+(f.r>100?8:4));burst(f.x,f.y,'#ffd08a',f.r>100?18:10,f.r||50);}
  else if(f.text&&!String(f.text).startsWith('+'))burst(f.x,f.y-10,f.color||'#ffe6a4',5,40);
 }
 if(seen.size>80)seen=new Set([...seen].slice(-40));
 for(const b of bits){b.life-=dt;b.x+=b.vx*dt;b.y+=b.vy*dt;b.vy+=40*dt;}
 bits=bits.filter(b=>b.life>0).slice(-90);
}
function burst(x,y,color,n,speed){
 if(reduced())return;
 for(let i=0;i<n;i++){const a=Math.random()*Math.PI*2,v=speed*(.35+Math.random());bits.push({x,y,vx:Math.cos(a)*v,vy:Math.sin(a)*v-20,life:.28+Math.random()*.25,color,size:2+Math.random()*2});}
}
export function shakeOffset(){
 if(reduced()||shake<=0)return {x:0,y:0};
 return {x:(Math.random()-.5)*shake,y:(Math.random()-.5)*shake};
}
export function hurtFlash(){return reduced()?0:hurt;}
export function drawParticles(c){
 for(const b of bits){c.globalAlpha=Math.max(0,b.life*2.4);c.fillStyle=b.color;c.fillRect(b.x,b.y,b.size,b.size);}
 c.globalAlpha=1;
}
const stamps=new Map();
function stamp(kind,color){
 const key=kind+':'+color;if(stamps.has(key))return stamps.get(key);
 const cv=document.createElement('canvas');cv.width=cv.height=256;const ctx=cv.getContext('2d');
 const g=ctx.createRadialGradient(128,128,kind==='lamp'?20:0,128,128,128);
 if(kind==='lamp'){g.addColorStop(0,'rgba(0,0,0,.92)');g.addColorStop(.55,'rgba(0,0,0,.45)');g.addColorStop(1,'rgba(0,0,0,0)');}
 else{g.addColorStop(0,color);g.addColorStop(1,'transparent');}
 ctx.fillStyle=g;ctx.fillRect(0,0,256,256);stamps.set(key,cv);return cv;
}
function punch(lc,x,y,r,strength=1){
 lc.globalAlpha=strength;lc.drawImage(stamp('lamp'),x-r,y-r,r*2,r*2);lc.globalAlpha=1;
}
export function applyLighting(c,s,view,w,h,dpr,lights=[]){
 if(!light)return;
 const q=.35,lw=Math.round(w*dpr*q),lh=Math.round(h*dpr*q);
 if(light.width!==lw||light.height!==lh){light.width=lw;light.height=lh;}
 const lc=light.getContext('2d');lc.setTransform(1,0,0,1,0,0);lc.clearRect(0,0,light.width,light.height);lc.setTransform(dpr*q,0,0,dpr*q,0,0);
 const night=s.zone==='fen'?.46:s.zone==='citadel'?.44:s.zone==='forge'?.4:.42;
 lc.globalCompositeOperation='source-over';lc.fillStyle=`rgba(10,8,8,${night})`;lc.fillRect(0,0,w,h);
 lc.globalCompositeOperation='destination-out';
 const toScreen=(x,y)=>({x:w/2+(x-view.cx)*view.scale,y:h/2+(y-view.cy)*view.scale});
 const visible=(p,r)=>p.x+r>0&&p.y+r>0&&p.x-r<w&&p.y-r<h;
 const lamp=(x,y,r,str=1)=>{const rad=r*view.scale,p=toScreen(x,y);if(visible(p,rad))punch(lc,p.x,p.y,rad,str);};
 lamp(s.player.x,s.player.y-10,268,1);
 for(const src of lights)lamp(src.x,src.y,src.r||150,src.str||.9);
 for(const e of s.enemies){
  if(e.dead)continue;
  const boss=['boss'].includes(e.kind)||['warden','commander','judge','archivist','arbiter'].includes(e.type)||e.id==='arbiter';
  lamp(e.x,e.y-16,boss?168:108,boss?.86:.58);
  if(e.mark)lamp(e.mark.x,e.mark.y,Math.max(92,e.mark.r||64),.78);
 }
 for(const f of s.effects){if(f.kind==='beam')lamp(f.tx,f.ty,110,.88);if(f.kind==='impact')lamp(f.x,f.y,Math.max(96,f.r||52),.78);}
 lc.globalCompositeOperation='source-over';
 c.save();c.setTransform(dpr,0,0,dpr,0,0);c.imageSmoothingEnabled=true;c.drawImage(light,0,0,w,h);
 c.globalCompositeOperation='lighter';
 const glow=(x,y,r,color)=>{const rad=r*view.scale,p=toScreen(x,y);if(!visible(p,rad))return;c.drawImage(stamp('glow',color),p.x-rad,p.y-rad,rad*2,rad*2);};
 glow(s.player.x,s.player.y-8,118,'#ffb15a2e');
 for(const src of lights)glow(src.x,src.y,src.r||140,src.color||'#ff9a4a34');
 c.restore();
 if(hurtFlash()>0){c.save();c.setTransform(dpr,0,0,dpr,0,0);c.fillStyle=`rgba(120,18,12,${hurtFlash()*.45})`;c.fillRect(0,0,w,h);c.restore();}
}
let washKey='',washFill=null,washShade=null;
export function atmosphereWash(c,w,h,zone){
 const key=zone+':'+w+'x'+h;
 if(key!==washKey){
  washKey=key;
  washFill=c.createLinearGradient(0,0,0,h);
  if(zone==='fen'){washFill.addColorStop(0,'#10202822');washFill.addColorStop(1,'#0b141844');}
  else if(zone==='forge'){washFill.addColorStop(0,'#2a160c18');washFill.addColorStop(1,'#1a0c0844');}
  else if(zone==='citadel'){washFill.addColorStop(0,'#14182022');washFill.addColorStop(1,'#0c101844');}
  else{washFill.addColorStop(0,'#1a140c1c');washFill.addColorStop(1,'#120e0c44');}
  washShade=c.createRadialGradient(w*.5,h*.46,h*.34,w*.5,h*.52,w*.92);washShade.addColorStop(0,'#0000');washShade.addColorStop(1,'#07060b40');
 }
 c.fillStyle=washFill;c.fillRect(0,0,w,h);
 c.fillStyle=washShade;c.fillRect(0,0,w,h);
}
