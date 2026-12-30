import {FOES,SKILLS,CAMP,dist,stats,clamp,enemyById,skillCost,skillCooldown,potionHeal,skillUnlocked,exposed,fireHeat,firePower,heatDecay,roadWarned} from './data.js';
import {isBoss,isCampaignBoss,isElite,damageMultiplier,attackPlan,foePlan} from './encounters.js';
import {move,pathTo} from './world.js';
import {gainXP,giveItem,notice,effect} from './state.js';
import {regionData} from './regions.js';
import {people} from './story.js';
import {inDanger} from './telegraphs.js';
import {bossBound} from './campaign-story.js';
export const alive=s=>s.enemies.filter(e=>!e.dead);
export function selectTarget(s,id){const e=enemyById(s,id);if(!e||e.dead)return;s.target=id;s.auto=true;s.path=[];}
export function navigate(s,p){s.path=pathTo(s.player,p,s.zone);s.auto=false;if(!s.path.length){const roads=regionData(s.zone).roads.flat().map(([x,y])=>({x,y}));const towardGoal=roads.slice().sort((a,b)=>dist(a,p)-dist(b,p));const towardAsh=roads.slice().sort((a,b)=>dist(a,s.player)-dist(b,s.player));for(const road of [...towardGoal,...towardAsh]){s.path=pathTo(s.player,road,s.zone);if(s.path.length)break;}notice(s,s.path.length?'That ground is blocked. Ash is heading for the nearest road.':'That ground cannot be reached. Try the road or a bridge.');}}
export function nearestEnemy(s,range=440){return alive(s).filter(e=>dist(e,s.player)<range).sort((a,b)=>dist(a,s.player)-dist(b,s.player))[0];}
export function cycleTarget(s){const near=alive(s).filter(e=>dist(e,s.player)<500).sort((a,b)=>dist(a,s.player)-dist(b,s.player));if(near.length){s.target=near[(near.findIndex(e=>e.id===s.target)+1)%near.length].id;s.auto=false;}}
function kill(s,e){
 e.dead=true;e.hp=0;e.recovery=0;e.aggro=false;e.windup=0;e.mark=null;e.respawn=s.time+45;s.kills++;
 const def=FOES[e.type];s.player.coins+=def.coins;gainXP(s,def.xp);effect(s,e.x,e.y-15,`+${def.xp} XP · ${def.coins} crowns`,'#e8ce82');
 if(s.target===e.id){s.target=null;s.auto=false;s.path=[];}
 if(s.quests.bounty&&['wolf','raider'].includes(e.type))s.quests.bountyKills=Math.min(3,s.quests.bountyKills+1);
 if(e.id==='seal-warden'){giveItem(s,'aegis');notice(s,'The northern seal is unwarded.','gold');}
 if(e.id==='bailiff')notice(s,'Kargan is coming to the eastern foundry. Meet him by the open road.','gold');
 if(e.id==='archivist')notice(s,'Torin joins you at the archive. The recovered names await your decision.','gold');
 if(e.id==='first-judge'&&s.campaign.echoActive){s.campaign.echoActive=false;s.campaign.echoes++;s.player.coins+=80;notice(s,`Echo ${s.campaign.echoes} defeated · 80 bonus crowns`,'gold');}
 if(e.id==='arbiter')notice(s,'The Conclave road is open.','gold');
 if(e.id==='hollowfang')notice(s,'Hollowfang falls. The caravan cache is unguarded.','gold');
}
function hitEnemy(s,e,amount,fire=false){if(!e||e.dead)return;const ward=bossBound(s,e);if(ward){notice(s,ward);return;}amount=Math.round(amount*damageMultiplier(e));e.hp-=amount;e.aggro=true;s.combat=4;effect(s,e.x,e.y-35,String(amount),fire?'#ffac63':'#fff0cb');if(e.hp<=0)kill(s,e);}
function hurt(s,amount){if(s.player.dash>0||s.player.evade>0){effect(s,s.player.x,s.player.y-35,'Evaded','#d7f3ff');return;}amount=Math.round(amount*(s.player.shield>0?.5:1)*(exposed(s)?1.15:1));s.player.hp=Math.max(0,s.player.hp-amount);s.combat=5;effect(s,s.player.x,s.player.y-35,`−${amount}`,'#ff8c7c');if(s.player.hp<=0){s.mode='fallen';s.auto=false;s.path=[];notice(s,'Ash has fallen. Iona can bring you back to the last hearth.');}}
export function cast(s,id){
 if(s.mode!=='playing'||s.dialogue)return false;
 const p=s.player;if(!skillUnlocked(s,id))return false;if(s.cooldowns[id]>0){if(id==='dash')notice(s,'Veilstep is still recovering. Step out of the red circle.');return false;}
 if(id==='potion'){
  if(!p.potions||p.hp>=stats(s).maxHp)return false;p.potions--;p.hp=Math.min(stats(s).maxHp,p.hp+potionHeal(s));s.cooldowns.potion=8;effect(s,p.x,p.y-35,`+${potionHeal(s)}`,'#bde0ad');return true;
 }
 const skill=SKILLS.find(k=>k.id===id);if(s.cooldowns[id]>0){if(id==='dash')notice(s,'Veilstep is still recovering. Step out of the red circle.');return false;}if(!skill||p.energy<skillCost(s,id)){notice(s,'Not enough focus. It regenerates while you fight.');return false;}
 let e=enemyById(s,s.target);if(!e||e.dead||(id==='slash'&&dist(p,e)>90))e=nearestEnemy(s,id==='slash'?90:440);
 if(id==='slash'||id==='fire'){
  const range=id==='slash'?90:440;
  if(!e||dist(p,e)>range){if(id==='fire')notice(s,'Select an enemy within Firebrand range.');return false;}
  p.face=Math.atan2(e.y-p.y,e.x-p.x);s.target=e.id;
  if(id==='fire'){const first=s.heat<1,power=firePower(s);s.heat=Math.min(100,s.heat+fireHeat(s));s.effects.push({kind:'beam',x:p.x,y:p.y,tx:e.x,ty:e.y,life:.25,total:.25});if(first)notice(s,'Forbidden fire raises suspicion. Later casts hit harder. At 60, strikes against you hit harder.','danger');hitEnemy(s,e,power,true);}
  else{s.effects.push({kind:'slash',x:p.x,y:p.y,angle:p.face,life:.18,total:.18});hitEnemy(s,e,stats(s).atk);}
 }
 if(id==='mend'){if(p.hp>=stats(s).maxHp)return false;const n=38+(s.quests.herbsDone?10:0)+(s.campaign.medicine?20:0)+Math.max(0,s.player.level-5)*2;p.hp=Math.min(stats(s).maxHp,p.hp+n);effect(s,p.x,p.y-35,`+${n}`,'#bde0ad');}
 if(id==='nova'){const foes=alive(s).filter(e=>dist(e,p)<220);if(!foes.length){notice(s,'Move within 22m of an enemy for Cinderwake.');return false;}const power=firePower(s,1.2);for(const foe of foes)hitEnemy(s,foe,power,true);s.heat=Math.min(100,s.heat+fireHeat(s,25));s.effects.push({kind:'impact',x:p.x,y:p.y,r:220,life:.6,total:.6});}
 if(id==='aegis'){p.shield=5;effect(s,p.x,p.y-35,'NAMEWARD','#b9e0f5');}
 if(id==='dash'){p.dash=.14;p.evade=.72;s.path=[];s.auto=false;effect(s,p.x,p.y-40,'VEILSTEP','#d7f3ff');}
 p.energy-=skillCost(s,id);s.cooldowns[id]=skillCooldown(s,id);return true;
}
function toward(u,p,speed,dt,zone){const d=dist(u,p);if(d<3)return true;const n=Math.min(speed*dt,d);move(u,(p.x-u.x)/d*n,(p.y-u.y)/d*n,14,zone);return d<speed*dt+3;}
function clearOfPeople(s,e,dt){for(const n of people(s)){const gap=dist(e,n);if(gap<78){const d=gap||1,dx=gap?(e.x-n.x)/d:0,dy=gap?(e.y-n.y)/d:1;move(e,dx*180*dt,dy*180*dt,14,s.zone);}}}
function updateEnemy(s,e,dt){
 const def=FOES[e.type],p=s.player,camp=regionData(s.zone).camp;
 if(e.dead){if(['wolf','raider'].includes(e.type)&&s.time>e.respawn&&dist(p,{x:e.homeX,y:e.homeY})>550){e.dead=false;e.hp=def.hp;e.x=e.homeX;e.y=e.homeY;e.wait=1;}return;}
 if(bossBound(s,e))return;
 e.wait=Math.max(0,e.wait-dt);e.recovery=Math.max(0,(e.recovery||0)-dt);
 const reach=(def.kind==='boss'?260:e.type==='wolf'&&s.zone==='march'?148:210)+(roadWarned(s)&&s.zone==='forge'&&['enforcer','marksman','ashhound'].includes(e.type)?55:0);
 if(dist(e,p)<reach&&dist(p,camp)>280)e.aggro=true;
 if(!e.aggro){clearOfPeople(s,e,dt);if(e.hp<def.hp)e.hp=Math.min(def.hp,e.hp+dt);return;}
 const leash=e.type==='wolf'&&s.zone==='march'?340:470;
 if(dist(p,{x:e.homeX,y:e.homeY})>leash||dist(p,camp)<280){e.aggro=false;e.windup=0;e.mark=null;e.recovery=0;e.attackIndex=0;e.x=e.homeX;e.y=e.homeY;return;}
 s.combat=Math.max(s.combat,1);
 clearOfPeople(s,e,dt);
 const post=e.type==='jailer'?170:0;
 if(post&&dist(p,{x:e.homeX,y:e.homeY})>post+50){e.windup=0;e.mark=null;toward(e,{x:e.homeX,y:e.homeY},def.speed,dt,s.zone);return;}
 if(e.windup>0){
  e.windup=Math.max(0,e.windup-dt);if(e.windup<=0){const dodged=e.mark&&!inDanger(p,e.mark);if(e.mark&&inDanger(p,e.mark))hurt(s,def.atk+(['commander','judge'].includes(e.type)&&(e.hp<def.hp/2||s.campaign.echoActive)?14:0));else if(dodged)effect(s,p.x,p.y-35,'Evaded','#d7f3ff');s.effects.push({kind:'impact',...e.mark,life:.3,total:.3});e.mark=null;const opening=e.type!=='judge'||e.attackIndex%2===0;e.recovery=isBoss(e)&&opening?2.4:isElite(e)&&dodged?1.5:dodged?(e.type==='wolf'?1.7:.9):0;e.wait=isBoss(e)?opening?2.4:.45:isElite(e)&&dodged?1.5:dodged&&e.type==='wolf'?1.7:1.25;}return;
 }
 if(e.recovery>0)return;
 const range=def.range;
 if(['marksman','wisp'].includes(e.type)&&dist(e,p)<130){const d=dist(e,p)||1;move(e,(e.x-p.x)/d*def.speed*dt,(e.y-p.y)/d*def.speed*dt,14,s.zone);}
 else if(dist(e,p)>Math.max(range*.8,74))toward(e,p,def.speed*(['commander','judge'].includes(e.type)&&(e.hp<def.hp/2||s.campaign.echoActive)?1.3:1),dt,s.zone);
 else if(dist(e,p)<70&&!people(s).some(n=>dist(e,n)<80)){const d=dist(e,p)||1;move(e,(e.x-p.x)/d*110*dt,(e.y-p.y)/d*110*dt,14,s.zone);}
 for(const other of s.enemies){if(other===e||other.dead)continue;const gap=dist(e,other);if(gap>0&&gap<58){const d=gap;move(e,(e.x-other.x)/d*90*dt,(e.y-other.y)/d*90*dt,14,s.zone);}}
 clearOfPeople(s,e,dt);
 if(post&&dist(e,{x:e.homeX,y:e.homeY})>post)toward(e,{x:e.homeX,y:e.homeY},def.speed,dt,s.zone);
 if(dist(e,p)<=(isCampaignBoss(e)?440:Math.max(range,78))&&!e.wait){
  const boss=isBoss(e);e.mark=boss?attackPlan(e,p,s.campaign.echoActive,s.campaign.echoes):foePlan(e,p)||{x:p.x,y:p.y,r:48};e.windup=e.mark.duration||.65;e.attackIndex=(e.attackIndex||0)+1;
 }
}
export function tick(s,dt,input={}){
 if(s.mode!=='playing'||s.dialogue)return;
 dt=Math.min(.05,dt);s.time+=dt;const p=s.player;
 for(const k of Object.keys(s.cooldowns))s.cooldowns[k]=Math.max(0,s.cooldowns[k]-dt);
 p.shield=Math.max(0,(p.shield||0)-dt);p.evade=Math.max(0,(p.evade||0)-dt);s.combat=Math.max(0,s.combat-dt);p.energy=Math.min(80,p.energy+dt*7);
 if(!s.combat)p.hp=Math.min(stats(s).maxHp,p.hp+dt*3);
 if(s.heat>=60&&!s.heatSpawned){s.heatSpawned=true;notice(s,'Your fire is exposed. Strikes against you hit harder.','danger');}
 if(s.heat<30)s.heatSpawned=false;
 const dx=(input.right?1:0)-(input.left?1:0),dy=(input.down?1:0)-(input.up?1:0);
 if(dx||dy){p.face=Math.atan2(dy,dx);s.path=[];s.auto=false;}
 if(p.dash>0){move(p,Math.cos(p.face)*670*dt,Math.sin(p.face)*670*dt,14,s.zone);p.dash=Math.max(0,p.dash-dt);}
 else if(dx||dy){const n=Math.hypot(dx,dy);move(p,dx/n*190*dt,dy/n*190*dt,14,s.zone);}
 else if(s.auto){const e=enemyById(s,s.target);if(e&&!e.dead){p.face=Math.atan2(e.y-p.y,e.x-p.x);if(dist(p,e)>77){if(!s.path.length)s.path=pathTo(p,e,s.zone);if(s.path[0]&&toward(p,s.path[0],190,dt,s.zone))s.path.shift();}else{s.path=[];cast(s,'slash');}}}
 else if(s.path.length){const foe=alive(s).find(e=>e.aggro&&dist(e,p)<110);if(foe){s.path=[];if(!s.target)s.target=foe.id;const text=`${FOES[foe.type].name} has engaged. Travel stopped.`;if(!s.notices.some(n=>n.text===text&&n.until>s.time))notice(s,text);}else{const next=s.path[0];p.face=Math.atan2(next.y-p.y,next.x-p.x);if(toward(p,next,190,dt,s.zone))s.path.shift();}}
 if(input.attack)cast(s,'slash');
 for(const e of s.enemies){if(s.heat>=60&&(isBoss(e)||['jailer','enforcer','champion'].includes(e.type))&&!bossBound(s,e)&&dist(e,p)<360)e.aggro=true;updateEnemy(s,e,dt);if(s.mode==='fallen')break;}
 if(!p.dash)for(const e of alive(s)){if(!e.aggro)continue;const gap=dist(p,e);if(gap<68){const push=Math.min(68-gap,220*dt),dx=gap?(p.x-e.x)/gap:Math.cos(p.face+Math.PI),dy=gap?(p.y-e.y)/gap:Math.sin(p.face+Math.PI);move(p,dx*push,dy*push,14,s.zone);}}
 for(const f of s.effects)f.life-=dt;s.effects=s.effects.filter(f=>f.life>0);s.notices=s.notices.filter(n=>n.until>s.time);
 s.heat=Math.max(0,s.heat-dt*heatDecay(s));
}
