import './styles.css';
import './art.css';
import {CAMP,NPCS,NODES,FOES,SKILLS,dist,enemyById,stats,WORLD} from './data.js';
import {createGame,load,save,equip,talent,revive,notice,travel} from './state.js';
import {tick,cast,navigate,selectTarget,cycleTarget,alive} from './engine.js';
import {nearby,talk,choose,objective,people,standClear} from './story.js';
import {draw,screenToWorld,worldToScreen} from './render.js';
import {loadArt,artStatus} from './art.js';
import {animationStatus} from './actors.js';
import {setQuality,getQuality} from './gl/renderer.js';
import {trackedObjective} from './guidance.js';
import {$,initUI,paintUI} from './ui.js';
import {nodes,allNodes} from './regions.js';
import {advanceTutorial,markTutorial,needsLesson} from './tutorial.js';
let storage;try{storage=window.localStorage;}catch{/* Play remains available without storage. */}
let stored=load(storage),state=stored||createGame(),journeyStarted=!!stored;
let ui={screen:'entry',track:true,sound:false,saveFailed:false,lastModal:null,walking:false,approach:null,helpFrom:null,restartFrom:null,quest:'story'};
const canvas=$('world'),keys=new Set();let view,lastTime=performance.now(),lastPaint=0,lastSave=0,manualClock=false,audio;
const paused=()=>!!ui.screen||!!state.dialogue||state.mode!=='playing';
function persist(){if(!journeyStarted)return;ui.saveFailed=!save(storage,state);stored=state;}
function clearInput(){keys.clear();ui.walking=false;}
function focusWorld(){canvas.focus({preventScroll:true});}
function sound(id){if(!ui.sound)return;try{audio??=new AudioContext();audio.resume();const o=audio.createOscillator(),g=audio.createGain();o.type=id==='fire'?'sawtooth':'sine';o.frequency.value=id==='mend'?560:id==='slash'?140:320;g.gain.setValueAtTime(.035,audio.currentTime);g.gain.exponentialRampToValueAtTime(.001,audio.currentTime+.15);o.connect(g);g.connect(audio.destination);o.start();o.stop(audio.currentTime+.15);}catch{/* Silent fallback. */}}
function skill(id){if(paused())return;if(id==='dash'){ui.resumePath=state.path.slice();aimDash();}if(cast(state,id)){sound(id);persist();}paint();}
function aimDash(){
 const held=(keys.has('KeyD')||keys.has('ArrowRight')?1:0)-(keys.has('KeyA')||keys.has('ArrowLeft')?1:0),drop=(keys.has('KeyS')||keys.has('ArrowDown')?1:0)-(keys.has('KeyW')||keys.has('ArrowUp')?1:0);
 if(held||drop){state.player.face=Math.atan2(drop,held);return;}
 const threat=state.enemies.filter(e=>!e.dead&&e.mark).sort((a,b)=>dist(a.mark,state.player)-dist(b.mark,state.player))[0];
 if(threat){const dx=state.player.x-threat.x,dy=state.player.y-threat.y;state.player.face=Math.hypot(dx,dy)>4?Math.atan2(dy,dx):state.player.face+Math.PI;return;}
 const foe=enemyById(state,state.target);if(foe&&!foe.dead)state.player.face=Math.atan2(state.player.y-foe.y,state.player.x-foe.x);
}
function interact(){if(paused())return;const n=nearby(state);if(n){talk(state,n.id);clearInput();persist();}else notice(state,'Move near a person, plant, chest or hearth.');paint();}
function openHelp(from){ui.helpFrom=from;ui.screen='help';clearInput();}
function act(id){
 const [kind,value]=id.split(':');
 if(id==='new'){state=createGame();journeyStarted=true;ui.quest='story';ui.screen=null;ui.approach=null;ui.helpFrom=null;ui.restartFrom=null;clearInput();persist();focusWorld();}
 else if(id==='continue'){journeyStarted=true;ui.screen=null;ui.helpFrom=null;focusWorld();}
 else if(id==='help'){if(state.dialogue||state.mode==='fallen')return;openHelp(ui.screen==='entry'||ui.helpFrom==='entry'?'entry':ui.screen==='pause'?'pause':null);}
 else if(id==='help-back'){ui.screen=ui.helpFrom==='pause'?'pause':ui.helpFrom==='entry'?'entry':null;}
 else if(id==='close'||id==='lesson-done'){if(id==='lesson-done'||ui.screen==='lesson')markTutorial(state,'lesson');ui.screen=ui.helpFrom==='pause'&&ui.screen==='help'?'pause':null;ui.helpFrom=null;state.dialogue=null;clearInput();persist();focusWorld();}
 else if(id==='restart'){if(state.mode!=='playing'||state.dialogue)return;ui.restartFrom=ui.screen==='entry'?'entry':null;ui.screen='restart';clearInput();}
 else if(id==='restart-cancel'){ui.screen=ui.restartFrom==='entry'?'entry':null;ui.restartFrom=null;if(!ui.screen)focusWorld();}
 else if(kind==='dismiss-tutorial'){markTutorial(state,value);persist();}
 else if(id==='revive'){revive(state);ui.screen=null;persist();focusWorld();}
 else if(id==='interact')return interact();
 else if(kind==='track-quest'){ui.quest=value;ui.track=true;ui.screen=null;clearInput();focusWorld();}
 else if(id==='track')ui.track=!ui.track;
 else if(id==='sound')ui.sound=!ui.sound;
 else if(kind==='quality'){setQuality(value);ui.quality=value;}
 else if(kind==='choice'){choose(state,value);persist();clearInput();if(!state.dialogue)focusWorld();}
 else if(kind==='equip'){equip(state,value);persist();}
 else if(kind==='talent'){talent(state,value);persist();}
 else if(kind==='travel'){
  if(state.combat>0||!state.waystones.includes(value))return;
  const p=allNodes().find(n=>n.id===value);if(!p||!travel(state,p.zone,p.id))return;ui.approach=null;ui.screen=null;persist();focusWorld();
 }
 else if(['character','journal','map','pause'].includes(id)){if(state.mode!=='playing'||state.dialogue)return;ui.screen=ui.screen===id?null:id;clearInput();state.auto=false;}
 paint();
}
function paint(){advanceTutorial(state,{moved:ui.walking||state.path.length>0});paintUI(state,ui,!!stored);view=draw(canvas,state,ui);}
loadArt();initUI();
document.documentElement.style.setProperty('--title-art',`url("${new URL('./art/title.jpg',document.baseURI).href}")`);
document.addEventListener('click',event=>{
 const b=event.target.closest('button');if(b?.dataset.ui){act(b.dataset.ui);return;}if(b?.dataset.skill){skill(b.dataset.skill);return;}
 const map=event.target.closest('#world-map');if(map){const p=new DOMPoint(event.clientX,event.clientY).matrixTransform(map.getScreenCTM().inverse());navigate(state,{x:p.x,y:p.y});ui.screen=null;ui.approach=null;focusWorld();paint();}
});
canvas.addEventListener('pointerdown',event=>{
 if(paused()||!view)return;
 const p=screenToWorld(canvas,event.clientX,event.clientY,state.player,view);focusWorld();
 const e=alive(state).filter(e=>dist(e,p)<(FOES[e.type].kind==='boss'?40:32)).sort((a,b)=>dist(a,p)-dist(b,p))[0];
 if(e){selectTarget(state,e.id);ui.approach=null;return;}
 const n=[...people(state),...nodes(state).filter(n=>!state.collected.includes(n.id)&&!(n.kind==='seal'&&state.quests.seal))].find(n=>dist(n,p)<36);
 if(n){if(dist(n,state.player)<95){talk(state,n.id);clearInput();persist();}else{navigate(state,n);ui.approach=n.id;}}
 else{navigate(state,p);ui.approach=null;}
 paint();
});
const movement=new Set(['KeyW','KeyA','KeyS','KeyD','ArrowUp','ArrowLeft','ArrowDown','ArrowRight','Space']);
document.addEventListener('keydown',event=>{
 if(event.code==='Escape'){event.preventDefault();if(state.mode==='fallen')return;if(state.dialogue){state.dialogue=null;persist();}else if(ui.screen==='lesson'){markTutorial(state,'lesson');ui.screen=null;persist();}else if(ui.screen==='help')ui.screen=ui.helpFrom==='pause'?'pause':ui.helpFrom==='entry'?'entry':null;else if(ui.screen==='entry')return;else if(ui.screen==='restart')ui.screen=ui.restartFrom==='entry'?'entry':null;else ui.screen=ui.screen?null:'pause';clearInput();paint();return;}
 if(event.code==='KeyF'&&!event.repeat){event.preventDefault();(document.fullscreenElement?document.exitFullscreen():$('rpg').requestFullscreen()).catch(()=>{});return;}
 if(event.code==='KeyH'&&!event.repeat){event.preventDefault();if(ui.screen==='help')ui.screen=ui.helpFrom==='pause'?'pause':ui.helpFrom==='entry'?'entry':null;else if(!state.dialogue&&state.mode==='playing')openHelp(ui.screen==='entry'?'entry':ui.screen==='pause'?'pause':null);paint();return;}
 if(ui.screen==='entry'||ui.screen==='help'||state.dialogue||state.mode==='fallen')return;
 if(['KeyC','KeyI','KeyJ','KeyM'].includes(event.code)&&!event.repeat){event.preventDefault();act(event.code==='KeyJ'?'journal':event.code==='KeyM'?'map':'character');return;}
 if(paused())return;
 if(movement.has(event.code)){event.preventDefault();keys.add(event.code);ui.approach=null;}
 if(event.repeat)return;
 if(event.code==='KeyE'){event.preventDefault();interact();}
 if(event.code==='Tab'){event.preventDefault();cycleTarget(state);paint();}
 const k=SKILLS.find(k=>'Digit'+k.key===event.code||'Numpad'+k.key===event.code);if(k){event.preventDefault();skill(k.id);}
 if(event.code==='KeyQ'){event.preventDefault();skill('potion');}
 if(event.code==='Numpad4'){event.preventDefault();skill('dash');}
});
document.addEventListener('keyup',e=>keys.delete(e.code));
window.addEventListener('blur',()=>{clearInput();if(!ui.screen&&!state.dialogue)ui.screen='pause';persist();paint();});
document.addEventListener('visibilitychange',()=>{if(document.hidden){clearInput();persist();if(!ui.screen)ui.screen='pause';}});
window.addEventListener('pagehide',persist);
function advance(dt){
 if(paused())return;
 const input={up:keys.has('KeyW')||keys.has('ArrowUp'),down:keys.has('KeyS')||keys.has('ArrowDown'),left:keys.has('KeyA')||keys.has('ArrowLeft'),right:keys.has('KeyD')||keys.has('ArrowRight'),attack:keys.has('Space')};
 ui.walking=input.up||input.down||input.left||input.right;tick(state,dt,input);
 advanceTutorial(state,{moved:ui.walking||state.path.length>0,attacked:input.attack});
 if(needsLesson(state)){ui.screen='lesson';clearInput();}
 if(ui.resumePath?.length&&!state.combat&&!state.path.length&&!state.player.dash){state.path=ui.resumePath;ui.resumePath=null;}
 if(!state.dialogue&&!ui.walking&&!state.path.length){const n=people(state).find(n=>dist(n,state.player)<40);if(n)standClear(state,n);}
 if(ui.approach){const n=[...people(state),...nodes(state)].find(n=>n.id===ui.approach);if(n&&dist(n,state.player)<90){state.path=[];talk(state,n.id);ui.approach=null;clearInput();persist();}}
}
let simCarry=0;
function frame(now){const raw=Math.min(.25,(now-lastTime)/1000);lastTime=now;if(!manualClock){simCarry+=raw;while(simCarry>=1/60){advance(1/60);simCarry-=1/60;}}view=draw(canvas,state,ui);if(now-lastPaint>100){paintUI(state,ui,!!stored);lastPaint=now;}if(now-lastSave>1000&&journeyStarted&&ui.screen!=='entry'){persist();lastSave=now;}requestAnimationFrame(frame);}
window.advanceTime=ms=>{manualClock=true;for(let t=0;t<ms;t+=1000/60)advance(Math.min(1000/60,ms-t)/1000);persist();paint();};
window.resumeTime=()=>{manualClock=false;simCarry=0;lastTime=performance.now();};
window.worldToScreen=(x,y)=>worldToScreen(canvas,state.player,x,y,view);
window.screenToWorld=(sx,sy)=>screenToWorld(canvas,sx,sy,state.player,view);
window.render_game_to_text=()=>JSON.stringify({art:artStatus(),animation:animationStatus(),quality:getQuality(),elapsed:state.time,zone:state.zone,campaign:state.campaign,tutorial:state.tutorial,nodes:nodes(state),mode:state.mode,screen:ui.screen,dialogue:state.dialogue,coordinateSystem:'World pixels. Origin northwest; x east, y south. WASD and click-to-move. Real-time combat.',world:WORLD,camera:view,player:{...state.player,maxHp:stats(state).maxHp},gear:state.gear,bag:state.bag,talents:state.talents,points:state.points,cooldowns:state.cooldowns,quests:state.quests,objective:trackedObjective(state,ui.quest),collected:state.collected,checkpoint:state.checkpoint,waystones:state.waystones,heat:state.heat,target:state.target,auto:state.auto,pathEnd:state.path.at(-1)||null,nearby:nearby(state),enemies:state.enemies.filter(e=>dist(e,state.player)<750).map(e=>({id:e.id,type:e.type,kind:FOES[e.type].kind,maxHp:e.maxHp||FOES[e.type].hp,name:FOES[e.type].name,x:e.x,y:e.y,hp:e.hp,dead:e.dead,aggro:e.aggro,windup:e.windup,mark:e.mark,recovery:e.recovery||0})),npcs:people(state).filter(n=>dist(n,state.player)<750),notices:state.notices.map(n=>n.text),kills:state.kills,deaths:state.deaths,saveFailed:ui.saveFailed});
new ResizeObserver(paint).observe($('rpg'));paint();requestAnimationFrame(frame);
