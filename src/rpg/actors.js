import {observeActor} from './animation.js';
let source,actors=new Map(),heroView={asset:'knight',action:'idle',frame:0,direction:'right',reducedMotion:false},lastCooldowns={},spellSerial=0;
export const animationStatus=()=>({...heroView});
export const actorView=key=>actors.get(key);
export function setAnimationStatus(view){heroView={...heroView,...view};}
export function observeWorld(s){
 if(source!==s){source=s;actors=new Map();lastCooldowns={...s.cooldowns};spellSerial=0;}
 if(['fire','mend','nova','aegis','riposte','pyre','ward'].some(id=>s.cooldowns[id]>(lastCooldowns[id]||0)+.05))spellSerial++;
 lastCooldowns={...s.cooldowns};
 const player={...s.player,dead:s.mode==='fallen'};
 actors.set('ash',observeActor(actors.get('ash'),player,s.time,{attack:s.cooldowns.slash,cast:spellSerial}));
 for(const e of s.enemies){const key=s.zone+e.id;actors.set(key,observeActor(actors.get(key),{...e,face:e.aggro?Math.atan2(s.player.y-e.y,s.player.x-e.x):0},s.time));}
}
export const visibleDeath=(s,e)=>e.dead&&s.time-(actors.get(s.zone+e.id)?.deathAt??-100)<1.1;
