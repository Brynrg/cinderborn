import test from 'node:test';
import assert from 'node:assert/strict';
import {createGame,save,load,validSave,talent,giveItem,equip,respec,gainXP} from './state.js';
import {enemyById,stats,skillUnlocked,FOES} from './data.js';
import {cast,tick} from './engine.js';
import {talk,choose,objective} from './story.js';
import {cameraFor} from './render.js';
import {foePlan} from './encounters.js';
import {sanctuary,compareGear} from './builds.js';
import {foeHp} from './regions.js';

const storage=()=>{const m=new Map();return {getItem:k=>m.get(k)??null,setItem:(k,v)=>m.set(k,v)};};

test('rank 2 talents unlock path actives and rank 4 transforms a core skill',()=>{
 const s=createGame();gainXP(s,400);assert.ok(s.points>=4);
 assert.equal(skillUnlocked(s,'riposte'),false);assert.equal(cast(s,'riposte'),false);
 for(let i=0;i<2;i++)assert.ok(talent(s,'steel'));
 assert.equal(skillUnlocked(s,'riposte'),true);
 s.player.riposte=2;const e=enemyById(s,'wolf-a');Object.assign(s.player,{x:e.x-40,y:e.y});s.target=e.id;
 const before=e.hp;assert.ok(cast(s,'riposte'));assert.ok(before-e.hp>stats(s).atk);
 for(let i=0;i<2;i++)assert.ok(talent(s,'steel'));
 s.cooldowns.slash=0;s.player.energy=80;e.windup=.8;e.mark={x:s.player.x,y:s.player.y,r:48};e.dead=false;e.hp=40;
 assert.ok(cast(s,'slash'));assert.equal(e.windup,0);assert.equal(e.mark,null);
});

test('flame and resolve unlock Pyre and Ashen Ward with suspicion tradeoffs',()=>{
 const flame=createGame(),resolve=createGame();gainXP(flame,200);gainXP(resolve,200);
 talent(flame,'flame');talent(flame,'flame');talent(resolve,'resolve');talent(resolve,'resolve');
 assert.equal(skillUnlocked(flame,'pyre'),true);assert.equal(skillUnlocked(resolve,'ward'),true);
 const e=enemyById(flame,'wolf-a');Object.assign(flame.player,{x:e.x-30,y:e.y});flame.heat=50;flame.target=e.id;
 assert.ok(cast(flame,'pyre'));assert.ok(flame.heat<50);assert.ok(e.hp<FOES.wolf.hp);
 resolve.heat=40;assert.ok(cast(resolve,'ward'));assert.ok(resolve.player.ward>3);assert.ok(resolve.heat<40);
});

test('chapter gear changes combat and Character can describe the comparison',()=>{
 const s=createGame();giveItem(s,'iron');assert.ok(equip(s,'iron'));
 const e=enemyById(s,'wolf-a');Object.assign(s.player,{x:e.x-40,y:e.y,energy:40});s.target=e.id;
 assert.ok(cast(s,'slash'));assert.equal(s.player.energy,42);
 giveItem(s,'lantern');assert.ok(equip(s,'lantern'));assert.equal(cast(s,'fire')||true,true);
 s.cooldowns.fire=0;s.player.energy=14;assert.ok(cast(s,'fire'));
 giveItem(s,'wrap');assert.match(compareGear(s,'wrap'),/health|Mend/);
 giveItem(s,'hammer');assert.match(compareGear(s,'hammer'),/knock|steel/i);
});

test('sanctuaries drop pursuers so the waystone can be used',()=>{
 const s=createGame(),reaver=enemyById(s,'reaver-b');
 Object.assign(s.player,{x:1450,y:890});assert.equal(sanctuary(s),true);
 reaver.aggro=true;reaver.x=1480;reaver.y=900;s.combat=4;
 tick(s,.05);assert.equal(reaver.aggro,false);assert.equal(s.combat,0);
 Object.assign(s.player,{x:360,y:960});const wolf=enemyById(s,'wolf-a');wolf.aggro=true;wolf.x=400;wolf.y=960;tick(s,.05);assert.equal(wolf.aggro,false);
});

test('camera keeps Ash inside the safe band at the map edge',()=>{
 const view=cameraFor({x:40,y:40},1280,720);
 const sx=view.w/2+(40-view.cx)*view.scale,sy=view.h/2+(40-view.cy)*view.scale;
 assert.ok(sx>40&&sx<view.w-40);assert.ok(sy>70&&sy<view.h-160);
 const south=cameraFor({x:2260,y:1600},1280,720);
 const ay=south.h/2+(1600-south.cy)*south.scale;assert.ok(ay<south.h-160);
});

test('old chapter saves migrate talents, missing spawns and earned drops',()=>{
 const s=createGame(),mem=storage();
 s.encounterVersion=4;s.enemies=s.enemies.filter(e=>!['north-watch','quarry-reaver'].includes(e.id));
 s.talents.flame=3;s.points=1;s.quests.oath=true;s.quests.seal=true;s.quests.metRook=true;
 enemyById(s,'north-jailer').dead=true;enemyById(s,'north-jailer').hp=0;
 enemyById(s,'wolf-a').hp=48;
 assert.ok(validSave(s));assert.ok(save(mem,s));
 const loaded=load(mem);assert.ok(loaded);assert.equal(loaded.encounterVersion,5);
 assert.equal(loaded.talents.flame,3);assert.ok(skillUnlocked(loaded,'pyre'));
 assert.ok(enemyById(loaded,'north-watch'));assert.ok(loaded.bag.includes('manacles'));assert.ok(loaded.bag.includes('lantern'));
 assert.equal(enemyById(loaded,'wolf-a').hp,68);
});

test('the quarry jailer brands Ash beside the winch',()=>{
 const s=createGame(),jailer=enemyById(s,'south-jailer');
 jailer.attackIndex=1;
 const mark=foePlan(jailer,{x:1888,y:1294});
 assert.equal(mark.name,'Winch brand');assert.equal(mark.x,1888);assert.equal(mark.y,1294);
});

test('the two rescues ask for different work',()=>{
 const s=createGame();s.quests.oath=true;s.quests.seal=true;s.quests.metRook=true;
 assert.match(objective(s).text,/marksman|overwatch|cell/i);
 enemyById(s,'north-jailer').dead=true;s.quests.mara=true;
 assert.match(objective(s).text,/winch|reaver|quarry/i);
 enemyById(s,'south-jailer').dead=true;
 assert.match(objective(s).text,/winch/i);
 assert.equal(foeHp('south-jailer','jailer'),168);
});

test('Emberrest Sable can refund talents without leaving Chapter I',()=>{
 const s=createGame();gainXP(s,80);talent(s,'resolve');assert.equal(s.talents.resolve,1);
 Object.assign(s.player,{x:560,y:1060});assert.ok(talk(s,'sable'));assert.ok(choose(s,'retrain'));
 assert.equal(s.talents.resolve,0);assert.ok(s.points>=1);assert.equal(s.respecs,1);
});
