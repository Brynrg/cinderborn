import {ITEMS,FOES,dist,stats} from './data.js';
import {regionData,nodes} from './regions.js';

export const PATH_SKILLS={
 riposte:{id:'riposte',key:'7',name:'Riposte',icon:'riposte',cost:10,cd:7,talent:'steel',rank:2,detail:'After a dodge, counter in melee. Refunds 8 focus on a hit.'},
 pyre:{id:'pyre',key:'8',name:'Pyre',icon:'pyre',cost:22,cd:11,talent:'flame',rank:2,detail:'Spend stored suspicion for a close ring of fire. Heat falls after the burst.'},
 ward:{id:'ward',key:'9',name:'Ashen Ward',icon:'ward',cost:18,cd:13,talent:'resolve',rank:2,detail:'Cut incoming damage for 3.2s and cool suspicion.'},
};

export const rank=(s,id)=>s.talents?.[id]||0;
export const pathReady=(s,skill)=>rank(s,skill.talent)>=skill.rank;
export const transformed=(s,tree)=>rank(s,tree)>=4;

export function gearFx(s){
 const weapon=ITEMS[s.gear?.weapon]||{},armor=ITEMS[s.gear?.armor]||{};
 return {
  focusOnHit:weapon.focusOnHit||0,
  fireRange:440+(weapon.fireRange||0),
  fireBonus:weapon.fire||0,
  fireCost:weapon.fireCost,
  interrupt:!!weapon.interrupt,
  knockback:weapon.knockback||0,
  slashCd:weapon.slashCd||.6,
  slashBonus:weapon.atk||0,
  dashCd:armor.dashCd||0,
  mendBonus:armor.mend||0,
  mendHeat:armor.mendHeat||0,
  dr:armor.dr||0,
  drHalf:!!armor.drHalf,
  heatFade:armor.heatFade||0,
 };
}

export function slashCooldown(s){return gearFx(s).slashCd;}
export function fireCost(s){return gearFx(s).fireCost??18;}
export function fireRange(s){return gearFx(s).fireRange;}
export function dashCooldown(s,base){return Math.max(1.1,base-(gearFx(s).dashCd||0));}

export function incomingScale(s){
 const fx=gearFx(s);
 let scale=1;
 if(s.player.shield>0)scale*=.5;
 if(s.player.ward>0)scale*=transformed(s,'resolve')?.55:.62;
 if(fx.dr&&(!fx.drHalf||s.player.hp>stats(s).maxHp/2))scale*=1-fx.dr;
 return scale;
}

export function sanctuary(s){
 const camp=regionData(s.zone).camp;
 if(dist(s.player,camp)<280)return true;
 return nodes(s).some(n=>n.kind==='rest'&&dist(s.player,n)<125);
}

export function compareGear(s,id){
 const item=ITEMS[id];if(!item)return '';
 const worn=ITEMS[s.gear[item.slot]]||{};
 const bits=[];
 const delta=(key,label)=>{const d=(item[key]||0)-(worn[key]||0);if(d)bits.push(`${d>0?'+':''}${d} ${label}`);};
 delta('atk','steel');delta('fire','fire');delta('hp','health');delta('fireRange','Firebrand range');
 if(item.effect&&item.effect!==worn.effect)bits.push(item.effect);
 return bits.join(' · ')||'Similar to the equipped piece.';
}

export function marchMaxHp(type,id){
 if(id==='south-jailer')return 168;
 if(id==='north-jailer')return 148;
 return FOES[type]?.hp||1;
}

export const CHAPTER_DROPS={
 'north-jailer':'manacles',
 'south-jailer':'hammer',
 hollowfang:'ranger',
 'seal-warden':'aegis',
};
