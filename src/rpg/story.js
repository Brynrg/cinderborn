import {NPCS,NODES,enemyById,dist,stats,potionHeal} from './data.js';
import {gainXP,giveItem,notice,respec} from './state.js';
import {regionData,nodes,regionalPeople} from './regions.js';
import {blocked} from './world.js';
import {campaignObjective,campaignTalk,campaignDialogue,campaignChoose} from './campaign-story.js';
export function people(s){return regionalPeople(s).map(n=>s.zone==='march'&&s.quests[n.id]?{...n,x:n.id==='mara'?445:230,y:n.id==='mara'?1115:1080,title:'Safe at Emberrest'}:n);}
export function nearby(s){return [...people(s),...nodes(s).filter(n=>!s.collected.includes(n.id)&&!(n.kind==='seal'&&s.quests.seal)&&!(n.kind==='winch'&&s.winch))].filter(n=>dist(n,s.player)<95).sort((a,b)=>dist(a,s.player)-dist(b,s.player))[0]||null;}
export function objective(s){
 const q=s.quests;
 if(s.zone!=='march'||q.complete)return campaignObjective(s);
 if(!q.metRook)return {title:'A borrowed name',text:'Walk to Rook at the Emberrest tents. Press E to speak, then accept his charge.',target:NPCS[0]};
 if(!q.oath&&!q.defiant){const vesper=NPCS.find(n=>n.id==='vesper'),river=regionData('march').river,bridge={id:'north-bridge',name:'North bridge',x:river.x+river.w/2,y:810};const crossed=s.player.x>=river.x+river.w;return {title:'The champion’s bargain',text:dist(s.player,vesper)<220?'Speak to Vesper at the Ashen Causeway tent.':crossed?'Follow the eastern road to Vesper’s tent. Wolves hunt the path—Tab to target, Space to strike.':'Take the north bridge on the eastern road to Vesper. The south bridge leads to the Broken Quarry. Wolves hunt the path—Tab to target, Space to strike.',target:crossed?vesper:bridge};}
 if(q.oath&&!q.mara){const jailer=enemyById(s,'north-jailer'),watch=enemyById(s,'north-watch');const pulled=jailer&&!jailer.dead&&dist(jailer,NPCS.find(n=>n.id==='mara'))>150;return {title:'Keep your word',text:jailer.dead||pulled?'The cell is open enough. Free Mara with E. A living jailer will hunt harder if you leave them standing.':watch&&!watch.dead?'Northwatch is covered by a marksman. Pick off the overwatch, or rush the jailer who sweeps, then brands. Pull the jailer off the cell if you want a quieter unlock.':'The jailer holds Mara’s cell. Sweep, then brand. Step out, strike the opening, or pull the guard off the door.',target:jailer.dead||pulled?NPCS.find(n=>n.id==='mara'):watch&&!watch.dead&&dist(s.player,watch)<dist(s.player,jailer)?watch:jailer};}
 if(q.oath&&!q.brann){const jailer=enemyById(s,'south-jailer');return {title:'The bridgewright',text:!jailer.dead?'Take the south quarry road. A reaver flanks the pit. The jailer sweeps, then brands the jammed winch. Interrupt or leave the mark.':!s.winch?'The jailer is down. Work the jammed winch with E, then free Brann.':'The winch is free. Unlock Brann’s chains with E.',target:!jailer.dead?jailer:!s.winch?NODES.find(n=>n.id==='winch'):NPCS.find(n=>n.id==='brann')};}
 if(!q.seal)return {title:'A seal taken by fire',text:enemyById(s,'seal-warden').dead?'Press E at the northern shrine to claim the trial seal.':'Follow the northern ruins and defeat the Seal Warden.',target:enemyById(s,'seal-warden').dead?NODES.find(n=>n.id==='shrine'):enemyById(s,'seal-warden')};
 if(!enemyById(s,'arbiter').dead)return {title:'The judges will not yield',text:'Defeat the Arbiter on the eastern road. Step out of marked strikes, then hit during the opening.',target:enemyById(s,'arbiter')};
 if(!q.complete)return {title:'Beyond the causeway',text:'Walk east to the Conclave road and press E to finish the chapter.',target:NODES.find(n=>n.id==='exit')};
 return {title:'A name of your own',text:'Explore, improve your equipment, or take another road bounty from Rook.',target:NPCS[0]};
}
export function standClear(s,n){
 if(dist(s.player,n)>=40)return;
 const base=dist(s.player,n)?Math.atan2(s.player.y-n.y,s.player.x-n.x):Math.PI;
 for(const turn of [0,.7,-.7,1.4,-1.4,2.2,-2.2,Math.PI]){
  const dest={x:n.x+Math.cos(base+turn)*42,y:n.y+Math.sin(base+turn)*42};
  if(!blocked(dest.x,dest.y,14,s.zone)){Object.assign(s.player,{x:dest.x,y:dest.y});return;}
 }
}
export function talk(s,id){
 const n=[...people(s),...nodes(s)].find(n=>n.id===id);if(!n||dist(n,s.player)>100){notice(s,'Move closer to interact.');return false;}
 if(!n.kind)standClear(s,n);
 if(n.kind){
  if(n.kind==='rest'){
   if(s.combat>0){notice(s,'Lose your pursuers before resting.');return false;}
   s.player.hp=stats(s).maxHp;s.player.energy=80;s.player.potions=Math.max(s.player.potions,3);s.checkpoint=n.id;
   if(!s.waystones.includes(n.id)){s.waystones.push(n.id);gainXP(s,20);}notice(s,'Rested · health, focus and three potions restored.');return true;
  }
  if(s.collected.includes(id))return false;
  if(s.zone!=='march')return campaignTalk(s,n);
  if(n.kind==='herb'){s.collected.push(id);notice(s,`Silverleaf gathered (${s.collected.filter(k=>k.startsWith('herb')).length}/3).`);return true;}
  if(n.kind==='chest'){if(!enemyById(s,'hollowfang').dead){notice(s,'Hollowfang guards this cache.');return false;}s.collected.push(id);s.player.coins+=30;giveItem(s,'ranger');gainXP(s,30);return true;}
  if(n.kind==='winch'){if(!enemyById(s,'south-jailer').dead){notice(s,'The quarry jailer still holds the winch.');return false;}if(s.winch){notice(s,'The winch is already free. Brann’s chains are next.');return true;}s.winch=true;gainXP(s,20);notice(s,'The winch turns. Brann can be freed.','gold');return true;}
  if(n.kind==='seal'){if(!enemyById(s,'seal-warden').dead){notice(s,'The Seal Warden still binds this shrine.');return false;}if(!s.quests.seal){s.quests.seal=true;if(!s.quests.oath)s.quests.defiant=true;gainXP(s,45);notice(s,'Trial seal acquired. The road to the Conclave awaits.','gold');}return true;}
  if(n.kind==='exit'){
   if(!s.quests.metRook){notice(s,'Speak to Rook before leaving your people behind.');return false;}
   if(!s.quests.seal){notice(s,'You need a trial seal. Vesper or the northern shrine holds the answer.');return false;}
   if(s.quests.oath&&(!s.quests.mara||!s.quests.brann)){notice(s,'You swore to save both prisoners. Your promise still binds you.');return false;}
   if(!enemyById(s,'arbiter').dead){notice(s,'The Arbiter still bars the Conclave road.');return false;}
   if(!s.quests.complete){s.quests.complete=true;gainXP(s,100);s.player.coins+=60;giveItem(s,'cinder');}s.dialogue='ending';return true;
  }
 }
 if(s.zone!=='march')return campaignTalk(s,n);
 s.dialogue=id;s.auto=false;s.path=[];return true;
}
const choice=(id,label,note='')=>({id,label,note});
export function dialogue(s,id){const q=s.quests;const expanded=campaignDialogue(s,id);if(expanded)return expanded;
 if(id==='rook')return !q.metRook?{speaker:'Rook',role:'Warden of the exiles',title:'A dead noble’s name. A living cause.',text:'That signet will get you past the houses, Ash. But the Conclave demands a trial seal. Vesper holds the eastern causeway. Find her. Judges brace against attacks—step out of their marked strikes, then hit while their guard is down. Iona can mend your wounds, and Sable will trade for better steel. Your people need you alive.',choices:[choice('begin','I’ll find Vesper.','Accept the main quest · 15 XP'),choice('bounty','I’ll help. What threatens the road?','Accept the story quest and a road bounty'),choice('close','Not yet.')]}
 :{speaker:'Rook',role:'Warden of the exiles',title:q.complete?'You came back with your own name.':'Keep the road open.',text:q.complete?'The houses have heard of the Cinder. Rest, explore the ruins, and prepare for what comes after the causeway. Our people still need a safe road.':'The five houses only see the crest. I see who carries it. Find Vesper, and choose what your word is worth.',choices:[...(q.bounty&&q.bountyKills>=3?[choice('bounty-reward','Collect the road bounty.','40 XP · 25 crowns')]:!q.bounty?[choice('bounty','Take a road bounty.','Defeat three wolves or reavers')]:[]),choice('close','Back to the road.')]};
 if(id==='iona')return {speaker:'Iona',role:'Herald & healer',title:'Fire can close a wound, too.',text:q.herbsDone?'Silverleaf and a steady hand. Your Mend is stronger now, and the wrap I gave you cools suspicion. Rest at a hearth or waystone to replenish your potions.':'Three silverleaf sprigs grow beside the western road. Bring them to me and I’ll show you how to make your flame heal. You can gather them while you explore.',choices:[...(q.herbsDone?[]:s.collected.filter(k=>k.startsWith('herb')).length>=3?[choice('herbs-reward','Deliver the silverleaf.','40 XP · Mend +10 · Iona’s wrap')]:[choice('herbs','I’ll look for silverleaf.','Track this optional quest')]),choice('close','Thank you, Iona.')]};
 if(id==='sable'){const spent=Object.values(s.talents).some(n=>n>0),cost=s.respecs?15:0;return {speaker:'Sable',role:'Scout & outfitter',title:'An honest edge for a borrowed name.',text:'A wolf’s pelt buys more than a fine promise. The old caravan north of the road had a good mantle, if you can get past Hollowfang. Road crews drop hooks worth taking. I have steel and supplies here. You carry '+s.player.coins+' crowns.',choices:[...(!s.bag.includes('iron')?[choice('buy-iron','Buy Roadwarden steel.','30 crowns · +4 steel · hits restore focus')]:[]),choice('buy-potion','Buy a healing draught.',`8 crowns · restores ${potionHeal(s)} health`),...(spent?[choice('retrain','Redistribute my talents.',cost?`${cost} crowns · refund every spent point`:'First respec is free · refund every spent point')]:[]),choice('close','I’ll be back.')]};}
 if(id==='vesper')return {speaker:'Vesper',role:'Champion of House Kaelen',title:q.oath?'A promise is heavier than a seal.':q.defiant?'Then let your deeds speak.':'I know what burns beneath that crest.',text:q.oath?'The judges took Mara north and Brann to the quarry. Northwatch is watched by a marksman. The quarry jailer brands the winch. Free them. Keep your promise.':q.defiant?'The northern shrine holds a second trial seal. Its warden will not give it willingly. You may still free the prisoners, should your conscience stir.':'Take my seal, Cinder—but save Mara and Brann. They built this crossing, and the judges put them in chains. Swear to free them and I will open your road. Refuse, and you must take the northern seal by force.',choices:!q.oath&&!q.defiant?[choice('oath','Swear to save them both.','Seal + lantern · two distinct rescues · improved dodge and draughts'),choice('defy','I’ll win my own seal.','Fight the Seal Warden for its seal and armor · rescues optional'),choice('close','I need time.')]:[choice('close','We understand each other.')]};
 if((id==='mara'||id==='brann')&&q[id])return {speaker:id==='mara'?'Mara':'Brann',role:'Safe at Emberrest',title:'You kept the road open for us.',text:id==='mara'?'I taught you the wayfinder’s step before leaving: your Veilstep now costs 8 focus and recovers in 1.6 seconds. You gave us a road home. Let me help you stay on yours.':'My field kit is yours. Healing draughts now restore 65 health. Rook has work for me here. Whatever name the houses call you, I will remember yours.',choices:[choice('close','Stay safe.')]};
 if(id==='mara'||id==='brann'){const jailer=enemyById(s,id==='mara'?'north-jailer':'south-jailer');const maraReady=id==='mara'&&(jailer.dead||dist(jailer,NPCS.find(n=>n.id==='mara'))>150);const brannReady=id==='brann'&&jailer.dead&&s.winch;const ready=id==='mara'?maraReady:brannReady;return {speaker:id==='mara'?'Mara':'Brann',role:'Prisoner of the Conclave',title:ready?'You came back for us.':id==='brann'&&jailer.dead?'The winch is still jammed.':'The jailer has the key.',text:ready?'I know a path back to Emberrest. We can reach the camp while you draw the judges east. Tell Vesper her promise was kept.':id==='mara'?'The jailer holds this cell, and a marksman watches the path. Defeat the jailer, or pull them off the door, then I can slip the lock.':'Defeat the quarry jailer, work the jammed winch, then these chains can come off.',choices:ready?[choice('free-'+id,'Unlock the chains.',id==='mara'?'50 XP · Veilstep: 8 focus, 1.6s cooldown':'50 XP · healing draughts restore 65 health')]:[choice('close',id==='brann'&&jailer.dead?'I’ll free the winch.':'Stay low. I’ll get the key.')]};}
 if(id==='ending')return {speaker:'The Cinder',role:'Chapter one complete',title:q.oath?'A name kept. A promise honored.':'Beyond the borrowed name.',text:`The Arbiter falls, and the Conclave road opens. ${q.mara&&q.brann?'Mara and Brann are safe at Emberrest.':q.mara||q.brann?'One prisoner made it back. The other remains in chains.':'Two prisoners remain behind. Victory has a cost.'} The five houses will hear of you. Beyond the crossing, the foundries of Cinderreach burn through the night. Auren’s signet grows warm in your hand. The road leads to House Vorthos—and the first answer to what killed the man whose name you carry.`,choices:[choice('continue-forge','Follow the road to Cinderreach.','Begin Chapter II · equipment and progress carry forward'),choice('close','Stay in the Ashen March.','Finish old promises; leave by this road whenever you are ready')]};
 return {speaker:'The road',title:'A moment to breathe.',text:'',choices:[choice('close','Continue.')]};
}
export function choose(s,id){
 const q=s.quests,who=s.dialogue;if(!who)return false;
 const allowed=dialogue(s,who).choices.some(c=>c.id===id);if(!allowed)return false;
 if(campaignChoose(s,id))return true;
 if((id==='begin'||id==='bounty')&&!q.metRook){q.metRook=true;gainXP(s,15);notice(s,'Quest accepted · The champion’s bargain','gold');}
 if(id==='bounty'){q.bounty=true;q.bountyKills=0;notice(s,'Road bounty · defeat three wolves or reavers.');}
 if(id==='bounty-reward'&&q.bounty&&q.bountyKills>=3){q.bounty=false;q.bountyRuns++;s.player.coins+=25;gainXP(s,40);giveItem(s,'hook');notice(s,'Road bounty complete · 25 crowns · Reaver hook acquired','gold');}
 if(id==='herbs')q.herbs=true;
 if(id==='herbs-reward'&&!q.herbsDone){q.herbsDone=true;q.herbs=false;gainXP(s,40);giveItem(s,'wrap');notice(s,'Mend strengthened · Iona’s wrap acquired','gold');}
 if(id==='buy-iron'||id==='buy-potion'){
  const price=id==='buy-iron'?30:8;if(s.player.coins<price){notice(s,'Not enough crowns.');return false;}
  if(id==='buy-potion'&&s.player.potions>=99)return false;
  s.player.coins-=price;if(id==='buy-iron')giveItem(s,'iron');else s.player.potions++;
 }
 if(id==='oath'){q.oath=true;q.seal=true;gainXP(s,20);giveItem(s,'lantern');notice(s,'Vesper’s seal and lantern are yours. Now keep your word.','gold');}
 if(id==='defy'){q.defiant=true;gainXP(s,20);notice(s,'The northern shrine holds your trial seal.');}
 if(id==='retrain'){const cost=s.respecs?15:0;if(!respec(s,cost)){notice(s,s.combat>0?'Finish the fight before retraining.':'Not enough crowns.');return false;}}
 if(id.startsWith('free-')){const captive=id.slice(5);if(!q[captive]){q[captive]=true;gainXP(s,50);if(captive==='mara'){const jailer=enemyById(s,'north-jailer');if(jailer&&!jailer.dead){jailer.aggro=true;jailer.hp=Math.min(jailer.hp,Math.round((jailer.maxHp||92)*.7));notice(s,'Mara is free, but the jailer is hunting.','danger');}}notice(s,`${captive==='mara'?'Mara':'Brann'} is safe · ${captive==='mara'?'Veilstep improved':'Draughts improved'}.`,'gold');}}
 s.dialogue=null;return true;
}
