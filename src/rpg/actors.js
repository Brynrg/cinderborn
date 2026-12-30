import {FOES,dist} from './data.js';
import {sheet,npcArt,heroArt} from './art.js';
import {observeActor,actorPose} from './animation.js';
let source,actors=new Map(),heroView={},lastCooldowns={},spellSerial=0;
export const animationStatus=()=>({...heroView});
export function observeWorld(s){
 if(source!==s){source=s;actors=new Map();lastCooldowns={...s.cooldowns};spellSerial=0;}
 if(['fire','mend','nova','aegis'].some(id=>s.cooldowns[id]>(lastCooldowns[id]||0)+.05))spellSerial++;lastCooldowns={...s.cooldowns};
 const player={...s.player,dead:s.mode==='fallen'};
 actors.set('ash',observeActor(actors.get('ash'),player,s.time,{attack:s.cooldowns.slash,cast:spellSerial,dash:s.player.dash||0}));
 for(const e of s.enemies){const key=s.zone+e.id;actors.set(key,observeActor(actors.get(key),{...e,face:e.aggro?Math.atan2(s.player.y-e.y,s.player.x-e.x):0},s.time));}
}
function ellipse(c,x,y,rx,ry,color){c.fillStyle=color;c.beginPath();c.ellipse(x,y,rx,ry,0,0,Math.PI*2);c.fill();}
function glow(c,x,y,r,color){const g=c.createRadialGradient(x,y,0,x,y,r);g.addColorStop(0,color);g.addColorStop(1,'transparent');c.fillStyle=g;c.fillRect(x-r,y-r,r*2,r*2);}
function wolf(c,e,v,t,pose='idle'){
 const k=['hound','ashhound','stalker'].includes(e.type)?1.52:1.22,step=v.moving||pose==='walk'?Math.sin(t*18)*8:Math.sin(t*3)*1.4,face=Math.cos(v.face)<0?-1:1;
 const crouch=pose==='windup'?10:pose==='attack'?-6:pose==='hit'?4:0,lunge=pose==='attack'?14:pose==='dodge'?-6:0;
 const dark=e.type==='ashhound'?'#3a2224':'#1a2428',fur=e.type==='stalker'?'#5a7a70':e.type==='ashhound'?'#8a4e38':'#6a7a74',light=e.type==='ashhound'?'#d09060':'#c8c4a8';
 c.save();c.translate(e.x+face*lunge,e.y+crouch);c.scale(face*k,k);ellipse(c,0,5,34,10,'#080c10cc');
 c.strokeStyle=dark;c.lineWidth=8;c.lineCap='round';for(const [x,dir] of [[-18,1],[-8,-1],[12,-1],[22,1]]){c.beginPath();c.moveTo(x,-8);c.lineTo(x+step*dir,4);c.lineTo(x+step*dir+6,5);c.stroke();}
 c.fillStyle=dark;c.beginPath();c.moveTo(-24,-10);c.lineTo(-42,-24-step/2);c.lineTo(-48,-42);c.lineTo(-30,-28);c.lineTo(-14,-20);c.fill();
 c.fillStyle=fur;c.beginPath();c.moveTo(-26,-10);c.lineTo(-24,-30);c.lineTo(-8,-36);c.lineTo(14,-30);c.lineTo(24,-46);c.lineTo(28,-32);c.lineTo(40,-34);c.lineTo(48,-22);c.lineTo(46,-14);c.lineTo(30,-12);c.lineTo(18,-5);c.lineTo(-14,-6);c.closePath();c.fill();c.strokeStyle=dark;c.lineWidth=2;c.stroke();
 c.fillStyle=light;c.beginPath();c.moveTo(-16,-28);c.lineTo(-6,-26);c.lineTo(2,-30);c.lineTo(10,-24);c.lineTo(18,-25);c.lineTo(12,-18);c.lineTo(-12,-20);c.fill();
 c.fillRect(-16,-18,4,3);c.fillRect(-7,-15,5,3);c.fillRect(4,-20,4,3);c.fillRect(32,-18,11,3);c.fillStyle=dark;c.fillRect(38,-26,8,4);c.fillRect(26,-32,4,4);
 c.fillStyle=pose==='windup'?'#ff5a3a':'#ffb060';c.fillRect(28,-28,4,4);glow(c,30,-26,10,pose==='windup'?'#ff5a3a88':'#ffb06055');
 c.fillStyle='#f2e5c5';c.fillRect(36,-14,3,5);
 if(pose==='windup'){c.strokeStyle='#ff8a6088';c.lineWidth=2;c.beginPath();c.ellipse(8,-8,28,12,0,0,Math.PI*2);c.stroke();}
 if(pose==='attack'){c.strokeStyle='#ffe2a8';c.lineWidth=3;c.beginPath();c.moveTo(44,-16);c.lineTo(60,-8);c.stroke();c.fillStyle='#fff1d2';c.fillRect(46,-18,3,6);}
 if(pose==='hit'){c.fillStyle='#ffd0b0aa';c.fillRect(-8,-22,18,4);}
 c.restore();
}
const wolves=new Map();
function wolfSprite(c,e,v,t,pose){
 const frame=v.moving?Math.floor(t*12)%6:6,key=e.type+':'+frame+':'+pose;let image=wolves.get(key);
 if(!image){image=document.createElement('canvas');image.width=120;image.height=90;const ctx=image.getContext('2d');ctx.scale(.5,.5);wolf(ctx,{...e,x:110,y:118},{...v,face:0,moving:pose==='walk'},frame===6?0:frame*Math.PI/9,pose);wolves.set(key,image);}
 c.save();c.imageSmoothingEnabled=false;c.translate(e.x,e.y);if(Math.cos(v.face)<0)c.scale(-1,1);c.drawImage(image,-110,-118,220,180);c.restore();
}
function wisp(c,e,v,t){
 const color=e.type==='shade'?'#c8b0ff':'#b7f3e6',bob=Math.sin(t*3)*7,wind=e.windup>0,hit=v&&t-(v.hitAt||0)<.16;
 glow(c,e.x,e.y-24,78,color+(wind?'66':'34'));ellipse(c,e.x,e.y,26,9,'#081018aa');
 c.save();c.translate(e.x,e.y-28+bob);if(v.dead)c.globalAlpha=.35;if(hit)c.filter='brightness(1.8)';c.fillStyle=color+'dd';c.beginPath();c.moveTo(0,-34);c.bezierCurveTo(34,-22,24,2,16,24);c.lineTo(4,15);c.lineTo(-3,28);c.lineTo(-18,15);c.bezierCurveTo(-26,-4,-16,-18,0,-34);c.fill();c.fillStyle='#f4fff8';c.fillRect(-10,-7,6,9);c.fillRect(5,-7,6,9);c.restore();
 for(let i=0;i<8;i++){const a=t*1.6+i*.8;ellipse(c,e.x+Math.cos(a)*32,e.y-26+Math.sin(a)*22,2.6,2.6,color+'bb');}
 if(wind){c.strokeStyle=color;c.lineWidth=2;c.beginPath();c.ellipse(e.x,e.y+2,30,12,0,0,Math.PI*2);c.stroke();}
}
const enemyArt=e=>e.type==='archivist'?'archer-purple':e.type==='marksman'?'archer-red':e.type==='judge'?'warrior-purple':e.type==='warden'?'warrior-blue':'warrior-red';
export function drawNpc(c,n,s,reduced){
 const key=npcArt(n.id),col=reduced?0:Math.floor(s.time*5+n.x)%6;
 ellipse(c,n.x,n.y+3,18,7,'#0b101888');
 if(!sheet(c,key,n.x,n.y,{col,scale:key.startsWith('pawn')?1.12:.86}))ellipse(c,n.x,n.y-20,12,24,n.color);
}
export function drawActor(c,u,s,{hero=false,reduced=false}={}){
 const v=actors.get(hero?'ash':s.zone+u.id);if(!v)return;
 const t=reduced?0:s.time,boss=!hero&&FOES[u.type].kind==='boss';
 if(v.dead){if(s.time-v.deathAt<.85){glow(c,u.x,u.y-10,40,'#ffb07033');sheet(c,'death',u.x,u.y,{cell:128,col:Math.min(6,Math.floor((s.time-v.deathAt)*10)),scale:boss?1.4:.95,foot:92});}return;}
 const key=hero?heroArt(s):enemyArt(u),pose=actorPose(v,s.time,{kind:key.split('-')[0],windup:u.windup,duration:u.mark?.duration||.65,reduced,dash:hero?u.dash||0:0});
 if(hero)heroView={asset:key,action:pose.action,frame:pose.col,direction:pose.flip?'left':'right',facing:pose.facing,reducedMotion:reduced};
 const recoil=s.time-v.hitAt<.16?(hero?-7:6):0,bob=!reduced&&pose.action==='idle'?Math.sin(t*3.2)*1.4:0,lean=pose.facing==='up'?-2:pose.facing==='down'?2:0;
 c.save();c.translate(recoil*(pose.flip?-1:1),bob+lean);
 if(s.time-v.hitAt<.16)c.filter='brightness(1.9)';
 if(!hero&&FOES[u.type].kind==='beast')wolfSprite(c,u,v,t,u.windup>0?'windup':s.time-v.attackAt<.28?'attack':s.time-v.hitAt<.16?'hit':v.moving?'walk':'idle');
 else if(!hero&&FOES[u.type].kind==='spirit')wisp(c,u,v,t);
 else {
  const scale=hero?(key.startsWith('pawn')?1.2:.94):boss?1.28:.88;
  ellipse(c,u.x,u.y+3,hero?28:22,hero?11:8,'#080c12aa');
  if(hero){ellipse(c,u.x,u.y+2,27,11,'#f6c97533');c.strokeStyle='#f1d08baa';c.lineWidth=1.5;c.beginPath();c.ellipse(u.x,u.y+2,27,11,0,0,Math.PI*2);c.stroke();glow(c,u.x,u.y-18,42,'#ffb15a18');}
  if(hero&&u.dash>0&&!reduced){for(let i=4;i>0;i--)sheet(c,key,u.x-Math.cos(u.face)*i*18,u.y-Math.sin(u.face)*i*18,{...pose,scale,alpha:.1*(5-i)});}
  if(!sheet(c,key,u.x,u.y,{...pose,scale,filter:s.time-v.hitAt<.16?'brightness(1.9)':'none'}))ellipse(c,u.x,u.y-23,15,26,hero?'#dca265':FOES[u.type].color);
  if(pose.action==='windup'){c.strokeStyle='#ffb080cc';c.lineWidth=2;c.beginPath();c.ellipse(u.x,u.y+3,26,10,0,0,Math.PI*2);c.stroke();}
  if(boss){const color=u.type==='archivist'?'#c4a4ff':u.type==='judge'?'#f6d486':'#f59c64';glow(c,u.x,u.y-42,78,color+'33');c.strokeStyle=color+'aa';c.lineWidth=2;c.beginPath();c.ellipse(u.x,u.y+4,38,14,0,0,Math.PI*2);c.stroke();
   if(u.type==='judge'){c.fillStyle='#e7bc60';c.beginPath();c.moveTo(u.x-18,u.y-96);c.lineTo(u.x-18,u.y-112);c.lineTo(u.x-8,u.y-102);c.lineTo(u.x,u.y-116);c.lineTo(u.x+8,u.y-102);c.lineTo(u.x+18,u.y-112);c.lineTo(u.x+18,u.y-96);c.closePath();c.fill();}
   if(u.type==='archivist')for(let i=0;i<3;i++){const a=t*1.5+i*Math.PI*2/3;c.save();c.translate(u.x+Math.cos(a)*46,u.y-46+Math.sin(a)*16);c.rotate(Math.sin(a)*.2);c.fillStyle='#efe4c4';c.fillRect(-6,-9,12,18);c.fillStyle='#79828a';c.fillRect(-3,-4,6,2);c.fillRect(-3,0,6,2);c.restore();}
  }
 }
 if(hero&&u.shield>0){c.strokeStyle='#c8f0ffcc';c.lineWidth=3;c.beginPath();c.ellipse(u.x,u.y-30,40,54,0,0,Math.PI*2);c.stroke();glow(c,u.x,u.y-22,62,'#a7e4ff2a');}
 if(hero&&s.time-v.castAt<.6){const a=(s.time-v.castAt)/.6;c.strokeStyle='#f4bb68cc';c.lineWidth=3;c.beginPath();c.ellipse(u.x,u.y+2,22+a*42,9+a*18,0,0,Math.PI*2);c.stroke();glow(c,u.x,u.y-20,50,'#ffb15a33');}
 c.restore();
}
export const visibleDeath=(s,e)=>e.dead&&s.time-(actors.get(s.zone+e.id)?.deathAt??-100)<.85;
