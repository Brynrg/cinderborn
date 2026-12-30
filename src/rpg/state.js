import {CAMP,SPAWNS,FOES,ITEMS,stats,levelCost,clamp,WORLD,TALENT_CAP} from './data.js';
import {REGIONS,regionData,allNodes,newEnemies,campaignDefaults,unlocked,foeHp} from './regions.js';
import {CHAPTER_DROPS} from './builds.js';
import {validMark} from './telegraphs.js';
import {emptyTutorial,migrateTutorial,TUTORIAL_IDS} from './tutorial.js';
const V4_HP={wolf:48,raider:46,jailer:80,warden:380,commander:560,hound:115};
const historicalMaxHp=(type,version)=>version===5?FOES[type].hp:version===4?(V4_HP[type]||FOES[type].hp):version===3?(type==='wolf'?30:V4_HP[type]||FOES[type].hp):version===2?({...V4_HP,bailiff:740,archivist:1060,judge:1600}[type]||FOES[type].hp):({...V4_HP,warden:165,commander:235}[type]||FOES[type].hp);
const savedMaxHp=(type,version,id)=>version===5?foeHp(id,type):Math.max(historicalMaxHp(type,version),foeHp(id,type));
export const SAVE_KEY='cinderborn-rpg-v1';
export function createGame(){return {
 version:1,encounterVersion:5,zone:'march',regions:{},campaign:campaignDefaults(),mode:'playing',time:0,player:{...CAMP,hp:100,energy:80,level:1,xp:0,coins:0,potions:3,face:0,dash:0,evade:0,shield:0,ward:0,riposte:0,interrupt:0},
 gear:{weapon:'worn',armor:'cloak'},bag:['worn','cloak'],talents:{steel:0,flame:0,resolve:0},points:0,respecs:0,winch:false,
 quests:{metRook:false,herbs:false,herbsDone:false,bounty:false,bountyKills:0,bountyRuns:0,oath:false,defiant:false,mara:false,brann:false,seal:false,complete:false},
 collected:[],waystones:['campfire'],checkpoint:'campfire',heat:0,heatSpawned:false,cooldowns:{slash:0,fire:0,mend:0,dash:0,potion:0,nova:0,aegis:0,riposte:0,pyre:0,ward:0},
 enemies:newEnemies(),
 target:null,path:[],auto:false,effects:[],notices:[],dialogue:null,kills:0,deaths:0,combat:0,tutorial:emptyTutorial(),
};}
export function notice(s,text,tone='info'){s.notices.unshift({text,tone,until:s.time+5});s.notices=s.notices.slice(0,4);}
export function effect(s,x,y,text,color='#f5d28a'){s.effects.push({x,y,text,color,life:1.2,total:1.2});}
export function gainXP(s,amount){
 s.player.xp+=amount;
 while(s.player.level<20&&s.player.xp>=levelCost(s.player.level)){
  s.player.xp-=levelCost(s.player.level);s.player.level++;s.points++;s.player.hp=stats(s).maxHp;s.player.energy=80;
  notice(s,`Level ${s.player.level} · a talent point is ready. Open Character (C).`,'gold');effect(s,s.player.x,s.player.y-45,'LEVEL UP','#ffdc86');
 }
}
export function giveItem(s,id){if(!s.bag.includes(id)){s.bag.push(id);notice(s,`${ITEMS[id].name} acquired · equip it in Character (C).`,'gold');}}
export function equip(s,id){if(!s.bag.includes(id)||!ITEMS[id])return false;s.gear[ITEMS[id].slot]=id;s.player.hp=Math.min(s.player.hp,stats(s).maxHp);return true;}
export function talent(s,id){if(!Object.hasOwn(s.talents,id)||!s.points||s.talents[id]>=TALENT_CAP)return false;s.talents[id]++;s.points--;if(id==='resolve')s.player.hp+=15;if(s.talents[id]===2)notice(s,`${id==='steel'?'Riposte':id==='flame'?'Pyre':'Ashen Ward'} unlocked · press ${id==='steel'?7:id==='flame'?8:9}.`,'gold');if(s.talents[id]===4)notice(s,`${id==='steel'?'Guardbreak':id==='flame'?'Firebrand now chains':'Mend now wards'}.`,'gold');return true;}
export function respec(s,cost=0){if(s.combat>0)return false;if(s.player.coins<cost)return false;s.player.coins-=cost;s.points+=Object.values(s.talents).reduce((a,b)=>a+b,0);for(const k of Object.keys(s.talents))s.talents[k]=0;s.player.hp=Math.min(s.player.hp,stats(s).maxHp);s.respecs=(s.respecs||0)+1;notice(s,'Talents refunded · open Character (C) to choose a new build.','gold');return true;}
export function travel(s,zone,restId){
 if(!unlocked(s,zone)||s.enemies.some(e=>e.aggro&&!e.dead))return false;
 if(zone!==s.zone){s.regions[s.zone]={enemies:s.enemies};s.enemies=s.regions[zone]?.enemies||newEnemies(zone);delete s.regions[zone];s.zone=zone;}
 const r=regionData(zone),at=r.nodes.find(n=>n.id===(restId||r.hearth)&&n.kind==='rest')||r.camp;
 Object.assign(s.player,{x:at.x,y:at.y,dash:0,shield:0});s.path=[];s.target=null;s.auto=false;s.dialogue=null;s.effects=[];s.heat=0;s.heatSpawned=false;
 s.checkpoint=at.id||r.hearth;if(!s.waystones.includes(s.checkpoint))s.waystones.push(s.checkpoint);
 s.player.hp=stats(s).maxHp;s.player.energy=80;s.player.potions=Math.max(3,s.player.potions);
 for(const e of s.enemies){e.aggro=false;e.windup=0;e.mark=null;e.recovery=0;if(!e.dead){e.x=e.homeX;e.y=e.homeY;}}
 notice(s,`${r.chapter} · ${r.name}`,'gold');return true;
}
export function revive(s){
 const at=allNodes().find(n=>n.id===s.checkpoint);s.combat=0;for(const e of s.enemies)e.aggro=false;travel(s,at?.zone||'march',at?.id);
 s.player.coins=Math.floor(s.player.coins*.9);s.mode='playing';s.heat=0;s.deaths++;
 for(const e of s.enemies){e.attackIndex=0;if(!e.dead)e.hp=foeHp(e.id,e.type);}
 notice(s,'Iona pulls you back from the brink. Your quests and equipment are safe.');
}
export function snapshot(s){const out=structuredClone(s);out.path=[];out.auto=false;out.effects=[];out.notices=[];return out;}
export function save(storage,s){try{storage.setItem(SAVE_KEY,JSON.stringify(snapshot(s)));return true;}catch{return false;}}
const number=(v,min,max)=>Number.isFinite(v)&&v>=min&&v<=max;
export function validSave(s){
 if(!s||![undefined,2,3,4,5].includes(s.encounterVersion)||s.version!==1||!['playing','fallen'].includes(s.mode)||!s.player||!s.quests||!s.gear||!s.talents||!s.cooldowns)return false;
 const p=s.player,b=createGame();
 if(!number(p.x,0,WORLD.width)||!number(p.y,0,WORLD.height)||!number(p.hp,0,1000)||!number(p.energy,0,80)||!Number.isInteger(p.level)||!number(p.level,1,20)||!number(p.xp,0,1e6)||!number(p.coins,0,1e8)||!Number.isInteger(p.potions)||!number(p.potions,0,99)||!number(p.face,-100,100)||!number(p.dash,0,.3))return false;
 if(!Array.isArray(s.bag)||s.bag.some(id=>!Object.hasOwn(ITEMS,id))||!s.bag.includes(s.gear.weapon)||!s.bag.includes(s.gear.armor)||ITEMS[s.gear.weapon]?.slot!=='weapon'||ITEMS[s.gear.armor]?.slot!=='armor')return false;
 if(!Object.keys(b.talents).every(k=>Number.isInteger(s.talents[k])&&number(s.talents[k],0,TALENT_CAP))||!Number.isInteger(s.points)||!number(s.points,0,50))return false;
 if(!Object.keys(b.quests).every(k=>typeof s.quests[k]===typeof b.quests[k]&&(typeof s.quests[k]!=='number'||number(s.quests[k],0,1e7))))return false;
 if(!['time','heat','kills','deaths','combat'].every(k=>number(s[k],0,1e9))||!Object.keys(b.cooldowns).every(k=>number(s.cooldowns[k]??(['nova','aegis','riposte','pyre','ward'].includes(k)?0:undefined),0,15)))return false;
 if(s.respecs!==undefined&&(!Number.isInteger(s.respecs)||!number(s.respecs,0,1e6)))return false;
 if(s.winch!==undefined&&typeof s.winch!=='boolean')return false;
 if(!number(s.player.ward??0,0,5)||!number(s.player.riposte??0,0,4)||!number(s.player.interrupt??0,0,8))return false;
 const zone=s.zone||'march',c=s.campaign||campaignDefaults(),known=allNodes();
 if(!Object.hasOwn(REGIONS,zone)||!unlocked({...s,campaign:c},zone)||!number(p.shield??0,0,5))return false;
 if(!Array.isArray(s.collected)||s.collected.some(k=>!known.some(n=>n.id===k))||!Array.isArray(s.waystones)||s.waystones.some(k=>!known.some(n=>n.id===k&&n.kind==='rest'))||!s.waystones.includes(s.checkpoint))return false;
 if(!Object.entries(campaignDefaults()).every(([k,v])=>typeof c[k]===typeof v))return false;
 if(s.tutorial!==undefined&&(!s.tutorial||!Array.isArray(s.tutorial.seen)||s.tutorial.seen.some(id=>typeof id!=='string'||!TUTORIAL_IDS.includes(id))))return false;
 if(!['','workers','house'].includes(c.forgeChoice)||!['','forged','focus'].includes(c.temper)||!['','mercy','debt'].includes(c.oryn)||!['','publish','conceal'].includes(c.archiveChoice)||!['','free','crown','accord'].includes(c.ending)||!Number.isInteger(c.bellStep)||!number(c.bellStep,0,2)||!Number.isInteger(c.echoes)||!number(c.echoes,0,1e6))return false;
 const validEnemies=(enemies,id)=>Array.isArray(enemies)&&regionData(id).spawns.every(([key,type])=>enemies.some(e=>e?.id===key&&e.type===type)||(s.encounterVersion!==5&&id==='march'&&['north-watch','quarry-reaver'].includes(key)))&&enemies.every(e=>regionData(id).spawns.some(([key,type])=>e?.id===key&&e.type===type)&&(e.recovery===undefined||number(e.recovery,0,2.4))&&(e.attackIndex===undefined||(Number.isInteger(e.attackIndex)&&number(e.attackIndex,0,1e7)))&&number(e.x,0,WORLD.width)&&number(e.y,0,WORLD.height)&&number(e.hp,0,savedMaxHp(e.type,s.encounterVersion,e.id))&&typeof e.dead==='boolean'&&number(e.windup,0,2)&&number(e.wait,0,10)&&number(e.respawn,0,1e9)&&validMark(e.mark));
 if(!validEnemies(s.enemies,zone))return false;
 if(s.regions!==undefined&&(!s.regions||Array.isArray(s.regions)||!Object.entries(s.regions).every(([id,r])=>Object.hasOwn(REGIONS,id)&&id!==zone&&unlocked({...s,campaign:c},id)&&validEnemies(r?.enemies,id))))return false;

 return true;
}
function ensureSpawns(enemies,zone){
 const fresh=newEnemies(zone);
 for(const spawn of fresh)if(!enemies.some(e=>e.id===spawn.id))enemies.push(spawn);
 return enemies;
}
function grantMigratedGear(s){
 const march=s.zone==='march'?s.enemies:s.regions.march?.enemies;if(!march)return;
 const dead=id=>march.find(e=>e.id===id)?.dead;
 if(dead('north-jailer'))giveItemQuiet(s,'manacles');
 if(dead('south-jailer')||s.quests?.brann){giveItemQuiet(s,'hammer');s.winch=true;}
 if(s.quests?.oath)giveItemQuiet(s,'lantern');
 if(s.quests?.herbsDone)giveItemQuiet(s,'wrap');
 if((s.quests?.bountyRuns||0)>0)giveItemQuiet(s,'hook');
}
function giveItemQuiet(s,id){if(ITEMS[id]&&!s.bag.includes(id))s.bag.push(id);}
export function migrateSave(s){
 s.zone??='march';s.regions??={};s.campaign??=campaignDefaults();s.player.shield??=0;s.player.evade??=0;s.player.ward??=0;s.player.riposte??=0;s.player.interrupt??=0;
 s.cooldowns.nova??=0;s.cooldowns.aegis??=0;s.cooldowns.riposte??=0;s.cooldowns.pyre??=0;s.cooldowns.ward??=0;
 s.respecs??=0;s.winch??=!!s.quests?.brann;migrateTutorial(s);
 if(s.encounterVersion!==5){
  for(const [zone,enemies] of [[s.zone,s.enemies],...Object.entries(s.regions).map(([id,r])=>[id,r.enemies])]){
   for(const e of enemies){if(!e.dead)e.hp=Math.min(foeHp(e.id,e.type),Math.max(1,Math.round(e.hp/historicalMaxHp(e.type,s.encounterVersion)*foeHp(e.id,e.type))));}
   if(zone==='march')ensureSpawns(enemies,'march');
  }
  if(s.zone==='march')ensureSpawns(s.enemies,'march');
  grantMigratedGear(s);s.encounterVersion=5;
 }
 s.path=[];s.auto=false;s.target=null;s.effects=[];s.notices=[];s.dialogue=null;
 for(const [zone,enemies] of [[s.zone,s.enemies],...Object.entries(s.regions).map(([id,r])=>[id,r.enemies])]){
  if(zone==='march')ensureSpawns(enemies,'march');
  for(const e of enemies){const original=newEnemies(zone).find(a=>a.id===e.id);if(!original)continue;e.maxHp=foeHp(e.id,e.type);e.recovery=Number.isFinite(e.recovery)?clamp(e.recovery,0,2.4):0;e.attackIndex=Number.isInteger(e.attackIndex)?Math.max(0,e.attackIndex):0;e.homeX=original.homeX;e.homeY=original.homeY;}
 }
 s.player.hp=clamp(s.player.hp,0,stats(s).maxHp);return s;
}
export function load(storage){try{const s=JSON.parse(storage.getItem(SAVE_KEY));if(!validSave(s))return null;return migrateSave(s);}catch{return null;}}
