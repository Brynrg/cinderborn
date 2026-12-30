export const WORLD={width:2600,height:1700};
export const CAMP={x:360,y:960};
export const NPCS=[
 {id:'rook',name:'Rook',title:'Warden of the exiles',x:435,y:870,color:'#77989e'},
 {id:'iona',name:'Iona',title:'Herald & healer',x:270,y:1040,color:'#99baa2'},
 {id:'sable',name:'Sable',title:'Scout & outfitter',x:560,y:1060,color:'#bf9b6d'},
 {id:'vesper',name:'Vesper',title:'Champion of House Kaelen',x:1460,y:730,color:'#b39ac4'},
 {id:'mara',name:'Mara',title:'Imprisoned wayfinder',x:1490,y:340,color:'#c6ac77'},
 {id:'brann',name:'Brann',title:'Imprisoned bridgewright',x:1890,y:1280,color:'#88a2b4'},
];
export const NODES=[
 {id:'campfire',name:'Refugee hearth',kind:'rest',x:360,y:960},
 {id:'waystone',name:'Causeway waystone',kind:'rest',x:1450,y:890},
 {id:'herb-a',name:'Silverleaf',kind:'herb',x:670,y:1070},
 {id:'herb-b',name:'Silverleaf',kind:'herb',x:850,y:990},
 {id:'herb-c',name:'Silverleaf',kind:'herb',x:740,y:1230},
 {id:'cache',name:'Lost caravan chest',kind:'chest',x:840,y:410},
 {id:'shrine',name:'The trial seal',kind:'seal',x:2120,y:310},
 {id:'winch',name:'Jammed quarry winch',kind:'winch',x:1935,y:1325},
 {id:'exit',name:'Road to the Conclave',kind:'exit',x:2410,y:900},
];
export const FOES={
 ashhound:{name:'Slag hound',hp:115,atk:19,speed:125,range:60,xp:33,coins:16,color:'#a47657',kind:'beast'},
 enforcer:{name:'Furnace enforcer',hp:160,atk:26,speed:90,range:70,xp:39,coins:20,color:'#a88365',kind:'blade'},
 marksman:{name:'Cinder marksman',hp:120,atk:24,speed:75,range:235,xp:36,coins:20,color:'#998881',kind:'ranged'},
 shade:{name:'Bound remembrance',hp:190,atk:31,speed:105,range:75,xp:48,coins:23,color:'#9eafd0',kind:'spirit'},
 wisp:{name:'Fen lantern',hp:105,atk:22,speed:85,range:210,xp:36,coins:16,color:'#a5d9cb',kind:'spirit'},
 stalker:{name:'Reed stalker',hp:230,atk:29,speed:130,range:70,xp:63,coins:32,color:'#87a594',kind:'beast'},
 champion:{name:'Hollow champion',hp:280,atk:38,speed:95,range:75,xp:66,coins:30,color:'#b0b3be',kind:'warden'},
 bailiff:{name:'The Brass Bailiff',hp:1100,atk:76,speed:70,range:125,xp:114,coins:65,color:'#c79654',kind:'boss',sweep:'Furnace sweep',blast:'Slagfall'},
 captain:{name:'The Red Captain',hp:480,atk:57,speed:95,range:110,xp:87,coins:45,color:'#b26f6b',kind:'boss',sweep:'Blood arc',blast:'Marked for debt'},
 archivist:{name:'The Drowned Archivist',hp:1600,atk:94,speed:75,range:125,xp:156,coins:90,color:'#9bbdca',kind:'boss',sweep:'Tide of names',blast:'Drowning memory'},
 judge:{name:'The First Judge',hp:2200,atk:112,speed:90,range:135,xp:228,coins:160,color:'#e1cfa1',kind:'boss',sweep:'Crownfall',blast:'Sentence of ash'},
 wolf:{name:'Ash wolf',hp:68,atk:8,speed:105,range:84,xp:18,coins:7,color:'#b6ab96',kind:'beast'},
 raider:{name:'Road reaver',hp:88,atk:12,speed:90,range:60,xp:24,coins:10,color:'#9d6656',kind:'blade'},
 jailer:{name:'Conclave jailer',hp:148,atk:13,speed:80,range:66,xp:45,coins:18,color:'#9a9f9e',kind:'warden'},
 warden:{name:'The Seal Warden',hp:400,atk:54,speed:75,range:115,xp:85,coins:30,color:'#ae8a56',kind:'boss'},
 commander:{name:'Arbiter of the Crossing',hp:640,atk:72,speed:85,range:125,xp:120,coins:45,color:'#bfc6cb',kind:'boss'},
 hound:{name:'Hollowfang',hp:176,atk:16,speed:120,range:85,xp:65,coins:22,color:'#6d9da0',kind:'beast'},
 watcher:{name:'Conclave marksman',hp:74,atk:12,speed:75,range:230,xp:28,coins:12,color:'#8f8680',kind:'ranged'},
};
export const SPAWNS=[
 ['wolf-a','wolf',730,820],['wolf-b','wolf',870,920],['wolf-c','wolf',740,1150],
 ['reaver-a','raider',1330,1030],['reaver-b','raider',1690,930],['reaver-c','raider',1770,580],
 ['north-jailer','jailer',1420,340],['north-watch','watcher',1565,395],
 ['south-jailer','jailer',1810,1280],['quarry-reaver','raider',1725,1210],
 ['seal-warden','warden',2120,410],['arbiter','commander',2260,890],['hollowfang','hound',840,330],
];
export const ITEMS={
 forged:{name:'Emberforged edge',slot:'weapon',atk:14,rarity:'Rare',description:'+14 steel damage. The workers put their names in the temper.'},
 focus:{name:'Lantern of the Cinder',slot:'weapon',atk:5,fire:22,rarity:'Rare',description:'+5 steel, +22 Firebrand damage. A flame held freely.'},
 ironbound:{name:'Workers’ brigandine',slot:'armor',hp:70,rarity:'Rare',description:'+70 health. A hundred small plates, each a worker’s gift.'},
 moonveil:{name:'Moonwell vestments',slot:'armor',hp:85,fire:8,rarity:'Rare',description:'+85 health, +8 fire damage. Syla’s debt, freely repaid.'},
 remembrance:{name:'Blade of remembrance',slot:'weapon',atk:21,fire:10,rarity:'Rare',description:'+21 steel, +10 fire. The names along its spine will not fade.'},
 accord:{name:'Mantle of the unbound',slot:'armor',hp:115,rarity:'Rare',description:'+115 health. Made for someone who chose their own name.'},
 worn:{name:'Worn exile blade',slot:'weapon',atk:0,rarity:'Common',description:'A serviceable edge. A long way from home.',effect:'No unique trick. Steel still costs no focus.'},
 iron:{name:'Roadwarden steel',slot:'weapon',atk:4,rarity:'Fine',focusOnHit:2,description:'+4 steel. Hits restore 2 focus. Forged for the long road.',effect:'Steel hits restore 2 focus.'},
 hook:{name:'Reaver hook',slot:'weapon',atk:2,fire:6,fireRange:40,rarity:'Fine',description:'+2 steel, +6 Firebrand, +40 Firebrand range. Taken from the road crews.',effect:'Firebrand reaches farther and hits harder.'},
 manacles:{name:'Jailer manacles',slot:'weapon',atk:3,interrupt:true,rarity:'Fine',description:'+3 steel. A strike during a windup interrupts the jailer’s chain, once every 6s.',effect:'Steel can interrupt a windup.'},
 hammer:{name:'Bridgewright hammer',slot:'weapon',atk:5,slashCd:.85,knockback:46,rarity:'Fine',description:'+5 steel. Slower swings that knock a foe back. Brann’s spare tool.',effect:'Steel knocks foes back, but swings slower.'},
 lantern:{name:'Causeway lantern',slot:'weapon',atk:1,fire:8,fireCost:14,rarity:'Fine',description:'+1 steel, +8 Firebrand. Firebrand costs 14 focus. Vesper’s road light.',effect:'Firebrand costs 14 focus.'},
 cinder:{name:'Cindersteel',slot:'weapon',atk:8,rarity:'Rare',description:'+8 weapon damage. The flame finally has a name.',effect:'A named edge. No extra trick beyond the steel.'},
 cloak:{name:'Traveller’s cloak',slot:'armor',hp:0,rarity:'Common',description:'A stolen crest stitched into the lining.',effect:'Light cloth. No unique ward.'},
 ranger:{name:'Mistwood mantle',slot:'armor',hp:22,dashCd:.25,heatFade:.6,rarity:'Fine',description:'+22 maximum health. Veilstep recovers sooner. The forest keeps its own.',effect:'Veilstep recovers 0.25s sooner.'},
 wrap:{name:'Iona’s wrap',slot:'armor',hp:12,mend:8,mendHeat:10,rarity:'Fine',description:'+12 health. Mend heals 8 more and cools 10 suspicion.',effect:'Mend heals more and cools suspicion.'},
 aegis:{name:'Warden’s coat',slot:'armor',hp:38,dr:.12,drHalf:true,rarity:'Rare',description:'+38 maximum health. 12% less damage while above half health.',effect:'Takes less damage while healthy.'},
};
export const SKILLS=[
 {id:'slash',key:'1',name:'Steel',icon:'⚔',cost:0,cd:.6,detail:'Strike a nearby enemy. Hold Space to keep attacking.'},
 {id:'fire',key:'2',name:'Firebrand',icon:'✦',cost:18,cd:3,detail:'A ranged burst. Suspicion makes later casts hit harder. At 60, strikes against you hit harder.'},
 {id:'mend',key:'3',name:'Mend',icon:'✚',cost:25,cd:10,detail:'Restore health with Embercraft.'},
 {id:'dash',key:'4',name:'Veilstep',icon:'➜',cost:12,cd:1.8,detail:'Dash in your movement direction. Evade attacks during the dash.'},
 {id:'nova',key:'5',name:'Cinderwake',icon:'✹',cost:32,cd:9,unlock:'forgeChoice',detail:'A ring of fire strikes nearby enemies. Unlocked in Chapter II.'},
 {id:'aegis',key:'6',name:'Nameward',icon:'◇',cost:28,cd:15,unlock:'archiveChoice',detail:'Halve incoming damage for 5 seconds. Unlocked in Chapter III.'},
 {id:'riposte',key:'7',name:'Riposte',icon:'↺',cost:10,cd:7,talent:'steel',rank:2,detail:'After a dodge, counter in melee. Refunds 8 focus on a hit.'},
 {id:'pyre',key:'8',name:'Pyre',icon:'✹',cost:22,cd:11,talent:'flame',rank:2,detail:'Spend stored suspicion for a close ring of fire. Heat falls after the burst.'},
 {id:'ward',key:'9',name:'Ashen Ward',icon:'◇',cost:18,cd:13,talent:'resolve',rank:2,detail:'Cut incoming damage for 3.2s and cool suspicion.'},
];
export const TALENT_CAP=7;
export const TALENTS={
 steel:{name:'Tempered steel',detail:'+2 sword damage per rank. Rank 2 unlocks Riposte. Rank 4 turns Steel into Guardbreak. Steel hits shed suspicion.',unlocks:['Riposte at rank 2','Guardbreak at rank 4']},
 flame:{name:'Living flame',detail:'+5 Firebrand damage per rank. Rank 2 unlocks Pyre. Rank 4 lets Firebrand chain. Each cast raises more suspicion.',unlocks:['Pyre at rank 2','Chain Firebrand at rank 4']},
 resolve:{name:'Unbroken',detail:'+15 maximum health per rank. Rank 2 unlocks Ashen Ward. Rank 4 makes Mend grant a brief ward. Suspicion fades faster.',unlocks:['Ashen Ward at rank 2','Warding Mend at rank 4']},
};
export const LORE=[
 ['The Cinder','You are Ash, an exile wearing a dead noble’s signet. The Conclave accepts bloodlines, not refugees. Your forbidden fire could expose the lie—or keep your people alive.'],
 ['House Vorthos','Kargan Ironheart. “Iron wills temper the soul.” Their champions prize strength and conquest.'],
 ['House Kaelen','Vespera Nightwhisper, called Vesper on the road. “Shadows dance where light dares not.” Her bargain may be the first honest promise in a kingdom of stolen names.'],
 ['House Mirex','Torin Stoneveil. “Silence is the sharpest blade.” The stone remembers every footstep.'],
 ['House Oryn','Garen Bloodsworn. “Blood binds tighter than golden chains.” Loyalty is their armor; betrayal, their oldest weapon.'],
 ['House Syla','Elara Moonhunger. “Grace is the mask of a hungry heart.” Bright banners hide a hungry court.'],
 ['The Arbiters','The judges answer to no house. They guard the roads to the Conclave and hunt the unregistered flame.'],
];
export const dist=(a,b)=>Math.hypot(a.x-b.x,a.y-b.y);
export const clamp=(v,a,b)=>Math.max(a,Math.min(b,v));
export const levelCost=level=>35+level*20;
export const enemyById=(s,id)=>s.enemies.find(e=>e.id===id);
export function stats(s){return {maxHp:100+(s.player.level-1)*12+s.talents.resolve*15+(ITEMS[s.gear.armor]?.hp||0),atk:10+(s.player.level-1)*2+s.talents.steel*2+(ITEMS[s.gear.weapon]?.atk||0),fire:26+(s.player.level-1)*3+s.talents.flame*5+(ITEMS[s.gear.weapon]?.fire||0)+(ITEMS[s.gear.armor]?.fire||0)};}
export const exposed=s=>s.heat>=60;
export function fireHeat(s,base=18){return Math.max(8,base+(s.talents.flame||0)*2-(s.talents.steel||0));}
export function firePower(s,scale=1){return stats(s).fire*scale*(1+Math.min(100,s.heat||0)/250);}
export function heatDecay(s){return (s.combat?4:3)+(s.talents.resolve||0)*.4+(ITEMS[s.gear?.armor]?.heatFade||0);}
export function roadWarned(s){return !!s.quests?.defiant&&!(s.quests.mara&&s.quests.brann);}

export const skillCost=(s,id)=>id==='fire'?(ITEMS[s.gear?.weapon]?.fireCost??18):id==='dash'&&s.quests.mara?8:SKILLS.find(k=>k.id===id)?.cost||0;
export const skillCooldown=(s,id)=>{
 if(id==='slash')return ITEMS[s.gear?.weapon]?.slashCd||.6;
 if(id==='dash'){const base=s.quests.mara?1.6:1.8;return Math.max(1.1,base-(ITEMS[s.gear?.armor]?.dashCd||0));}
 return SKILLS.find(k=>k.id===id)?.cd||0;
};
export const potionHeal=s=>s.quests.brann?65:50;

export const skillUnlocked=(s,id)=>{
 if(id==='slash'||id==='potion')return true;
 const k=SKILLS.find(k=>k.id===id);if(!k)return false;
 if(k.unlock)return !!s.campaign?.[k.unlock];
 if(k.talent)return (s.talents?.[k.talent]||0)>=k.rank;
 return true;
};

export const ECHO_TRIALS=[
 {name:'Trial of the Crown',pattern:['circle','lane'],detail:'Two strikes: leave the sweep, then sidestep the lane.'},
 {name:'Trial of Memory',pattern:['ring','circle'],detail:'Step into the hollow ring, then escape your marked ground.'},
 {name:'Trial of the Furnace',pattern:['lane','ring'],detail:'Sidestep the lane, then move into the hollow ring.'}
];
