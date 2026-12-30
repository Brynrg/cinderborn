import {WORLD,FOES,dist} from './data.js';
import {terrainFor} from './world.js';
import {people} from './story.js';
import {trackedObjective,questMark} from './guidance.js';
import {nodes,regionData} from './regions.js';
import {sheet} from './art.js';
import {drawObject} from './objects.js';
import {terrain,drawScenery,drawBuilding,worldAtmosphere} from './scenery.js';
import {observeWorld,drawActor,drawNpc,visibleDeath} from './actors.js';
import {observeVfx,shakeOffset,drawParticles,applyLighting,atmosphereWash} from './vfx.js';
const reduced=()=>typeof matchMedia==='function'&&matchMedia('(prefers-reduced-motion: reduce)').matches;
const visualTime=s=>reduced()?0:s.time;
const oval=(c,x,y,rx,ry,color)=>{c.fillStyle=color;c.beginPath();c.ellipse(x,y,rx,ry,0,0,Math.PI*2);c.fill();};
function glow(c,x,y,r,color){const g=c.createRadialGradient(x,y,0,x,y,r);g.addColorStop(0,color);g.addColorStop(1,'transparent');c.fillStyle=g;c.fillRect(x-r,y-r,r*2,r*2);}
function label(c,text,x,y,color='#eee5c7',size=12){if(!text)return;c.font=`600 ${size}px system-ui`;c.textAlign='center';const w=c.measureText(text).width;c.fillStyle='#101820d9';c.fillRect(x-w/2-5,y-size,w+10,size+5);c.lineWidth=3;c.strokeStyle='#15212e';c.strokeText(text,x,y);c.fillStyle=color;c.fillText(text,x,y);}
function stackLabels(items){
 const placed=[];
 for(const item of items.slice().sort((a,b)=>a.y-b.y||a.x-b.x)){
  let y=item.y,x=item.x;
  for(let n=0;n<8;n++){
   const hit=placed.find(other=>Math.abs(x-other.x)<92&&Math.abs(y-other.y)<22);
   if(!hit)break;
   y=hit.y-24;
   if(n>3)x=hit.x+(x>=hit.x?36:-36);
  }
  placed.push({...item,x,y});
 }
 return placed;
}
export function cameraFor(player,w,h){
 const scale=Math.max(.7,Math.min(1.15,w/1280));
 const halfW=w/scale/2,halfH=h/scale/2;
 let cx=player.x,cy=player.y;
 const top=88/scale,bot=188/scale,side=56/scale;
 const minX=player.x-halfW+side,maxX=player.x+halfW-side;
 const minY=player.y-halfH+top,maxY=player.y+halfH-bot;
 cx=Math.max(halfW,Math.min(WORLD.width-halfW,cx));
 cy=Math.max(halfH,Math.min(WORLD.height-halfH,cy));
 if(player.x<cx-halfW+side)cx=player.x-halfW+side;
 if(player.x>cx+halfW-side)cx=player.x+halfW-side;
 if(player.y<cy-halfH+top)cy=player.y-halfH+top;
 if(player.y>cy+halfH-bot)cy=player.y+halfH-bot;
 return {cx,cy,scale,w,h};
}
function aboveRoof(x,y,zone){let ny=y;for(const b of regionData(zone).buildings)if(x>b.x-10&&x<b.x+b.w+10&&ny>b.y-8&&ny<b.y+b.h+6)ny=b.y-12;return ny;}
// Off-camera cue: when the tracked goal sits outside the viewport, a small arrow hugs the
// viewport edge pointing toward it, so the distance readout always has a heading.
function edgeChevron(c,goal,view,force=false){
 const halfW=view.w/view.scale/2,halfH=view.h/view.scale/2;
 const dx=goal.x-view.cx,dy=goal.y-view.cy;
 const insetX=Math.min(halfW-36,Math.max(80,halfW-340/view.scale)),insetTop=Math.min(halfH-36,Math.max(70,halfH-150/view.scale)),insetBot=Math.min(halfH-36,Math.max(70,halfH-170/view.scale));
 if(!force&&Math.abs(dx)<insetX&&dy>-insetTop&&dy<insetBot)return;
 const tx=dx>=0?insetX: -insetX, ty=dy>=0?insetBot:-insetTop;
 const t=1/Math.max(Math.abs(dx)/Math.max(1,Math.abs(tx)),Math.abs(dy)/Math.max(1,dy>=0?insetBot:insetTop),0.0001);
 const ex=view.cx+dx*Math.min(1,t),ey=view.cy+dy*Math.min(1,t);
 const a=Math.atan2(dy,dx);c.save();c.translate(ex,ey);c.rotate(a);
 c.fillStyle='#1a2420cc';c.beginPath();c.moveTo(-16,-12);c.lineTo(10,0);c.lineTo(-16,12);c.closePath();c.fill();
 c.strokeStyle='#ffe6a4';c.lineWidth=3;c.lineCap='round';c.beginPath();
 c.moveTo(-9,-8);c.lineTo(3,0);c.lineTo(-9,8);c.stroke();c.restore();
}
function markerCovered(goal,view){
 const sx=view.w/2+(goal.x-view.cx)*view.scale,sy=view.h/2+(goal.y-206-view.cy)*view.scale;
 const panelLeft=view.w-(view.w>1000?308:236),left=view.w>1000?300:240;
 return sx+120>panelLeft&&sy>48&&sy<360||sx<left&&sy<360||sy<78||sy>view.h-150;
}
function node(c,n,s){
 if(s.collected.includes(n.id)||(n.kind==='seal'&&s.quests.seal))return;
 drawObject(c,n,s,visualTime(s));if(dist(s.player,n)<160)label(c,n.name,n.x,n.y+30,'#eadcba',11);
}
function telegraph(c,m){
 c.save();c.fillStyle='#ff5a3d66';c.strokeStyle='#ffd0a0';c.lineWidth=4;
 if(m.shape==='lane'){c.lineCap='round';c.beginPath();c.moveTo(m.x,m.y);c.lineTo(m.x+Math.cos(m.angle)*m.length,m.y+Math.sin(m.angle)*m.length);c.lineWidth=m.r*2+8;c.strokeStyle='#ffb080';c.stroke();c.lineWidth=m.r*2;c.strokeStyle='#c43b2ecc';c.stroke();}
 else {c.beginPath();c.arc(m.x,m.y,m.r,0,Math.PI*2);if(m.shape==='ring'){c.moveTo(m.x+m.inner,m.y);c.arc(m.x,m.y,m.inner,0,Math.PI*2,true);}c.fill('evenodd');c.stroke();if(m.shape==='ring'){c.strokeStyle='#d8f3c8';c.lineWidth=3;c.beginPath();c.arc(m.x,m.y,m.inner-3,0,Math.PI*2);c.stroke();}}
 c.fillStyle='#fff1d2';c.font='bold 20px Georgia';c.textAlign='center';if(m.shape!=='ring')c.fillText('!',m.x,m.y+6);c.restore();
}

function drawEffects(c,s){
 for(const f of s.effects){
  const life=f.life/f.total,age=1-life;c.save();c.globalAlpha=life;
   if(f.kind==='beam'){
   glow(c,(f.x+f.tx)/2,(f.y+f.ty)/2-20,Math.hypot(f.tx-f.x,f.ty-f.y)*.55,'#ff7a3244');
   c.strokeStyle='#ff6a28aa';c.lineWidth=22;c.lineCap='round';c.beginPath();c.moveTo(f.x,f.y-20);c.lineTo(f.tx,f.ty-20);c.stroke();
   c.strokeStyle='#ff9a3a';c.lineWidth=12;c.stroke();c.strokeStyle='#fff6d0';c.lineWidth=4;c.stroke();
   glow(c,f.x,f.y-18,56,'#ff9a4a66');glow(c,f.tx,f.ty-15,110,'#ffba7088');sheet(c,'explosion',f.tx,f.ty,{cell:192,col:Math.min(8,Math.floor(age*9)),foot:128,scale:1});
   for(let i=0;i<22;i++){const a=i*.38+age*4,r=16+age*62;c.fillStyle=i%2?'#ffbd70':'#ffe5a1';c.fillRect(f.tx+Math.cos(a)*r,f.ty-20+Math.sin(a)*r,5,5);}
  }else if(f.kind==='slash'){
   glow(c,f.x+Math.cos(f.angle)*28,f.y-18,54,'#ffe2a055');
   c.strokeStyle='#fff6d4';c.lineWidth=10;c.beginPath();c.arc(f.x,f.y-20,58,f.angle-1.15+age*.95,f.angle+.95+age*.95);c.stroke();
   c.strokeStyle='#ffb15a';c.lineWidth=4;c.beginPath();c.arc(f.x,f.y-20,44,f.angle-.9+age*.95,f.angle+.7+age*.95);c.stroke();
   for(let i=0;i<8;i++){const a=f.angle-.6+i*.18,r=36+age*28;c.fillStyle='#ffe7b0';c.fillRect(f.x+Math.cos(a)*r,f.y-20+Math.sin(a)*r,3,3);}
  }else if(f.kind==='impact'){
   if(['lane','ring'].includes(f.shape))telegraph(c,f);
   else{c.strokeStyle='#ffd0a0';c.lineWidth=6*(1-age)+1;c.beginPath();c.arc(f.x,f.y,Math.max(4,f.r*(.7+age*.3)),0,Math.PI*2);c.stroke();glow(c,f.x,f.y,f.r,'#e87f4844');}
   const count=f.r>100?26:12;for(let i=0;i<count;i++){const a=i/count*Math.PI*2,r=(f.r||45)*(.6+age*.5);c.fillStyle='#ffd48b';c.fillRect(f.x+Math.cos(a)*r,f.y+Math.sin(a)*r-age*18,3,4);}
  }else{label(c,f.text,f.x,f.y-age*42,f.color,16);if(f.text?.startsWith('+')&&!f.text.includes('XP')){glow(c,f.x,f.y,50,'#a8e6b522');for(let i=0;i<4;i++){c.fillStyle='#c8f3c4';c.fillRect(f.x-20+i*13,f.y+20-age*35,3,6);}}}
  c.restore();
 }
}
export function draw(canvas,s,ui){
 const rect=canvas.getBoundingClientRect(),dpr=Math.min(window.devicePixelRatio||1,2),w=rect.width,h=rect.height;
 if(canvas.width!==Math.round(w*dpr)||canvas.height!==Math.round(h*dpr)){canvas.width=Math.round(w*dpr);canvas.height=Math.round(h*dpr);}
 const c=canvas.getContext('2d');c.setTransform(dpr,0,0,dpr,0,0);c.clearRect(0,0,w,h);
 const view=cameraFor(s.player,w,h),{cx,cy,scale}=view,quiet=reduced();observeWorld(s);observeVfx(s);
 const kick=shakeOffset();
 c.save();c.translate(w/2-cx*scale+kick.x,h/2-cy*scale+kick.y);c.scale(scale,scale);c.drawImage(terrain(s.zone),0,0);
 const {scenery:SCENERY,buildings:BUILDINGS}=terrainFor(s.zone),folks=people(s),visible=o=>Math.abs(o.x-cx)<w/scale/2+140&&Math.abs(o.y-cy)<h/scale/2+210;
 // Ground decoration is below readable combat markers, labels and characters.
 worldAtmosphere(c,s,view,quiet);
 const goal=trackedObjective(s,ui.quest).target;
 if(ui.track&&goal){c.strokeStyle='#f2d28c66';c.setLineDash([3,13]);c.lineWidth=2;c.beginPath();c.moveTo(s.player.x,s.player.y);c.lineTo(goal.x,goal.y);c.stroke();c.setLineDash([]);oval(c,goal.x,goal.y,40+Math.sin(visualTime(s)*3)*3,20,'#efd18d22');}
 if(s.path.length){const p=s.path.at(-1);c.strokeStyle='#f4dba1';c.lineWidth=2;c.beginPath();c.ellipse(p.x,p.y,14,8,0,0,Math.PI*2);c.stroke();}
 nodes(s).filter(visible).forEach(n=>node(c,n,s));
 const watchers=[s.player,...folks,...s.enemies.filter(e=>!e.dead&&dist(e,s.player)<460)];
 const things=[...SCENERY.filter(visible).map(o=>({...o,draw:()=>{c.globalAlpha=watchers.some(n=>Math.abs(o.x-n.x)<o.size&&n.y<o.y&&n.y>o.y-o.size*2)?.32:1;drawScenery(c,o,s,quiet);c.globalAlpha=1;}})),...BUILDINGS.map((b,i)=>({...b,y:b.y+b.h,draw:()=>{c.save();if(s.player.x>b.x-25&&s.player.x<b.x+b.w+25&&s.player.y<b.y+b.h&&s.player.y>b.y-170)c.globalAlpha=.38;drawBuilding(c,b,s.zone,i);c.restore();}})).filter(visible)];
 for(const n of folks.filter(visible))things.push({...n,draw:()=>drawNpc(c,n,s,quiet)});
 for(const e of s.enemies.filter(e=>(!e.dead||visibleDeath(s,e))&&visible(e)))things.push({...e,draw:()=>{
  if(s.target===e.id&&!e.dead){c.strokeStyle='#efc97b';c.lineWidth=2;c.beginPath();c.ellipse(e.x,e.y+4,FOES[e.type].kind==='boss'?39:27,13,0,0,Math.PI*2);c.stroke();}
  drawActor(c,e,s,{reduced:quiet});
 }});
 things.push({...s.player,draw:()=>drawActor(c,s.player,s,{hero:true,reduced:quiet})});things.sort((a,b)=>a.y-b.y).forEach(o=>o.draw());
 drawEffects(c,s);drawParticles(c);
 c.restore();
 const lights=nodes(s).filter(n=>n.kind==='rest').map(n=>({x:n.x,y:n.y-8,r:n.id==='campfire'||String(n.id).endsWith('-hearth')?220:150,str:1,color:'#ff9a4a38'}));
 for(const n of people(s))lights.push({x:n.x,y:n.y-12,r:92,str:.55,color:'#ffd8a018'});
 if(s.zone==='march')lights.push({x:250,y:900,r:90,str:.8,color:'#ff8a3a30'},{x:470,y:900,r:90,str:.8,color:'#ff8a3a30'},{x:300,y:1040,r:90,str:.8,color:'#ff8a3a30'},{x:430,y:1048,r:90,str:.8,color:'#ff8a3a30'});
 if(s.zone==='forge')lights.push({x:1060,y:220,r:170,str:.9,color:'#ff7a3038'},{x:1730,y:230,r:170,str:.9,color:'#ff7a3038'},{x:1770,y:1400,r:170,str:.9,color:'#ff7a3038'});
 applyLighting(c,s,view,w,h,dpr,lights);
 atmosphereWash(c,w,h,s.zone);
 c.save();c.translate(w/2-cx*scale+kick.x,h/2-cy*scale+kick.y);c.scale(scale,scale);
 for(const e of s.enemies.filter(e=>!e.dead&&e.mark))telegraph(c,e.mark);
 // Nameplates remain above foreground foliage, rather than being hidden by it.
 const plates=[];
 for(const n of folks.filter(visible)){const crowded=dist(n,s.player)<78,nx=crowded?n.x+(n.x>=s.player.x?28:-28):n.x,ny=aboveRoof(nx,n.y-69,s.zone);plates.push({text:n.name,x:nx,y:ny,color:'#f0e2bd',size:12});if(questMark(s,n.id))plates.push({text:questMark(s,n.id),x:nx,y:ny-22,color:'#ffd879',size:22});}
 for(const e of s.enemies.filter(e=>!e.dead&&visible(e)&&(dist(e,s.player)<350||s.target===e.id))){const boss=FOES[e.type].kind==='boss',close=dist(e,s.player)<90,ex=close?e.x+(e.x>=s.player.x?34:-34):e.x;let by=aboveRoof(e.x,e.y-(boss?114:close?96:62),s.zone);const screenY=view.h/2+(by-view.cy)*view.scale;if(screenY>view.h-230)by-=(screenY-(view.h-230))/view.scale;plates.push({text:FOES[e.type].name,x:ex,y:by,color:'#f0c9b0',size:11,bar:e});}
 const melee=s.enemies.some(e=>!e.dead&&dist(e,s.player)<90),ashCrowded=folks.some(n=>dist(n,s.player)<78);plates.push({text:'Ash',x:s.player.x-(ashCrowded?42:melee?32:0),y:aboveRoof(s.player.x,s.player.y-(ashCrowded||melee?100:73),s.zone),color:'#ffe6a4',size:13});
 if(ui.track&&goal){const bob=Math.sin(visualTime(s)*3)*4,covered=markerCovered(goal,view),panelLeft=view.w-(view.w>1000?308:236),sx=view.w/2+(goal.x-view.cx)*view.scale,mx=covered&&sx>panelLeft-140?view.cx+((panelLeft-150)-view.w/2)/view.scale:goal.x,my=goal.y-188-bob;c.save();c.translate(mx,my);c.rotate(Math.PI/4);c.fillStyle='#1b2420';c.fillRect(-11,-11,22,22);c.fillStyle='#f3d48a';c.fillRect(-8,-8,16,16);c.restore();if(mx===goal.x){c.strokeStyle='#ffe6a4';c.lineWidth=2;c.beginPath();c.moveTo(goal.x,my+14);c.lineTo(goal.x,goal.y-78);c.stroke();}plates.push({text:trackedObjective(s,ui.quest).title,x:mx,y:my-18,color:'#ffe6a4',size:13});edgeChevron(c,goal,view,covered);}
 for(const plate of stackLabels(plates)){label(c,plate.text,plate.x,plate.y,plate.color,plate.size);if(plate.bar){const max=plate.bar.maxHp||FOES[plate.bar.type].hp;c.fillStyle='#182431';c.fillRect(plate.x-26,plate.y+7,52,5);c.fillStyle='#d48368';c.fillRect(plate.x-26,plate.y+7,52*Math.max(0,plate.bar.hp)/max,5);}}
 c.restore();
 return view;
}
