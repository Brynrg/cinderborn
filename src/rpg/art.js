// 3D world art. Portraits are original painted marks, not sprite sheets.
import {loadModels,modelStatus} from './gl/assets.js';

const portraits=new Map();
export const artStatus=()=>{
 const m=modelStatus();
 return {ready:m.ready,loaded:m.loaded,total:m.total,failed:m.failed,renderer:'webgl'};
};
export function loadArt(){loadModels();}
export const npcArt=id=>({rook:'rook','rook-citadel':'rook',sable:'sable','sable-citadel':'sable',iona:'iona','iona-fen':'iona',vesper:'vesper','vesper-fen':'vesper',mara:'mara',brann:'brann',anja:'anja',edda:'edda',kargan:'kargan',garen:'garen',torin:'torin',elara:'elara',herald:'herald'}[id]||'rook');
export const heroArt=()=>'ash';

const LOOK={
 ash:['#c4a070','#3a2a22'],rook:['#8aa0a4','#243038'],iona:['#b7cbb4','#2a3830'],sable:['#d0b080','#3a3024'],
 vesper:['#c0b0d4','#2c2838'],mara:['#d8c49a','#342c24'],brann:['#a8bcc8','#243038'],anja:['#d0b098','#342820'],
 edda:['#d0a070','#342418'],kargan:['#d0b070','#302818'],garen:['#c09088','#301c1c'],torin:['#b0c0c4','#243038'],
 elara:['#d0c0e0','#2c2434'],herald:['#e0d8b8','#2c2c24']
};
export function portraitUrl(id){
 const key=npcArt(id);if(portraits.has(key))return portraits.get(key);
 const [skin,cloak]=LOOK[key]||LOOK.rook;
 const c=document.createElement('canvas');c.width=152;c.height=152;const g=c.getContext('2d');
 g.fillStyle='#1a1614';g.fillRect(0,0,152,152);
 const glow=g.createRadialGradient(76,90,8,76,80,70);glow.addColorStop(0,'#ffb06055');glow.addColorStop(1,'#0000');g.fillStyle=glow;g.fillRect(0,0,152,152);
 g.fillStyle=cloak;g.beginPath();g.ellipse(76,118,46,40,0,0,Math.PI*2);g.fill();
 g.fillStyle=skin;g.beginPath();g.ellipse(76,68,26,30,0,0,Math.PI*2);g.fill();
 g.fillStyle='#1a1410';g.fillRect(62,64,8,4);g.fillRect(84,64,8,4);
 g.fillStyle='#3a2418';g.fillRect(70,82,14,3);
 const url=c.toDataURL('image/png');portraits.set(key,url);return url;
}
