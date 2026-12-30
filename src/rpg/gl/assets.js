import * as THREE from 'three';
import {GLTFLoader} from 'three/addons/loaders/GLTFLoader.js';
import {clone as cloneSkinned} from 'three/addons/utils/SkeletonUtils.js';

export const MODEL_FILES=[
 'chars/Knight.glb','chars/animatedmen__Male_Casual.glb','chars/animatedmen__Male_LongSleeve.glb','chars/animatedmen__Male_Shirt.glb','chars/animatedmen__Male_Suit.glb',
 'chars/animatedwomen__Female_Casual.glb','chars/animatedwomen__Female_Dress.glb','chars/animatedwomen__Female_Alternative.glb','chars/animatedwomen__Female_TankTop.glb',
 'chars/animatedmonster__Skeleton.glb','chars/animatedmonster__Bat.glb','chars/animatedzombie__Zombie.glb',
 'animals/Wolf.glb','animals/Fox.glb',
 'nature/PineTree_1.glb','nature/PineTree_3.glb','nature/CommonTree_1.glb','nature/CommonTree_2.glb','nature/CommonTree_Dead_1.glb',
 'nature/Willow_1.glb','nature/Willow_2.glb','nature/Willow_Dead_2.glb','nature/Rock_1.glb','nature/Rock_4.glb','nature/Rock_Moss_2.glb',
 'nature/Bush_1.glb','nature/Grass.glb','nature/TreeStump.glb','nature/WoodLog.glb',
 'village/House_1.glb','village/House_2.glb','village/House_3.glb','village/House_4.glb','village/Inn.glb','village/Blacksmith.glb','village/Stable.glb',
 'village/Well.glb','village/Barrel.glb','village/Crate.glb','village/Cart.glb','village/Bonfire_Lit.glb','village/Fence.glb','village/Bell_Tower.glb','village/MarketStand_1.glb',
 'props/Sword.glb','props/Sword_big.glb','props/Helmet1.glb','props/Tent.glb','props/Bonfire_Fire.glb','props/Torch.glb','props/WoodenTorch_Fire.glb',
 'props/Chest_Closed.glb','props/Bow_Wooden.glb','props/Crown.glb','props/Column.glb','props/DungeonTorch.glb','props/Book.glb'
];

const loader=new GLTFLoader();
const cache=new Map();
const failed=[];
let loaded=0,started=false,ready=false,pending=null;

export const modelStatus=()=>({ready,loaded,total:MODEL_FILES.length,failed:[...failed]});

function url(file){return new URL(`./art/models/${file}`,document.baseURI).href;}

export function loadModels(){
 if(pending)return pending;
 started=true;
 pending=(async()=>{
  for(let i=0;i<MODEL_FILES.length;i+=3){
   await Promise.all(MODEL_FILES.slice(i,i+3).map(file=>new Promise(resolve=>{
    loader.load(url(file),gltf=>{cache.set(file,gltf);loaded++;resolve();},undefined,()=>{failed.push(file);resolve();});
   })));
   await new Promise(resolve=>setTimeout(resolve,0));
  }
  ready=failed.length===0&&loaded===MODEL_FILES.length;
  return modelStatus();
 })();
 return pending;
}

export function hasModel(file){return cache.has(file);}

function bounds(root){
 root.updateMatrixWorld(true);
 const box=new THREE.Box3();
 root.traverse(obj=>{
  if(!obj.isMesh||!obj.geometry)return;
  if(!obj.geometry.boundingBox)obj.geometry.computeBoundingBox();
  const b=obj.geometry.boundingBox.clone().applyMatrix4(obj.matrixWorld);
  box.union(b);
 });
 if(box.isEmpty())box.setFromObject(root);
 return box;
}
function fit(root,height){
 const box=bounds(root);
 const size=box.getSize(new THREE.Vector3());
 const span=Math.max(size.x,size.y,size.z);
 const h=Math.max(size.y>span*.2?size.y:span,.001);
 root.scale.multiplyScalar(height/h);
 const grounded=bounds(root);
 root.position.y-=grounded.min.y;
 root.userData.height=height;
 return root;
}

function paint(root,{tint,opacity=1,emissive}={}){
 root.traverse(obj=>{
  if(!obj.isMesh)return;
  obj.castShadow=true;obj.receiveShadow=true;
  const mats=Array.isArray(obj.material)?obj.material:[obj.material];
  const next=mats.map(mat=>{
   const m=mat.clone();
   if(tint&&m.color)m.color.multiply(new THREE.Color(tint));
   if(emissive&&m.emissive){m.emissive=new THREE.Color(emissive);m.emissiveIntensity=.35;}
   if(opacity<1){m.transparent=true;m.opacity=opacity;m.depthWrite=opacity>.85;}
   m.userData.baseOpacity=m.opacity??1;
   return m;
  });
  obj.material=Array.isArray(obj.material)?next:next[0];
 });
}

export function spawn(file,{height=1.7,tint,opacity=1,emissive,skinned=false}={}){
 const src=cache.get(file);
 if(!src)return null;
 const root=skinned?cloneSkinned(src.scene):src.scene.clone(true);
 fit(root,height);
 paint(root,{tint,opacity,emissive});
 root.userData.file=file;
 root.userData.clips=src.animations||[];
 return root;
}

export function findClip(clips,names){
 const lower=clips.map(c=>({c,n:c.name.toLowerCase()}));
 for(const name of names){
  const hit=lower.find(x=>x.n.includes(name.toLowerCase()));
  if(hit)return hit.c;
 }
 return clips[0]||null;
}

export function bone(root,test){
 let found=null;
 root.traverse(obj=>{if(!found&&(obj.isBone||obj.type==='Bone')&&test(obj.name))found=obj;});
 return found;
}
