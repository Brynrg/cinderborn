import * as THREE from 'three';
import {EffectComposer} from 'three/addons/postprocessing/EffectComposer.js';
import {RenderPass} from 'three/addons/postprocessing/RenderPass.js';
import {UnrealBloomPass} from 'three/addons/postprocessing/UnrealBloomPass.js';
import {OutputPass} from 'three/addons/postprocessing/OutputPass.js';
import {WORLD,FOES,dist} from '../data.js';
import {terrainFor} from '../world.js';
import {people} from '../story.js';
import {trackedObjective,questMark} from '../guidance.js';
import {nodes,regionData} from '../regions.js';
import {observeWorld,actorView,setAnimationStatus} from '../actors.js';
import {M,toX,toZ,fromX,fromZ,groundHeight,placeCamera,projectWorld,unprojectScreen,cameraFor,setViewZone} from './coords.js';
import {loadModels,spawn,findClip,bone,modelStatus} from './assets.js';

const reduced=()=>typeof matchMedia==='function'&&matchMedia('(prefers-reduced-motion: reduce)').matches;
const qualityKey='cinderborn-quality';
function defaultQuality(){
 try{
  const canvas=document.createElement('canvas');
  const gl=canvas.getContext('webgl')||canvas.getContext('experimental-webgl');
  const dbg=gl&&gl.getExtension('WEBGL_debug_renderer_info');
  const name=dbg?String(gl.getParameter(dbg.UNMASKED_RENDERER_WEBGL)):'';
  if(/swiftshader|llvmpipe|softpipe|software/i.test(name))return 'low';
 }catch{/* A missing debug string keeps the default picture. */}
 return 'high';
}
export const getQuality=()=>{try{return localStorage.getItem(qualityKey)||defaultQuality();}catch{return defaultQuality();}};
export function setQuality(q){try{localStorage.setItem(qualityKey,q);}catch{/* Quality stays in memory for this session. */} if(state){applyQuality(q);state.zone=null;}}

const ZONE={
 march:{sky:0x1a2428,fog:0x243038,ground:[[.28,.30,.24],[.32,.28,.22],[.24,.27,.22]],water:0x1c4650,hearth:0xff8a3c},
 forge:{sky:0x241814,fog:0x3a241c,ground:[[.36,.24,.18],[.40,.26,.18],[.28,.20,.16]],water:0x3a2820,hearth:0xff6a28},
 fen:{sky:0x142428,fog:0x1c3438,ground:[[.20,.30,.28],[.22,.34,.30],[.16,.26,.24]],water:0x1a4850,hearth:0x7ad0c0},
 citadel:{sky:0x1c2028,fog:0x2a3038,ground:[[.28,.30,.34],[.32,.32,.34],[.22,.24,.28]],water:0x243848,hearth:0xe0c080}
};

let state=null;
const actors=new Map();
let lastHp=null,shake=0,lastTime=0;

function canvasGL(canvas){
 try{return !!(canvas.getContext('webgl2')||canvas.getContext('webgl'));}catch{return false;}
}
export function webglAvailable(canvas){return canvasGL(canvas);}

function applyQuality(q){
 if(!state)return;
 const high=q==='high',med=q!=='low';
 state.renderer.setPixelRatio(Math.min(devicePixelRatio||1,high?1.6:med?1.15:1));
 state.renderer.shadowMap.enabled=med;
 state.sun.castShadow=med;
 state.sun.shadow.mapSize.set(high?2048:1024,high?2048:1024);
 state.bloom.enabled=med;
 state.quality=q;
}

function ensure(canvas){
 if(state&&state.canvas===canvas)return state;
 const renderer=new THREE.WebGLRenderer({canvas,antialias:true,alpha:false,powerPreference:'high-performance',preserveDrawingBuffer:true});
 renderer.outputColorSpace=THREE.SRGBColorSpace;
 renderer.toneMapping=THREE.ACESFilmicToneMapping;
 renderer.toneMappingExposure=1.08;
 renderer.shadowMap.enabled=true;
 renderer.shadowMap.type=THREE.PCFSoftShadowMap;
 const scene=new THREE.Scene();
 const camera=new THREE.PerspectiveCamera(40,1,.1,220);
 const hemi=new THREE.HemisphereLight(0xa8b4bc,0x3a2a20,1.02);
 const sun=new THREE.DirectionalLight(0xffd0a4,1.38);
 sun.position.set(-18,28,12);sun.castShadow=true;
 sun.shadow.camera.near=1;sun.shadow.camera.far=80;
 sun.shadow.camera.left=-28;sun.shadow.camera.right=28;sun.shadow.camera.top=28;sun.shadow.camera.bottom=-28;
 sun.shadow.bias=-.0008;
 const hearth=new THREE.PointLight(0xff8a3c,22,20,1.35);
 const fill=new THREE.PointLight(0xffc080,8.4,16,1.5);
 scene.add(hemi,sun,sun.target,hearth,fill);
 const composer=new EffectComposer(renderer);
 const renderPass=new RenderPass(scene,camera);
 const bloom=new UnrealBloomPass(new THREE.Vector2(1,1),.42,.38,.62);
 const output=new OutputPass();
 composer.addPass(renderPass);composer.addPass(bloom);composer.addPass(output);
 const labels=document.createElement('canvas');
 labels.id='labels';labels.setAttribute('aria-hidden','true');
 labels.style.cssText='position:absolute;inset:0;width:100%;height:100%;pointer-events:none;z-index:1';
 canvas.parentElement?.appendChild(labels);
 state={canvas,renderer,scene,camera,hemi,sun,hearth,fill,composer,bloom,labels,quality:getQuality(),zone:null,terrain:null,water:null,props:new THREE.Group(),actors:new THREE.Group(),fx:new THREE.Group(),embers:null,ready:false,loading:loadModels()};
 scene.add(state.props,state.actors,state.fx);
 state.loading.then(status=>{state.ready=!!status.ready;});
 applyQuality(state.quality);
 return state;
}

function hash(n){n=Math.sin(n*127.1)*43758.5453;return n-Math.floor(n);}
let groundTex=null;
function groundMap(){
 if(groundTex)return groundTex;
 const c=document.createElement('canvas');c.width=c.height=256;
 const ctx=c.getContext('2d'),img=ctx.createImageData(256,256);
 for(let y=0;y<256;y++)for(let x=0;x<256;x++){
  const n=hash(x*12.1+y*7.7),m=hash(x*.37+y*.51),p=hash(x*1.7+y*2.3);
  const ash=p>.82?18:p<.12?-16:0;
  const v=128+n*28+m*18+ash,i=(y*256+x)*4;
  img.data[i]=v+6;img.data[i+1]=v*.9;img.data[i+2]=v*.74;img.data[i+3]=255;
 }
 ctx.putImageData(img,0,0);
 groundTex=new THREE.CanvasTexture(c);
 groundTex.wrapS=groundTex.wrapT=THREE.RepeatWrapping;
 groundTex.repeat.set(28,18);
 groundTex.colorSpace=THREE.SRGBColorSpace;
 return groundTex;
}

function buildTerrain(zone){
 const r=regionData(zone),pal=ZONE[zone]||ZONE.march;
 const geo=new THREE.PlaneGeometry(WORLD.width*M,WORLD.height*M,220,144);
 geo.rotateX(-Math.PI/2);
 const pos=geo.attributes.position,colors=[];
 const cx=WORLD.width*M/2,cz=WORLD.height*M/2;
 for(let i=0;i<pos.count;i++){
  const x=fromX(pos.getX(i)+cx),y=fromZ(pos.getZ(i)+cz);
  const h=groundHeight(x,y,zone,r.river);
  pos.setY(i,h);
  const road=r.roads.some(road=>road.slice(1).some((b,k)=>{
   const a=road[k],dx=b[0]-a[0],dy=b[1]-a[1],t=Math.max(0,Math.min(1,((x-a[0])*dx+(y-a[1])*dy)/(dx*dx+dy*dy||1)));
   return Math.hypot(x-a[0]-t*dx,y-a[1]-t*dy)<48;
  }));
  const wet=r.river&&x>r.river.x&&x<r.river.x+r.river.w;
  const n=hash(x* .07+y*.05);
  const base=wet?[.14,.26,.28]:road?[.36,.28,.20]:pal.ground[n>.66?0:n>.33?1:2];
  colors.push(base[0]*(.86+n*.2),base[1]*(.86+n*.2),base[2]*(.86+n*.2));
 }
 geo.setAttribute('color',new THREE.Float32BufferAttribute(colors,3));
 geo.computeVertexNormals();
 const mat=new THREE.MeshStandardMaterial({vertexColors:true,map:groundMap(),roughness:.94,metalness:.03,flatShading:true});
 const mesh=new THREE.Mesh(geo,mat);
 mesh.position.set(cx,0,cz);mesh.receiveShadow=true;mesh.name='terrain';
 return mesh;
}

function buildWater(zone){
 const r=regionData(zone);if(!r.river)return null;
 const geo=new THREE.PlaneGeometry(r.river.w*M,WORLD.height*M,8,40);
 geo.rotateX(-Math.PI/2);
 const mat=new THREE.MeshStandardMaterial({color:(ZONE[zone]||ZONE.march).water,roughness:.18,metalness:.35,transparent:true,opacity:.82});
 const mesh=new THREE.Mesh(geo,mat);
 mesh.position.set(toX(r.river.x+r.river.w/2),-.42,toZ(WORLD.height/2));
 mesh.name='water';
 return mesh;
}

function place(file,x,y,zone,{height=2,tint,rot=0,opacity=1}={}){
 const obj=spawn(file,{height,tint,opacity});
 if(!obj)return null;
 const h=groundHeight(x,y,zone,regionData(zone).river);
 obj.position.set(toX(x),h,toZ(y));
 obj.rotation.y=rot;
 obj.userData.occlude=height>2.2;
 obj.updateMatrixWorld(true);
 obj.userData.box=new THREE.Box3().setFromObject(obj);
 return obj;
}

function dress(zone){
 const g=state.props;while(g.children.length)g.remove(g.children[0]);
 const r=regionData(zone),{scenery,buildings}=terrainFor(zone);
 const trees=zone==='fen'?['nature/Willow_1.glb','nature/Willow_2.glb','nature/Willow_Dead_2.glb']:zone==='citadel'?['nature/CommonTree_Dead_1.glb','props/Column.glb','nature/PineTree_3.glb']:zone==='forge'?['nature/CommonTree_Dead_1.glb','nature/Rock_4.glb','nature/PineTree_1.glb']:['nature/PineTree_1.glb','nature/PineTree_3.glb','nature/CommonTree_1.glb','nature/CommonTree_2.glb','nature/CommonTree_Dead_1.glb'];
 scenery.forEach((o,i)=>{
  if(state.quality==='low'&&i%2)return;
  if(state.quality==='medium'&&i%3===0&&o.kind==='tree')return;
  const kind=o.kind;
  let file=trees[i%trees.length],height=5.4+(o.shade||0)*2.2;
  if(kind==='rock'||kind==='slag'){file=i%2?'nature/Rock_4.glb':'nature/Rock_Moss_2.glb';height=1.1+(o.shade||0);}
  if(kind==='pillar'){file='props/Column.glb';height=3.4;}
  if(kind==='willow'){file=trees[i%trees.length];height=4.6;}
  const tint=kind==='rock'||kind==='slag'?(zone==='forge'?0xe0c4b4:0xe4e0d8):kind==='pillar'?0xe8e0d4:undefined;
  const obj=place(file,o.x,o.y,zone,{height,rot:o.shade*6.2,tint});
  if(obj){
   obj.traverse(m=>{
    if(!m.isMesh)return;
    m.castShadow=false;
    if(kind==='rock'||kind==='slag'||kind==='pillar')return;
    const mats=Array.isArray(m.material)?m.material:[m.material];
    for(const mat of mats){
     if(!mat?.color||mat.color.g<=mat.color.r)continue;
     mat.emissive=new THREE.Color(zone==='fen'?0x1a3330:0x24351c);
     mat.emissiveIntensity=.34;
    }
   });
   g.add(obj);
  }
 });
 const houses=['village/House_1.glb','village/House_2.glb','village/House_3.glb','village/Inn.glb','village/Blacksmith.glb','village/Stable.glb','village/House_4.glb','village/Bell_Tower.glb'];
 buildings.forEach((b,i)=>{
  const obj=place(houses[i%houses.length],b.x+b.w/2,b.y+b.h/2,zone,{height:zone==='citadel'?7.2:6.2,rot:(i%2)*.4,tint:zone==='forge'?0xd0b8a4:0xe0d4c4});
  if(obj){obj.userData.occlude=true;g.add(obj);}
 });
 if(r.river)for(const [y0,hh] of r.river.bridges){
  for(let i=0;i<5;i++){
   const log=place('nature/WoodLog.glb',r.river.x+r.river.w/2,y0+18+i*(hh-30)/4,zone,{height:.35,rot:Math.PI/2});
   if(log){log.scale.x*=2.4;g.add(log);}
  }
 }
 const camp=r.camp;
 const extras=zone==='forge'?[
  ['village/Bonfire_Lit.glb',camp.x,camp.y,1.15,0],
  ['props/Bonfire_Fire.glb',camp.x,camp.y,.95,0],
  ['village/Barrel.glb',camp.x-42,camp.y+36,.95,0],
  ['village/Barrel.glb',camp.x-58,camp.y+18,.8,.4],
  ['village/Crate.glb',camp.x+40,camp.y+42,.75,.3],
  ['village/Cart.glb',camp.x+120,camp.y-16,1.55,.6],
  ['village/Blacksmith.glb',camp.x-130,camp.y-20,5.4,.2],
  ['nature/Rock_4.glb',camp.x+70,camp.y+70,1.4,0],
  ['nature/Rock_Moss_2.glb',camp.x-90,camp.y+80,1.2,.5],
  ['nature/CommonTree_Dead_1.glb',camp.x+150,camp.y-70,5.6,0],
  ['props/WoodenTorch_Fire.glb',camp.x-48,camp.y+18,1.6,0],
  ['props/WoodenTorch_Fire.glb',camp.x+52,camp.y-28,1.6,0],
  ['props/DungeonTorch.glb',camp.x+16,camp.y-64,1.5,0]
 ]:zone==='fen'?[
  ['village/Bonfire_Lit.glb',camp.x,camp.y,1.05,0],
  ['props/Bonfire_Fire.glb',camp.x,camp.y,.85,0],
  ['props/Tent.glb',camp.x-76,camp.y-28,2.2,.4],
  ['nature/Willow_1.glb',camp.x+130,camp.y-40,4.8,0],
  ['nature/Willow_2.glb',camp.x-150,camp.y+50,4.6,.4],
  ['nature/Willow_Dead_2.glb',camp.x+40,camp.y-120,4.4,0],
  ['nature/Rock_Moss_2.glb',camp.x+64,camp.y+58,1.15,0],
  ['village/Well.glb',camp.x+18,camp.y-78,1.7,0],
  ['props/WoodenTorch_Fire.glb',camp.x-46,camp.y+16,1.55,0],
  ['props/WoodenTorch_Fire.glb',camp.x+50,camp.y-24,1.55,0],
  ['nature/Bush_1.glb',camp.x-120,camp.y+64,1.2,0]
 ]:zone==='citadel'?[
  ['village/Bonfire_Lit.glb',camp.x,camp.y,1.05,0],
  ['props/Bonfire_Fire.glb',camp.x,camp.y,.85,0],
  ['props/Column.glb',camp.x-90,camp.y-50,4.2,0],
  ['props/Column.glb',camp.x+96,camp.y-36,4.4,.2],
  ['props/Column.glb',camp.x-40,camp.y+110,3.6,0],
  ['nature/CommonTree_Dead_1.glb',camp.x+140,camp.y+40,5.8,0],
  ['village/Crate.glb',camp.x+34,camp.y+48,.7,.2],
  ['props/Chest_Closed.glb',camp.x-36,camp.y+42,.7,0],
  ['props/WoodenTorch_Fire.glb',camp.x-50,camp.y+14,1.6,0],
  ['props/WoodenTorch_Fire.glb',camp.x+54,camp.y-22,1.6,0],
  ['props/DungeonTorch.glb',camp.x+8,camp.y-70,1.55,0]
 ]:[
  ['props/Tent.glb',camp.x-70,camp.y-40,2.4,.3],
  ['props/Tent.glb',camp.x+80,camp.y+20,2.2,-.5],
  ['village/Bonfire_Lit.glb',camp.x,camp.y,1.1,0],
  ['props/Bonfire_Fire.glb',camp.x,camp.y,.9,0],
  ['village/Barrel.glb',camp.x-30,camp.y+50,.9,0],
  ['village/Crate.glb',camp.x+36,camp.y+46,.7,.4],
  ['village/Well.glb',camp.x+10,camp.y-80,1.8,0],
  ['village/Cart.glb',camp.x+110,camp.y-10,1.5,.8],
  ['village/MarketStand_1.glb',camp.x-110,camp.y+30,2.2,.2],
  ['props/WoodenTorch_Fire.glb',camp.x-48,camp.y+18,1.6,0],
  ['props/WoodenTorch_Fire.glb',camp.x+52,camp.y-28,1.6,0],
  ['nature/Bush_1.glb',camp.x-140,camp.y+70,1.1,0],
  ['nature/TreeStump.glb',camp.x+20,camp.y+90,.6,0],
  ['nature/PineTree_1.glb',camp.x-170,camp.y-90,6.2,0],
  ['nature/CommonTree_2.glb',camp.x+170,camp.y+80,5.8,.5]
 ];
 for(const [file,x,y,height,rot] of extras){const obj=place(file,x,y,zone,{height,rot});if(obj){if(/Fire|Torch|Bonfire/.test(file))obj.traverse(m=>{if(m.isMesh&&m.material?.emissive){m.material.emissive=new THREE.Color(0xff6a22);m.material.emissiveIntensity=1.4;}});g.add(obj);}}
 for(let i=0;i<18;i++){
  const x=camp.x-160+hash(i+3)*320,y=camp.y-120+hash(i+9)*240;
  if(Math.hypot(x-camp.x,y-camp.y)<70)continue;
  const grass=place('nature/Grass.glb',x,y,zone,{height:.35,rot:hash(i)*6});
  if(grass)g.add(grass);
 }
}

function rebuild(zone){
 if(state.terrain){state.scene.remove(state.terrain);state.terrain.geometry.dispose();}
 if(state.water){state.scene.remove(state.water);state.water.geometry.dispose();}
 if(state.embers)state.scene.remove(state.embers);
 state.terrain=buildTerrain(zone);state.scene.add(state.terrain);
 state.water=buildWater(zone);if(state.water)state.scene.add(state.water);
 dress(zone);
 const pal=ZONE[zone]||ZONE.march;
 state.scene.background=new THREE.Color(pal.sky);
 state.scene.fog=new THREE.FogExp2(pal.fog,zone==='fen'?.016:.010);
 state.hearth.color.set(pal.hearth);
 const count=state.quality==='low'?80:220;
 const eg=new THREE.BufferGeometry(),ep=new Float32Array(count*3);
 for(let i=0;i<count;i++){ep[i*3]=(Math.random()-.5)*40;ep[i*3+1]=Math.random()*6;ep[i*3+2]=(Math.random()-.5)*40;}
 eg.setAttribute('position',new THREE.BufferAttribute(ep,3));
 state.embers=new THREE.Points(eg,new THREE.PointsMaterial({color:0xffb060,size:.08,transparent:true,opacity:.75,depthWrite:false}));
 state.scene.add(state.embers);
 state.zone=zone;
}

const CAST={
 ash:{file:'chars/Knight.glb',height:1.82,tint:0xe8d2b0,prop:'props/Sword.glb'},
 rook:{file:'chars/animatedmen__Male_LongSleeve.glb',height:1.78,tint:0xc5d0d4},
 iona:{file:'chars/animatedwomen__Female_Dress.glb',height:1.68,tint:0xd5e4d4},
 sable:{file:'chars/animatedwomen__Female_Alternative.glb',height:1.7,tint:0xe0c8a4},
 vesper:{file:'chars/animatedwomen__Female_Casual.glb',height:1.7,tint:0xd0c0e0},
 mara:{file:'chars/animatedwomen__Female_TankTop.glb',height:1.66,tint:0xe4d4b0},
 brann:{file:'chars/animatedmen__Male_Shirt.glb',height:1.8,tint:0xc8d4dc},
 anja:{file:'chars/animatedwomen__Female_Casual.glb',height:1.68,tint:0xe0c0a8},
 edda:{file:'chars/animatedwomen__Female_Dress.glb',height:1.7,tint:0xe0b888},
 kargan:{file:'chars/animatedmen__Male_Suit.glb',height:1.84,tint:0xe0c090,prop:'props/Sword.glb'},
 garen:{file:'chars/animatedmen__Male_Shirt.glb',height:1.82,tint:0xd0a0a0,prop:'props/Sword.glb'},
 torin:{file:'chars/animatedmen__Male_LongSleeve.glb',height:1.8,tint:0xc8d4d8},
 elara:{file:'chars/animatedwomen__Female_Dress.glb',height:1.7,tint:0xe0d0f0},
 herald:{file:'chars/animatedwomen__Female_Casual.glb',height:1.72,tint:0xe8e0c8},
 'rook-citadel':{file:'chars/animatedmen__Male_LongSleeve.glb',height:1.78,tint:0xc5d0d4},
 'sable-citadel':{file:'chars/animatedwomen__Female_Alternative.glb',height:1.7,tint:0xe0c8a4},
 'vesper-fen':{file:'chars/animatedwomen__Female_Casual.glb',height:1.7,tint:0xd0c0e0},
 'iona-fen':{file:'chars/animatedwomen__Female_Dress.glb',height:1.68,tint:0xd5e4d4}
};
const FOE={
 wolf:{file:'animals/Wolf.glb',height:.95,tint:0xc8c0b0},
 hound:{file:'animals/Wolf.glb',height:1.2,tint:0x8ec0c0},
 ashhound:{file:'animals/Wolf.glb',height:1.15,tint:0xd09070,emissive:0x6a3010},
 stalker:{file:'animals/Fox.glb',height:1.25,tint:0x9cbcb0},
 raider:{file:'chars/animatedmen__Male_Casual.glb',height:1.76,tint:0xd0a090,prop:'props/Sword.glb'},
 jailer:{file:'chars/animatedmen__Male_Suit.glb',height:1.82,tint:0xc8ccc8,prop:'props/Helmet1.glb'},
 watcher:{file:'chars/animatedwomen__Female_Alternative.glb',height:1.7,tint:0xc8c0b4,prop:'props/Bow_Wooden.glb'},
 marksman:{file:'chars/animatedwomen__Female_Alternative.glb',height:1.72,tint:0xd0b0a0,prop:'props/Bow_Wooden.glb'},
 warden:{file:'chars/Knight.glb',height:2.05,tint:0xe0c888,prop:'props/Helmet1.glb'},
 commander:{file:'chars/Knight.glb',height:3.15,tint:0xffffff,prop:'props/Sword_big.glb',crown:true,helmet:true,cloak:0x3a1410,armor:0x3a342e},
 enforcer:{file:'chars/animatedmen__Male_LongSleeve.glb',height:1.84,tint:0xb8a898,prop:'props/Helmet1.glb'},
 shade:{file:'chars/animatedmonster__Skeleton.glb',height:1.9,tint:0xc0b0f0,opacity:.78,emissive:0x403060},
 wisp:{file:'chars/animatedmonster__Bat.glb',height:1.15,tint:0xb0f0e0,emissive:0x40a090},
 champion:{file:'chars/Knight.glb',height:2.1,tint:0xd0d4dc,prop:'props/Sword.glb'},
 bailiff:{file:'chars/Knight.glb',height:2.95,tint:0xffffff,prop:'props/Sword_big.glb',crown:true,helmet:true,cloak:0x4a2810,armor:0x5a4630},
 captain:{file:'chars/animatedmen__Male_Suit.glb',height:2.15,tint:0xd09088,prop:'props/Sword.glb'},
 archivist:{file:'chars/animatedmonster__Skeleton.glb',height:2.5,tint:0xb0d0dc,prop:'props/Book.glb',opacity:.9},
 judge:{file:'chars/Knight.glb',height:3.35,tint:0xffffff,prop:'props/Sword_big.glb',crown:true,helmet:true,cloak:0x2a2418,armor:0x4a4030}
};

function attachTo(parent,item){
 parent.add(item);
 parent.updateWorldMatrix(true,false);
 const scale=new THREE.Vector3();
 parent.getWorldScale(scale);
 const s=Math.max(scale.x,scale.y,scale.z,0.0001);
 item.scale.multiplyScalar(1/s);
}
function attachProp(root,file,height){
 const item=spawn(file,{height});
 if(!item)return;
 const hand=bone(root,n=>/hand/i.test(n)&&/(r|right)/i.test(n))||bone(root,n=>/hand/i.test(n));
 if(hand){item.position.set(0,.05,.02);item.rotation.set(Math.PI/2,0,0);attachTo(hand,item);}
 else{item.position.set(.28,root.userData.height*.55,.12);root.add(item);}
}
function attachCrown(root){
 const crown=spawn('props/Crown.glb',{height:.34,tint:0xffe0a0,emissive:0x806020});
 if(!crown)return;
 const head=bone(root,n=>n==='Head')||bone(root,n=>/head/i.test(n));
 if(head){crown.position.set(0,.34,0);attachTo(head,crown);}
 else{crown.position.set(0,root.userData.height*.98,0);root.add(crown);}
}
function attachHelmet(root){
 const helm=spawn('props/Helmet1.glb',{height:.62,tint:0x6e675c});
 if(!helm)return;
 const head=bone(root,n=>n==='Head')||bone(root,n=>/head/i.test(n));
 if(head){helm.position.set(0,.06,.02);attachTo(head,helm);}
 else{helm.position.set(0,root.userData.height*.86,0);root.add(helm);}
}
function attachCloak(root,color){
 const cloak=new THREE.Mesh(new THREE.ConeGeometry(.78,1.7,8,1,true),new THREE.MeshStandardMaterial({color,roughness:.9,metalness:.02,side:THREE.DoubleSide,emissive:color,emissiveIntensity:.12}));
 cloak.castShadow=true;
 cloak.rotation.x=.28;
 const unit=1/Math.max(root.scale.x,.0001);
 cloak.scale.setScalar(unit);
 cloak.position.set(0,root.userData.height*.48*unit,-.34*unit);
 root.add(cloak);
}
function paintArmor(root,hex){
 root.traverse(obj=>{
  if(!obj.isMesh||!obj.material)return;
  const mats=Array.isArray(obj.material)?obj.material:[obj.material];
  for(const mat of mats){
   if(mat?.name==='Armor'&&mat.color)mat.color.set(hex);
   if(mat?.name==='Skin'&&mat.color)mat.color.set(0x5c4636);
  }
 });
}

function makeActor(key,spec){
 const root=spawn(spec.file,{height:spec.height,tint:spec.tint,opacity:spec.opacity??1,emissive:spec.emissive,skinned:true});
 if(!root)return null;
 if(spec.armor)paintArmor(root,spec.armor);
 if(spec.prop)attachProp(root,spec.prop,spec.prop.includes('Bow')?.7:spec.prop.includes('Helmet')?.28:spec.prop.includes('Book')?.22:spec.prop.includes('big')?1.35:.85);
 if(spec.helmet)attachHelmet(root);
 if(spec.cloak)attachCloak(root,spec.cloak);
 if(spec.crown)attachCrown(root);
 const mixer=new THREE.AnimationMixer(root);
 const clips=root.userData.clips||[];
 const rec={root,mixer,clips,action:'',spec,flash:0};
 actors.set(key,rec);
 state.actors.add(root);
 return rec;
}

function play(rec,name,names,{loop=true,fade=.18,timeScale=1}={}){
 if(rec.action===name)return;
 const clip=findClip(rec.clips,names);if(!clip)return;
 const next=rec.mixer.clipAction(clip);
 next.reset();next.setLoop(loop?THREE.LoopRepeat:THREE.LoopOnce,loop?Infinity:1);next.clampWhenFinished=!loop;
 next.timeScale=timeScale;next.fadeIn(fade).play();
 if(rec.current)rec.current.fadeOut(fade);
 rec.current=next;rec.action=name;
}

function animateActor(rec,view,u,{hero=false,windup=0,time,quiet}){
 const beast=rec.spec.file.includes('animals')||rec.spec.file.includes('Bat');
 const dead=view.dead||u.dead;
 if(dead)play(rec,'death',['Death','death'],{loop:false,fade:.1});
 else if(time-view.hitAt<.28)play(rec,'hit',['HitReact','Hit','hit'],{loop:false,fade:.08});
 else if(u.dash>0)play(rec,'dodge',['Roll','roll'],{loop:false,fade:.08});
 else if(windup>0)play(rec,'windup',beast?['Attack','Bite']:['SwordSlash','swordAttack','Punch','Attack'],{loop:false,fade:.08,timeScale:.35});
 else if(time-view.attackAt<.38)play(rec,'attack',beast?['Attack','Bite']:['SwordSlash','swordAttack','Run_swordAttack','Attack'],{loop:false,fade:.08});
 else if(time-view.castAt<.55)play(rec,'cast',['Punch','Cast','SwordSlash'],{loop:false,fade:.1});
 else if(view.moving||u.moving)play(rec,'run',beast?['Gallop','Run','Flying','Walk']:['Run','Walk'],{fade:.15});
 else play(rec,'idle',beast?['Idle','Flying']:['Idle','Standing'],{fade:.2});
 rec.mixer.update(quiet&&rec.action==='idle'?0:1/60);
 if(time-view.hitAt<.16)rec.root.traverse(o=>{if(o.isMesh&&o.material?.emissive){o.material.emissive.set(0xff8a48);o.material.emissiveIntensity=.2;}});
 else rec.root.traverse(o=>{if(o.isMesh&&o.material?.emissive&&!rec.spec.emissive)o.material.emissiveIntensity=0;});
}

function syncActors(s,quiet){
 const live=new Set();
 const add=(key,spec,u,view,hero=false)=>{
  live.add(key);
  let rec=actors.get(key);
  if(!rec)rec=makeActor(key,spec);
  if(!rec)return;
  const y=groundHeight(u.x,u.y,s.zone,regionData(s.zone).river);
  rec.root.position.set(toX(u.x),y+(spec.file.includes('Bat')?.7:0),toZ(u.y));
  const face=view.face??u.face??0;
  rec.root.rotation.y=Math.atan2(Math.cos(face),Math.sin(face));
  rec.root.visible=!u.dead||s.time-(view.deathAt??-100)<1.1;
  animateActor(rec,view,u,{hero,windup:u.windup||0,time:s.time,quiet});
 };
 add('ash',CAST.ash,s.player,actorView('ash')||{face:s.player.face,moving:false,hitAt:-100,attackAt:-100,castAt:-100,deathAt:-100,dead:s.mode==='fallen'},true);
 for(const n of people(s))add('npc:'+n.id,CAST[n.id]||CAST.rook,{...n,face:0}, {face:0,moving:false,hitAt:-100,attackAt:-100,castAt:-100,deathAt:-100});
 for(const e of s.enemies){
  const view=actorView(s.zone+e.id)||{face:e.face||0,moving:false,hitAt:-100,attackAt:-100,castAt:-100,deathAt:-100,dead:e.dead};
  add('foe:'+s.zone+e.id,FOE[e.type]||FOE.raider,e,view);
 }
 for(const [key,rec] of actors)if(!live.has(key)){state.actors.remove(rec.root);actors.delete(key);}
}

function clearFx(){while(state.fx.children.length){const o=state.fx.children[0];state.fx.remove(o);o.geometry?.dispose?.();}}

function ring(x,y,r,color,inner=0){
 const geo=inner?new THREE.RingGeometry(inner*M,r*M,48):new THREE.RingGeometry(Math.max(.05,r*M-.08),r*M,48);
 const mat=new THREE.MeshBasicMaterial({color,transparent:true,opacity:.72,side:THREE.DoubleSide,depthWrite:false});
 const mesh=new THREE.Mesh(geo,mat);mesh.rotation.x=-Math.PI/2;
 mesh.position.set(toX(x),groundHeight(x,y,state.zone,regionData(state.zone).river)+.06,toZ(y));
 state.fx.add(mesh);
 const fill=new THREE.Mesh(new THREE.CircleGeometry(r*M,40),new THREE.MeshBasicMaterial({color,transparent:true,opacity:.18,side:THREE.DoubleSide,depthWrite:false}));
 fill.rotation.x=-Math.PI/2;fill.position.copy(mesh.position);fill.position.y-=.01;state.fx.add(fill);
}
function lane(m){
 const len=m.length*M,wide=m.r*2*M;
 const mesh=new THREE.Mesh(new THREE.PlaneGeometry(wide,len),new THREE.MeshBasicMaterial({color:0xff6a40,transparent:true,opacity:.38,side:THREE.DoubleSide,depthWrite:false}));
 mesh.rotation.x=-Math.PI/2;mesh.rotation.z=-m.angle;
 const mx=m.x+Math.cos(m.angle)*m.length/2,my=m.y+Math.sin(m.angle)*m.length/2;
 mesh.position.set(toX(mx),groundHeight(mx,my,state.zone,regionData(state.zone).river)+.06,toZ(my));
 state.fx.add(mesh);
}
function beam(f,color,wide=.08){
 const a=new THREE.Vector3(toX(f.x),1.15,toZ(f.y)),b=new THREE.Vector3(toX(f.tx),1.05,toZ(f.ty));
 const dir=b.clone().sub(a),len=Math.max(.2,dir.length());
 const fade=f.life/f.total;
 const mesh=new THREE.Mesh(new THREE.CylinderGeometry(wide*.7,wide*1.15,len,10),new THREE.MeshBasicMaterial({color,transparent:true,opacity:.78*fade,depthWrite:false}));
 mesh.position.copy(a).add(b).multiplyScalar(.5);
 mesh.quaternion.setFromUnitVectors(new THREE.Vector3(0,1,0),dir.clone().normalize());
 state.fx.add(mesh);
 const core=new THREE.Mesh(new THREE.CylinderGeometry(wide*.22,wide*.34,len,8),new THREE.MeshBasicMaterial({color:0xffe0a0,transparent:true,opacity:.82*fade,depthWrite:false}));
 core.position.copy(mesh.position);core.quaternion.copy(mesh.quaternion);state.fx.add(core);
 const flame=new THREE.Mesh(new THREE.SphereGeometry(wide*1.8,10,8),new THREE.MeshBasicMaterial({color:0xffb050,transparent:true,opacity:.55*fade,depthWrite:false}));
 flame.position.copy(b);state.fx.add(flame);
}
function slashArc(f,color,radius=.75,tube=.05){
 const mesh=new THREE.Mesh(new THREE.TorusGeometry(radius,tube,6,20,Math.PI*1.15),new THREE.MeshBasicMaterial({color,transparent:true,opacity:f.life/f.total}));
 mesh.position.set(toX(f.x),1.05,toZ(f.y));
 mesh.rotation.set(Math.PI/2.4,0,-f.angle);
 state.fx.add(mesh);
}
function burst(x,y,color,scale,life){
 const mesh=new THREE.Mesh(new THREE.SphereGeometry(scale,12,10),new THREE.MeshBasicMaterial({color,transparent:true,opacity:.35*life,depthWrite:false}));
 mesh.position.set(toX(x),1.1,toZ(y));state.fx.add(mesh);
}
function drawFx(s){
 clearFx();
 for(const e of s.enemies)if(!e.dead&&e.mark){if(e.mark.shape==='lane')lane(e.mark);else ring(e.mark.x,e.mark.y,e.mark.r,0xff7048,e.mark.shape==='ring'?e.mark.inner:0);}
 if(s.target){const e=s.enemies.find(e=>e.id===s.target&&!e.dead);if(e)ring(e.x,e.y,FOES[e.type].kind==='boss'?42:28,0xf0d080);}
 if(s.path.length){const p=s.path.at(-1);ring(p.x,p.y,16,0xf4dba1);}
 const goal=trackedObjective(s,'story').target;
 if(goal)ring(goal.x,goal.y,28,0xf3d48a);
 for(const f of s.effects){
  const fade=f.life/f.total;
  if(f.kind==='beam'){
   const chain=f.ability==='chainbrand';
   beam(f,chain?0xff6a28:0xff7a32,chain?.22:.16);
   if(chain){beam({...f,tx:f.tx+16,ty:f.ty-10},0xff8a40,.08);burst(f.x,f.y,0xff8a30,.42,fade);}
   burst(f.tx,f.ty,chain?0xff7a30:0xff8a40,chain?.55:.38,fade);
   burst(f.x,f.y,0xffc070,.28,fade);
  }else if(f.kind==='slash'){
   if(f.ability==='riposte'){slashArc(f,0xd8f4ff,1.15,.08);slashArc({...f,angle:f.angle+.45},0xffe7a2,.78,.04);burst(f.tx||f.x,f.ty||f.y,0xd8f4ff,.45,fade);}
   else if(f.ability==='guardbreak'){slashArc(f,0xfff4d0,1.25,.1);ring(f.x,f.y,78,0xffe0a0);burst(f.x,f.y,0xfff1c0,.7,fade);}
   else slashArc(f,0xffe7a2);
  }else if(f.kind==='impact'){
   if(f.shape==='lane')lane(f);
   else if(f.ability==='pyre'){ring(f.x,f.y,f.r||200,0xff4a18);ring(f.x,f.y,(f.r||200)*.55,0xffb060);burst(f.x,f.y,0xff6a20,1.8*fade+.5,fade);burst(f.x+18,f.y-12,0xffc070,.7,fade);}
   else if(f.ability==='nova'){ring(f.x,f.y,f.r||220,0xffb040);ring(f.x,f.y,(f.r||220)*.62,0xffe0a0);burst(f.x,f.y,0xffd080,1.1,fade);}
   else ring(f.x,f.y,f.r||40,0xffbf7b,f.inner||0);
  }else if(f.text==='NAMEWARD'||f.text==='ASHEN WARD'||f.text==='WARD'){
   const dome=new THREE.Mesh(new THREE.SphereGeometry(f.text==='ASHEN WARD'?1.55:1.2,18,14),new THREE.MeshBasicMaterial({color:f.text==='NAMEWARD'?0xb9e0f5:0xe8d2a0,transparent:true,opacity:.34,depthWrite:false}));
   dome.position.set(toX(s.player.x),1.15,toZ(s.player.y));state.fx.add(dome);
   ring(s.player.x,s.player.y,f.text==='ASHEN WARD'?56:40,f.text==='NAMEWARD'?0xb9e0f5:0xe8d2a0);
  }
 }
 if(s.player.shield>0||s.player.ward>0){
  const dome=new THREE.Mesh(new THREE.SphereGeometry(1.2,16,12),new THREE.MeshBasicMaterial({color:s.player.shield>0?0xb6e8f4:0xe8d8b0,transparent:true,opacity:.18,depthWrite:false}));
  dome.position.set(toX(s.player.x),1.15,toZ(s.player.y));state.fx.add(dome);
 }
}

function setFade(obj,hide){
 if(obj.userData.faded===hide)return;
 obj.userData.faded=hide;
 obj.traverse(m=>{if(m.isMesh&&m.material){const mats=Array.isArray(m.material)?m.material:[m.material];for(const mat of mats){mat.transparent=hide||mat.userData.baseOpacity<1;mat.opacity=hide?.12:(mat.userData.baseOpacity??1);mat.depthWrite=!hide&&(mat.userData.baseOpacity??1)>.85;}}});
}
function fadeOccluders(s){
 const origin=state.camera.position;
 const river=regionData(s.zone).river;
 const targets=[new THREE.Vector3(toX(s.player.x),groundHeight(s.player.x,s.player.y,s.zone,river)+1.25,toZ(s.player.y))];
 const foe=s.enemies.find(e=>e.id===s.target&&!e.dead);
 if(foe)targets.push(new THREE.Vector3(toX(foe.x),groundHeight(foe.x,foe.y,s.zone,river)+(FOES[foe.type]?.kind==='boss'?2.2:1.15),toZ(foe.y)));
 const candidates=[];
 for(const obj of state.props.children){
  const box=obj.userData.box;
  const near=box?box.distanceToPoint(origin)<6.2:Math.hypot(obj.position.x-origin.x,obj.position.z-origin.z)<5.4;
  obj.visible=!near;
  if(!near&&obj.userData.occlude)candidates.push(obj);
 }
 const faded=new Set();
 const sphere=new THREE.Sphere(),closest=new THREE.Vector3(),line=new THREE.Line3();
 for(const target of targets){
  const dir=target.clone().sub(origin),len=dir.length();
  if(len<.4||!candidates.length)continue;
  const ray=new THREE.Raycaster(origin,dir.clone().normalize(),.2,len-.35);
  for(const hit of ray.intersectObjects(candidates,true)){
   let o=hit.object;while(o.parent&&o.parent!==state.props)o=o.parent;
   faded.add(o);
  }
  line.set(origin,target);
  for(const obj of candidates){
   if(faded.has(obj)||!obj.userData.box)continue;
   obj.userData.box.getBoundingSphere(sphere);
   line.closestPointToPoint(sphere.center,true,closest);
   const along=closest.distanceTo(origin);
   if(along>1.1&&along<len-.3&&closest.distanceTo(sphere.center)<sphere.radius*.9)faded.add(obj);
  }
 }
 for(const obj of state.props.children){
  const blocked=faded.has(obj);
  setFade(obj,blocked);
  if(blocked)obj.visible=false;
 }
 const ash=actors.get('ash');
 if(ash)ash.root.traverse(m=>{if(m.isMesh)m.renderOrder=faded.size?2:0;});
}

function resize(w,h){
 const dpr=state.renderer.getPixelRatio();
 if(state.viewW===w&&state.viewH===h&&state.viewDpr===dpr)return;
 state.viewW=w;state.viewH=h;state.viewDpr=dpr;
 state.renderer.setSize(w,h,false);
 state.composer.setSize(w,h);
 state.bloom.setSize(w,h);
 state.labels.width=Math.round(w*dpr);state.labels.height=Math.round(h*dpr);
 state.labels.style.width=w+'px';state.labels.style.height=h+'px';
}

function label(c,text,x,y,color='#eee5c7',size=13){
 if(!text)return;c.font=`600 ${size}px Georgia, serif`;c.textAlign='center';
 const w=c.measureText(text).width;c.fillStyle='#120e0cd9';c.fillRect(x-w/2-6,y-size,w+12,size+6);
 c.fillStyle=color;c.fillText(text,x,y);
}
function drawLabels(s,ui,w,h){
 const c=state.labels.getContext('2d'),dpr=state.labels.width/w;
 c.setTransform(dpr,0,0,dpr,0,0);c.clearRect(0,0,w,h);
 const plates=[];
 const project=(x,y,lift=2)=>projectWorld(s.player,x,y,w,h,lift);
 for(const n of people(s)){const p=project(n.x,n.y,2.15);plates.push({text:n.name,x:p.x,y:p.y,color:'#f0e2bd'});const mark=questMark(s,n.id);if(mark)plates.push({text:mark,x:p.x,y:p.y-20,color:'#ffd879',size:20});}
 for(const e of s.enemies.filter(e=>!e.dead&&(dist(e,s.player)<350||s.target===e.id))){const p=project(e.x,e.y,FOES[e.type].kind==='boss'?3.1:2.2);plates.push({text:FOES[e.type].name,x:p.x,y:p.y,color:'#f0c9b0',size:12,bar:e});}
 const ash=project(s.player.x,s.player.y,2.3);plates.push({text:'Ash',x:ash.x,y:ash.y,color:'#ffe6a4'});
 const goal=trackedObjective(s,ui.quest).target;
 if(ui.track&&goal){const p=project(goal.x,goal.y,2.6);c.save();c.translate(p.x,p.y-18);c.rotate(Math.PI/4);c.fillStyle='#f3d48a';c.fillRect(-8,-8,16,16);c.restore();plates.push({text:trackedObjective(s,ui.quest).title,x:p.x,y:p.y-36,color:'#ffe6a4'});}
 for(const plate of plates){label(c,plate.text,plate.x,plate.y,plate.color,plate.size||13);if(plate.bar){const max=plate.bar.maxHp||FOES[plate.bar.type].hp;c.fillStyle='#182431';c.fillRect(plate.x-26,plate.y+6,52,5);c.fillStyle='#d48368';c.fillRect(plate.x-26,plate.y+6,52*Math.max(0,plate.bar.hp)/max,5);}}
 for(const f of s.effects)if(f.text){const p=project(f.x,f.y,1.6);c.globalAlpha=f.life/f.total;label(c,f.text,p.x,p.y-(1-f.life/f.total)*28,f.color,15);c.globalAlpha=1;}
}

export function drawGL(canvas,s,ui){
 const g=ensure(canvas);
 const rect=canvas.getBoundingClientRect(),w=rect.width,h=rect.height;
 if(!w||!h)return cameraFor(s.player,w||1,h||1);
 resize(w,h);
 observeWorld(s);
 if(!g.ready){
  g.renderer.setClearColor(0x12161a);g.renderer.clear();
  const view=actorView('ash');
  setAnimationStatus({action:view?.moving?'walk':'idle',frame:reduced()?0:Math.floor(s.time*10)%6,reducedMotion:reduced(),renderer:'webgl'});
  return cameraFor(s.player,w,h);
 }
 setViewZone(s.zone);
 if(g.zone!==s.zone)rebuild(s.zone);
 const modal=!!(ui?.screen||s.dialogue||s.mode==='fallen');
 const modalKey=`${s.zone}:${s.dialogue||''}:${ui?.screen||''}:${Math.round(s.player.x)}:${Math.round(s.player.y)}:${Math.round(w)}x${Math.round(h)}`;
 if(modal&&g.modalKey===modalKey){
  return {...cameraFor(s.player,w,h),mode:'3d'};
 }
 g.modalKey=modal?modalKey:null;
 const quiet=reduced();
 const now=performance.now(),dt=Math.min(.05,(now-lastTime)/1000||.016);lastTime=now;
 if(lastHp!=null&&s.player.hp<lastHp)shake=.28;
 lastHp=s.player.hp;shake=Math.max(0,shake-dt*1.6);
 const j=quiet?0:shake*(Math.random()-.5);
 placeCamera(g.camera,s.player,w,h,j);
 g.sun.target.position.set(toX(s.player.x),0,toZ(s.player.y));
 g.sun.position.set(toX(s.player.x)-16,24,toZ(s.player.y)+10);
 const camp=regionData(s.zone).camp;
 g.hearth.position.set(toX(camp.x),1.4,toZ(camp.y));
 g.fill.position.set(toX(s.player.x),2.2,toZ(s.player.y));
 if(g.water&&!quiet)g.water.position.y=-.42+Math.sin(s.time*1.4)*.03;
 if(g.embers){g.embers.position.set(toX(s.player.x),0,toZ(s.player.y));if(!quiet){const p=g.embers.geometry.attributes.position;for(let i=0;i<p.count;i++){p.array[i*3+1]+=dt*(.4+(i%5)*.08);if(p.array[i*3+1]>5)p.array[i*3+1]=0;}p.needsUpdate=true;}}
 syncActors(s,quiet);
 drawFx(s);
 fadeOccluders(s);
 if(g.bloom.enabled)g.composer.render();else g.renderer.render(g.scene,g.camera);
 if(ui?.screen==='entry'){const c=state.labels.getContext('2d');c.clearRect(0,0,state.labels.width,state.labels.height);}
 else drawLabels(s,ui,w,h);
 const view=actorView('ash');
 setAnimationStatus({asset:'knight',action:view?.dead?'death':s.player.dash>0?'dodge':view?.moving?'walk':'idle',frame:quiet?0:Math.floor((view?.moving?s.time*10:s.time*5))%6,direction:Math.cos(view?.face||0)<0?'left':'right',reducedMotion:quiet,renderer:'webgl',quality:g.quality});
 return {...cameraFor(s.player,w,h),mode:'3d'};
}

export function screenToWorldGL(canvas,clientX,clientY,player){
 const rect=canvas.getBoundingClientRect();
 if(state?.zone)setViewZone(state.zone);
 return unprojectScreen(player,clientX-rect.left,clientY-rect.top,rect.width,rect.height);
}
export function worldToScreenGL(canvas,player,x,y){
 const rect=canvas.getBoundingClientRect();
 if(state?.zone)setViewZone(state.zone);
 return projectWorld(player,x,y,rect.width,rect.height,.4);
}
export const glStatus=()=>({...modelStatus(),renderer:state?'webgl':'none',quality:state?.quality||getQuality()});
