import {WORLD,FOES,dist} from './data.js';
import {people} from './story.js';
import {nodes,regionData} from './regions.js';
import {trackedObjective} from './guidance.js';

export function fallbackCamera(player,w,h){
 const scale=Math.max(.7,Math.min(1.15,w/1280));
 let cx=Math.max(w/scale/2,Math.min(WORLD.width-w/scale/2,player.x));
 let cy=Math.max(h/scale/2,Math.min(WORLD.height-h/scale/2,player.y));
 return {cx,cy,scale,w,h,mode:'2d'};
}
export function fallbackScreen(view,x,y){return {x:(x-view.cx)*view.scale+view.w/2,y:(y-view.cy)*view.scale+view.h/2};}
export function fallbackWorld(view,sx,sy){return {x:(sx-view.w/2)/view.scale+view.cx,y:(sy-view.h/2)/view.scale+view.cy};}

function oval(c,x,y,rx,ry,color){c.fillStyle=color;c.beginPath();c.ellipse(x,y,rx,ry,0,0,Math.PI*2);c.fill();}
export function drawFallback(canvas,s,ui){
 const rect=canvas.getBoundingClientRect(),dpr=Math.min(devicePixelRatio||1,2),w=rect.width,h=rect.height;
 if(canvas.width!==Math.round(w*dpr)||canvas.height!==Math.round(h*dpr)){canvas.width=Math.round(w*dpr);canvas.height=Math.round(h*dpr);}
 const c=canvas.getContext('2d');c.setTransform(dpr,0,0,dpr,0,0);
 const view=fallbackCamera(s.player,w,h),r=regionData(s.zone);
 c.fillStyle=r.colors[0];c.fillRect(0,0,w,h);
 c.save();c.translate(w/2-view.cx*view.scale,h/2-view.cy*view.scale);c.scale(view.scale,view.scale);
 if(r.river){c.fillStyle='#1c3c44';c.fillRect(r.river.x,0,r.river.w,WORLD.height);c.fillStyle='#6a5340';for(const [y0,hh] of r.river.bridges)c.fillRect(r.river.x-8,y0,r.river.w+16,hh);}
 c.strokeStyle='#8a7354';c.lineWidth=46;c.lineCap='round';
 for(const road of r.roads){c.beginPath();road.forEach((p,i)=>i?c.lineTo(p[0],p[1]):c.moveTo(p[0],p[1]));c.stroke();}
 for(const b of r.buildings){c.fillStyle='#3a332c';c.fillRect(b.x,b.y,b.w,b.h);c.fillStyle=b.roof;c.beginPath();c.moveTo(b.x-8,b.y+18);c.lineTo(b.x+b.w/2,b.y-22);c.lineTo(b.x+b.w+8,b.y+18);c.fill();}
 const goal=trackedObjective(s,ui.quest).target;
 if(ui.track&&goal){c.strokeStyle='#f2d28c88';c.setLineDash([4,10]);c.beginPath();c.moveTo(s.player.x,s.player.y);c.lineTo(goal.x,goal.y);c.stroke();c.setLineDash([]);}
 for(const e of s.enemies.filter(e=>!e.dead&&e.mark)){const m=e.mark;c.fillStyle='#d95d4966';c.strokeStyle='#ffb080';c.lineWidth=3;c.beginPath();if(m.shape==='lane'){c.lineCap='round';c.moveTo(m.x,m.y);c.lineTo(m.x+Math.cos(m.angle)*m.length,m.y+Math.sin(m.angle)*m.length);c.lineWidth=m.r*2;c.stroke();}else{c.arc(m.x,m.y,m.r,0,Math.PI*2);c.fill();c.stroke();}}
 for(const n of nodes(s)){if(s.collected.includes(n.id))continue;oval(c,n.x,n.y,12,8,'#d7c08a');}
 const folk=[...people(s),...s.enemies.filter(e=>!e.dead),s.player].sort((a,b)=>a.y-b.y);
 for(const u of folk){
  const boss=u.type&&FOES[u.type]?.kind==='boss',hero=u===s.player;
  oval(c,u.x,u.y+4,boss?28:16,8,'#0006');
  c.fillStyle=hero?'#d7b07a':u.color||FOES[u.type]?.color||'#c8b89a';
  c.beginPath();c.ellipse(u.x,u.y-18,boss?16:11,boss?28:20,0,0,Math.PI*2);c.fill();
  c.fillStyle='#1a1410';c.font='12px Georgia';c.textAlign='center';c.fillText(hero?'Ash':u.name||FOES[u.type]?.name||'',u.x,u.y-42);
 }
 for(const f of s.effects){c.globalAlpha=f.life/f.total;if(f.kind==='beam'){c.strokeStyle='#ffb060';c.lineWidth=4;c.beginPath();c.moveTo(f.x,f.y);c.lineTo(f.tx,f.ty);c.stroke();}else if(f.text){c.fillStyle=f.color||'#f5d28a';c.fillText(f.text,f.x,f.y);}c.globalAlpha=1;}
 c.restore();
 return view;
}
