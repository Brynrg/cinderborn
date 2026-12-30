import {CAMP,dist} from './data.js';

export const TUTORIAL_IDS=['move','talk','lesson','target','steel','dodge'];
export const emptyTutorial=()=>({seen:[]});
export const progressed=s=>!!(s.quests?.metRook||s.quests?.complete||s.player?.level>1||s.kills>0||s.time>45||s.deaths>0||s.campaign?.forgeAccepted);

export function migrateTutorial(s){
 if(s.tutorial&&Array.isArray(s.tutorial.seen)){
  s.tutorial.seen=[...new Set(s.tutorial.seen.filter(id=>TUTORIAL_IDS.includes(id)))];
  // Journeys that already fought keep their pace; the new road lesson is for players who have not.
  if((s.kills>0||s.player?.level>1||s.deaths>0||s.campaign?.forgeAccepted)&&!s.tutorial.seen.includes('lesson')){
   for(const id of ['lesson','target','steel','dodge'])if(!s.tutorial.seen.includes(id))s.tutorial.seen.push(id);
  }
  return s.tutorial;
 }
 s.tutorial=progressed(s)?{seen:[...TUTORIAL_IDS]}:emptyTutorial();
 return s.tutorial;
}

export function needsLesson(s){
 migrateTutorial(s);
 if(seenTutorial(s,'lesson')||s.mode!=='playing'||s.dialogue)return false;
 const camp=CAMP;
 if(dist(s.player,camp)<260)return false;
 return s.enemies.some(e=>!e.dead&&e.type==='wolf'&&dist(e,s.player)<200);
}

export function seenTutorial(s,id){return !!s.tutorial?.seen?.includes(id);}
export function markTutorial(s,id){
 if(!TUTORIAL_IDS.includes(id))return false;
 migrateTutorial(s);
 if(s.tutorial.seen.includes(id))return false;
 s.tutorial.seen.push(id);return true;
}

export function tutorialPrompt(s,near=null){
 migrateTutorial(s);
 if(!seenTutorial(s,'move'))return {id:'move',kicker:'FIRST STEPS',title:'Walk the camp',text:'Use WASD or the arrow keys to move. Click the ground to travel there. Follow the gold marker to Rook at the Emberrest tents.'};
 // The paused road lesson teaches the first fight. Combat banners stay quiet before and after it.
 if(!seenTutorial(s,'lesson')){
  if(!seenTutorial(s,'talk')&&(near||!s.quests.metRook))return {id:'talk',kicker:'TALKING',title:'Speak with the camp',text:'Walk up to a person and press E, or click them. Rook is waiting by the tents. Conversations pause the world until you choose a reply.'};
  return null;
 }
 if(!seenTutorial(s,'talk')&&(near||!s.quests.metRook))return {id:'talk',kicker:'TALKING',title:'Speak with the camp',text:'Walk up to a person and press E, or click them. Rook is waiting by the tents. Conversations pause the world until you choose a reply.'};
 return null;
}

export function advanceTutorial(s,input={}){
 migrateTutorial(s);
 if(input.moved||dist(s.player,CAMP)>48)markTutorial(s,'move');
 if(s.dialogue||s.quests.metRook)markTutorial(s,'talk');
 if(input.lesson)markTutorial(s,'lesson');
 if(s.target)markTutorial(s,'target');
 if(s.cooldowns.slash>0||s.kills>0||input.attacked)markTutorial(s,'steel');
 if(s.cooldowns.dash>0||s.player.dash>0)markTutorial(s,'dodge');
}
