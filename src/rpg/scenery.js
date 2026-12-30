import {WORLD} from './data.js';
import {regionData} from './regions.js';
import {nearRoad,water} from './world.js';
import {artImage,artStatus,groundReady,sheet,prop} from './art.js';
const cache=new Map();let textured=false;const fogCache=new Map();
function fogStamp(zone){
 if(fogCache.has(zone))return fogCache.get(zone);
 const cv=document.createElement('canvas');cv.width=480;cv.height=360;const ctx=cv.getContext('2d');
 const g=ctx.createRadialGradient(240,180,20,240,180,240);g.addColorStop(0,zone==='fen'?'#9ec8c418':zone==='forge'?'#c4784020':'#d8c8a014');g.addColorStop(1,'transparent');
 ctx.fillStyle=g;ctx.fillRect(0,0,480,360);fogCache.set(zone,cv);return cv;
}
const oval=(c,x,y,rx,ry,color)=>{c.fillStyle=color;c.beginPath();c.ellipse(x,y,rx,ry,0,0,Math.PI*2);c.fill();};
function pixelTile(img,size=96){
 const tile=document.createElement('canvas');tile.width=tile.height=size;const tc=tile.getContext('2d');
 tc.imageSmoothingEnabled=false;tc.drawImage(img,0,0,size,size);return tile;
}
function terrainLayer(zone){
 const r=regionData(zone),ROADS=r.roads,NPCS=r.npcs;
 const cv=document.createElement('canvas');cv.width=WORLD.width;cv.height=WORLD.height;const c=cv.getContext('2d');
 c.fillStyle=zone==='fen'?'#1c2c30':zone==='forge'?'#2e241c':zone==='citadel'?'#242a30':'#242c26';c.fillRect(0,0,cv.width,cv.height);
 const g=c.createLinearGradient(500,0,2450,1400);g.addColorStop(0,r.colors[0]);g.addColorStop(.4,r.colors[1]);g.addColorStop(1,r.colors[2]);c.fillStyle=g;c.fillRect(0,0,cv.width,cv.height);
 const ground=artImage('ashen-ground');
 if(ground){
  const tile=pixelTile(ground,zone==='forge'?80:96);
  c.save();c.imageSmoothingEnabled=false;c.globalAlpha=zone==='march'?.78:zone==='fen'?.62:.7;
  c.fillStyle=c.createPattern(tile,'repeat');c.fillRect(0,0,WORLD.width,WORLD.height);c.restore();
 }
 const wash=zone==='fen'?'#16343a':zone==='forge'?'#3a2216':zone==='citadel'?'#2a3238':'#2a3328';
 c.save();c.globalAlpha=zone==='march'?.28:.34;c.fillStyle=wash;c.fillRect(0,0,cv.width,cv.height);c.restore();
 for(let i=0;i<14000;i++){
  const x=(i*137.53)%2600,y=(i*73.91)%1700;
  c.fillStyle=i%5===0?'#d8c49a18':i%3?'#0c101418':'#6a5a3a14';
  c.fillRect(x,y,2+i%5,1+i%3);
 }
 for(let i=0;i<220;i++){
  const x=(i*211.7+40)%2520+20,y=(i*149.3+18)%1640+20;
  if(nearRoad({x,y},36,zone)||water(x,y,16,zone))continue;
  oval(c,x,y,10+i%16,5+i%8,i%2?'#1a181488':'#3a342866');
 }
 for(const road of ROADS){
  c.lineJoin='round';c.lineCap='round';
  for(const [width,color] of [[104,'#1a161288'],[78,'#5a4a38'],[58,'#7a684c'],[28,'#8d7858']]){
   c.strokeStyle=color;c.lineWidth=width;c.beginPath();road.forEach(([x,y],i)=>i?c.lineTo(x,y):c.moveTo(x,y));c.stroke();
  }
  c.strokeStyle='#c4a87822';c.lineWidth=2;c.beginPath();road.forEach(([x,y],i)=>i?c.lineTo(x,y):c.moveTo(x,y));c.stroke();
 }
 if(zone==='march'){
  c.fillStyle='#14282c';c.fillRect(1050,0,160,1700);c.fillStyle='#1f4548';c.fillRect(1070,0,120,1700);
  const river=artImage('water');if(river){c.save();c.beginPath();c.rect(1070,0,120,1700);c.clip();c.filter='saturate(.4) brightness(.55) hue-rotate(8deg)';c.fillStyle=c.createPattern(river,'repeat');c.fillRect(1070,0,120,1700);c.restore();}
  for(let y=0;y<1700;y+=19){c.strokeStyle=y%2?'#6a9a8a40':'#8ab8a428';c.lineWidth=2;c.beginPath();c.moveTo(1080,y);c.quadraticCurveTo(1125,y+8,1180,y+1);c.stroke();}
  for(const [y,h] of [[725,170],[1260,120]]){c.fillStyle='#2a261e';c.fillRect(1045,y-9,170,h+18);c.fillStyle='#6a5a42';c.fillRect(1050,y,160,h);for(let x=1056;x<1210;x+=18){c.fillStyle='#3e382c';c.fillRect(x,y,3,h);}c.fillStyle='#8a7858';c.fillRect(1040,y-10,180,9);c.fillRect(1040,y+h,180,9);}
  const bridge=artImage('bridge');if(bridge){c.save();c.imageSmoothingEnabled=false;c.filter='saturate(.45) brightness(.72) sepia(.2)';for(const [y,h] of [[725,170],[1260,120]])c.drawImage(bridge,0,0,192,64,1038,y-12,184,h+24);c.restore();}
  oval(c,360,960,178,145,'#4a4030');oval(c,360,960,160,130,'#5a4c38');
  for(let i=0;i<20;i++){const a=i/20*Math.PI*2;oval(c,360+Math.cos(a)*168,960+Math.sin(a)*135,10,7,'#2e2a22');}
  for(const [x,y] of [[250,900],[470,900],[300,1040],[430,1048]]){c.fillStyle='#2a1c14';c.fillRect(x,y,18,8);c.fillStyle='#e07838';c.fillRect(x+4,y-6,10,8);oval(c,x+9,y-2,16,10,'#ff9a4a33');}
  c.fillStyle='#4a524c';c.fillRect(2020,230,210,300);for(let x=2030;x<2230;x+=34)for(let y=240;y<530;y+=34){c.strokeStyle='#2e3834';c.strokeRect(x,y,31,31);}
  for(const x of [2045,2200])for(const y of [260,470]){c.fillStyle='#6a7268';c.fillRect(x,y,22,35);c.fillStyle='#8a8870';c.fillRect(x-4,y-5,30,10);}
  c.fillStyle='#3a4846';c.fillRect(2390,790,64,210);c.fillStyle='#6a7268';c.fillRect(2370,760,35,260);c.fillRect(2450,760,35,260);c.fillStyle='#8a8060';c.fillRect(2360,750,135,32);
  for(const n of NPCS.filter(n=>['mara','brann'].includes(n.id))){c.fillStyle='#1c201c80';c.fillRect(n.x-34,n.y-36,68,65);c.strokeStyle='#6a7268';c.lineWidth=4;for(let i=-32;i<=32;i+=16){c.beginPath();c.moveTo(n.x+i,n.y-38);c.lineTo(n.x+i,n.y+30);c.stroke();}}
 }else{
  oval(c,r.camp.x,r.camp.y,180,145,r.biome==='fen'?'#3a5054':'#5a4a38');
  if(zone==='forge'){for(const [x,y] of [[1060,220],[1730,230],[1770,1400]]){c.fillStyle='#1c1816';c.fillRect(x-65,y-50,130,100);oval(c,x,y,42,25,'#cf682f');oval(c,x,y,23,14,'#ffc170');for(let i=0;i<4;i++)oval(c,x+Math.sin(i)*20,y-35-i*21,18+i*6,14,'#2b303047');}c.strokeStyle='#1a1614';c.lineWidth=9;for(const y of [690,720]){c.beginPath();c.moveTo(800,y);c.lineTo(2160,y);c.stroke();}}
  if(zone==='fen'){for(const [x,y] of [[700,620],[1190,1070],[1640,620],[2200,1400]]){oval(c,x,y,130,60,'#142830');oval(c,x,y,110,45,'#2a505866');for(let i=0;i<7;i++)oval(c,x-75+i*24,y+Math.sin(i)*20,8,3,'#7a9a8877');}for(const n of r.nodes.filter(n=>n.kind==='record')){c.fillStyle='#4a5c5a';c.fillRect(n.x-46,n.y-48,92,65);c.strokeStyle='#8a9a90';c.strokeRect(n.x-46,n.y-48,92,65);}}
  if(zone==='citadel'){c.fillStyle='#5a5c56';c.fillRect(2000,650,480,400);for(let x=2020;x<2480;x+=48)for(let y=665;y<1050;y+=48){c.strokeStyle='#3a4240';c.strokeRect(x,y,43,43);}for(const x of [2025,2440])for(const y of [650,1020]){c.fillStyle='#7a7868';c.fillRect(x,y,26,70);c.fillRect(x-8,y-8,42,15);}}
 }
 const decoFilter=zone==='fen'?'hue-rotate(18deg) saturate(.4) brightness(.62)':zone==='march'?'saturate(.38) brightness(.62) sepia(.22)':'saturate(.32) brightness(.6)';
 for(let i=0;i<460;i++){const x=(i*137.53+71)%2540+30,y=(i*271.91+31)%1640+30;if(nearRoad({x,y},48,zone)||water(x,y,18,zone)||r.nodes.some(n=>Math.hypot(x-n.x,y-n.y)<70))continue;const key=zone==='forge'?'deco-'+(i%2?'04':'14'):zone==='citadel'?'deco-'+(i%2?'05':'15'):'deco-'+(['01','02','07','10','11'][i%5]);prop(c,key,x,y,40+i%18,{foot:.8,alpha:.78,filter:decoFilter});}
 for(let i=0;i<500;i++){const x=(i*193.91)%2560+20,y=(i*97.17)%1660+20;if(!nearRoad({x,y},24,zone)||water(x,y,12,zone))continue;c.fillStyle=i%2?'#f8dfac18':'#1a161425';c.fillRect(x,y,3+i%6,2+i%3);}
 return cv;
}
function oldTree(c,o){
 oval(c,o.x+10,o.y+5,o.size*.7,20,'#080c0a66');c.fillStyle='#2e2a22';c.fillRect(o.x-7,o.y-27,14,34);
 if(o.kind==='pillar'){c.fillStyle='#4a5256';c.fillRect(o.x-13,o.y-o.size*1.2,26,o.size*1.2);c.fillStyle='#7a7868';c.fillRect(o.x-19,o.y-o.size*1.2,38,10);c.fillRect(o.x-18,o.y,36,8);return;}
 if(o.kind==='rock'||o.kind==='slag'){c.fillStyle=o.kind==='slag'?'#4a3830':'#3e4840';c.beginPath();c.moveTo(o.x-o.size*.7,o.y);c.lineTo(o.x-o.size*.5,o.y-o.size*.55);c.lineTo(o.x+o.size*.15,o.y-o.size*.8);c.lineTo(o.x+o.size*.65,o.y-15);c.lineTo(o.x+o.size*.4,o.y+10);c.closePath();c.fill();c.strokeStyle='#6a685888';c.stroke();return;}
 const palette=o.kind==='willow'?['#1e3438','#2a484c','#3a5a56']:o.shade>.5?['#14241c','#1c3226','#243c2c']:['#162820','#1e3428','#284034'];
 for(let i=0;i<3;i++){const yy=o.y-o.size*.4-i*o.size*.38,rx=o.size*(.85-i*.18);c.fillStyle=palette[i];c.beginPath();c.moveTo(o.x,yy-o.size*.85);c.quadraticCurveTo(o.x+rx*.6,yy-o.size*.25,o.x+rx,yy+8);c.quadraticCurveTo(o.x,yy+24,o.x-rx,yy+8);c.quadraticCurveTo(o.x-rx*.6,yy-o.size*.25,o.x,yy-o.size*.85);c.fill();}
}
function oldBuilding(c,b){
 c.fillStyle='#080c0a66';c.fillRect(b.x+15,b.y+20,b.w,b.h);c.fillStyle='#6a5e48';c.fillRect(b.x,b.y,b.w,b.h);c.fillStyle='#2a2218';c.fillRect(b.x+b.w*.4,b.y+b.h-30,24,30);
 c.fillStyle=b.roof;c.beginPath();c.moveTo(b.x-10,b.y+20);c.lineTo(b.x+b.w/2,b.y-35);c.lineTo(b.x+b.w+10,b.y+20);c.lineTo(b.x+b.w+10,b.y+45);c.lineTo(b.x-10,b.y+45);c.closePath();c.fill();
 c.strokeStyle='#8a705066';c.lineWidth=3;c.beginPath();c.moveTo(b.x-10,b.y+20);c.lineTo(b.x+b.w/2,b.y-35);c.lineTo(b.x+b.w+10,b.y+20);c.stroke();
 c.fillStyle='#e0a06080';c.fillRect(b.x+12,b.y+45,17,17);
}

export function terrain(zone){
 const ready=artStatus().ready&&groundReady();
 if(ready&&!textured){cache.clear();textured=true;}
 if(!cache.has(zone))cache.set(zone,terrainLayer(zone));
 return cache.get(zone);
}
export function drawScenery(c,o,s,reduced){
 if(o.kind==='tree'||o.kind==='willow'){
  const filter=o.kind==='willow'?'hue-rotate(12deg) saturate(.32) brightness(.52)':o.shade>.55?'saturate(.28) brightness(.48) sepia(.28)':'saturate(.32) brightness(.52) sepia(.22)';
  const frame=reduced?0:Math.floor(s.time*7+o.x)%6;
  if(sheet(c,'tree',o.x,o.y,{col:frame%4,row:Math.floor(frame/4),foot:170,scale:o.size/70,filter})){
   if(o.kind==='willow'){c.strokeStyle='#6a8a7a33';c.lineWidth=2;for(let i=0;i<4;i++){c.beginPath();const x=o.x-20+i*13;c.moveTo(x,o.y-52);c.quadraticCurveTo(x+5,o.y-30,x+Math.sin((reduced?0:s.time)+i)*3,o.y-14);c.stroke();}}
   return;
  }
 }
 if(['rock','slag'].includes(o.kind)&&prop(c,'deco-06',o.x,o.y,o.size*1.8,{foot:.72,filter:o.kind==='slag'?'sepia(.7) saturate(.5) brightness(.55)':'saturate(.3) brightness(.58)'}))return;
 if(o.kind==='pillar'){
  if(o.shade<.25&&prop(c,'deco-06',o.x,o.y,o.size*1.7,{foot:.72,filter:'saturate(.22) brightness(.55)'}))return;const h=o.size*1.35;c.fillStyle='#0c101466';c.beginPath();c.ellipse(o.x+10,o.y+3,26,11,0,0,Math.PI*2);c.fill();c.fillStyle='#3a4048';c.fillRect(o.x-18,o.y-6,36,11);c.fillStyle='#5a5c58';c.fillRect(o.x-13,o.y-h,26,h);c.fillStyle='#7a7868';c.fillRect(o.x-13,o.y-h,7,h);c.fillStyle='#3e4448';c.fillRect(o.x+8,o.y-h,5,h);c.fillStyle='#8a8470';c.fillRect(o.x-21,o.y-h-9,42,11);c.fillRect(o.x-22,o.y-6,44,7);c.fillStyle='#4a5250';for(let i=0;i<4;i++){c.fillRect(o.x-12,o.y-12-i*16,24,2);c.fillRect(o.x-10,o.y-17-i*16,3,3);}c.fillStyle='#2e3c3a';c.fillRect(o.x-20,o.y-4,11,3);c.fillRect(o.x+10,o.y-6,8,3);c.strokeStyle='#3a4248';c.lineWidth=2;c.beginPath();c.moveTo(o.x+3,o.y-h);c.lineTo(o.x-2,o.y-h+16);c.lineTo(o.x+4,o.y-h+22);c.stroke();return;
 }
 oldTree(c,o);
}
export function drawBuilding(c,b,zone,index=0){
 const color=zone==='march'?(index%2?'blue':'red'):zone==='forge'?'red':zone==='fen'?'purple':'yellow';
 const key=zone==='forge'&&b.w>160?'mine':b.w>=180?'castle-'+color:b.w>=145?'tower-'+color:'house-'+color;
 const filter=zone==='forge'?'saturate(.4) brightness(.62) sepia(.18)':zone==='fen'?'saturate(.36) brightness(.6)':'saturate(.42) brightness(.64) sepia(.2)';
 if(!prop(c,key,b.x+b.w/2,b.y+b.h,b.w+(key.startsWith('castle')?70:35),{foot:key==='mine'?.88:key.startsWith('castle')?.85:.9,filter}))oldBuilding(c,b);
}
export function worldAtmosphere(c,s,view,reduced){
 const t=reduced?0:s.time,zone=s.zone;
 if(zone==='march'){
  c.save();c.beginPath();c.rect(1070,0,120,725);c.rect(1070,895,120,365);c.rect(1070,1380,120,320);c.clip();
  for(let i=0;i<42;i++){const y=(i*47+t*12)%1700;c.strokeStyle='#8ab8a440';c.lineWidth=2;c.beginPath();c.moveTo(1080+Math.sin(i)*15,y);c.quadraticCurveTo(1120,y+6,1180+Math.sin(i+1)*9,y);c.stroke();}c.restore();
 }
 if(zone==='forge'){for(const [x,y] of [[1060,220],[1730,230],[1770,1400]]){sheet(c,'fire',x,y,{cell:128,col:Math.floor(t*10)%7,foot:99,scale:.65});}}
 const fogCount=zone==='fen'?5:4;
 for(let i=0;i<fogCount;i++){
  const x=(i*430+t*(zone==='fen'?11:6))%3000-200,y=220+i*210+(Math.sin(t*.4+i)*30);
  if(Math.abs(x-view.cx)>view.w/view.scale/2+280||Math.abs(y-view.cy)>view.h/view.scale/2+220)continue;
  c.drawImage(fogStamp(zone),x-240,y-180,480,360);
 }
 const count=zone==='fen'?48:zone==='forge'?64:56;
 for(let i=0;i<count;i++){
  const x=(i*173.7+t*(zone==='forge'?9:5))%2600,y=(i*231.3-t*(zone==='forge'?22:9)+17000)%1700;
  if(Math.abs(x-view.cx)>view.w/view.scale/2+30||Math.abs(y-view.cy)>view.h/view.scale/2+30)continue;
  c.globalAlpha=reduced?.32:.26+(Math.sin(t*1.3+i)+1)*.24;c.fillStyle=zone==='forge'?'#ffc078':zone==='fen'?'#a9efe3':'#e8c48a';c.fillRect(x,y,zone==='forge'?3:2,zone==='forge'?4:3);
 }c.globalAlpha=1;
}
