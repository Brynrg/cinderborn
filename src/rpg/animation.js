// Presentation-only state: never written into the player's save.
export function observeActor(previous,u,time,{attack=0,cast=0,dash=0}={}){
 if(!previous)return {x:u.x,y:u.y,hp:u.hp,dead:!!u.dead,time,attack,cast,dash,windup:u.windup||0,face:u.face||0,moving:false,hitAt:-100,attackAt:-100,castAt:-100,deathAt:-100,dashAt:-100};
 if(previous.time===time&&previous.hp===u.hp&&previous.attack===attack&&previous.cast===cast&&previous.dash===dash)return previous;
 const moved=Math.hypot(u.x-previous.x,u.y-previous.y)>.1;
 return {...previous,x:u.x,y:u.y,hp:u.hp,dead:!!u.dead,time,attack,cast,dash,windup:u.windup||0,
  face:moved?Math.atan2(u.y-previous.y,u.x-previous.x):(u.face??previous.face),moving:moved,
  hitAt:u.hp<previous.hp?time:previous.hitAt,
  attackAt:attack>previous.attack+.05||previous.windup>0&&!u.windup?time:previous.attackAt,
  castAt:cast>previous.cast+.05?time:previous.castAt,
  dashAt:dash>previous.dash+.02?time:previous.dashAt,
  deathAt:u.dead&&!previous.dead?time:previous.deathAt};
}
function facingOf(face){return Math.sin(face)>.55?'down':Math.sin(face)<-.55?'up':'side';}
export function actorPose(v,time,{kind='warrior',windup=0,duration=1.25,reduced=false,dash=0}={}){
 const flip=Math.cos(v.face)<-.1,clock=reduced?0:time,facing=facingOf(v.face);
 const idleRow=kind==='warrior'?(facing==='down'?4:facing==='up'?6:0):kind==='pawn'&&facing==='up'?4:0;
 const walkRow=kind==='warrior'?(facing==='down'?4:facing==='up'?6:1):kind==='pawn'&&facing==='up'?5:1;
 const strikeRow=kind==='warrior'?(facing==='down'?5:facing==='up'?7:2):2;
 if(v.dead)return {action:'death',col:Math.min(6,Math.floor((time-v.deathAt)*10)),row:0,flip,cell:128,facing};
 if(time-v.hitAt<.18)return {action:'hit',col:kind==='pawn'?0:1,row:idleRow,flip,facing};
 if(dash>0||time-v.dashAt<.22)return {action:'dodge',col:Math.min(5,Math.floor(clock*14)%6),row:walkRow,flip,facing};
 if(windup>0)return {action:'windup',col:Math.min(2,Math.floor((1-windup/duration)*3)),row:kind==='archer'?2:strikeRow,flip,facing};
 if(time-v.attackAt<.34)return {action:'attack',col:3+Math.min(2,Math.floor((time-v.attackAt)*10)),row:kind==='archer'?2:kind==='pawn'?2:strikeRow,flip,facing};
 if(time-v.castAt<.6)return {action:'cast',col:Math.min(5,Math.floor((time-v.castAt)*10)),row:kind==='pawn'?4:kind==='archer'?2:idleRow,flip,facing};
 if(v.moving)return {action:'walk',col:Math.floor(clock*10)%6,row:walkRow,flip,facing};
 return {action:'idle',col:Math.floor(clock*5)%6,row:idleRow,flip,facing};
}
