import * as THREE from 'three';
import {WORLD} from '../data.js';
import {regionData} from '../regions.js';

// Gameplay stays in world pixels. The diorama maps those pixels onto meters.
export const M=0.042;
export const toX=x=>x*M;
export const toZ=y=>y*M;
export const fromX=x=>x/M;
export const fromZ=z=>z/M;

const cam=new THREE.PerspectiveCamera(40,1,.1,220);
const look=new THREE.Vector3();
const ndc=new THREE.Vector3();
const ray=new THREE.Raycaster();
const hit=new THREE.Vector3();
let viewZone='march';

export function setViewZone(zone){viewZone=zone||'march';}

function roadNear(x,y,zone){
 const roads=regionData(zone).roads||[];
 let near=0;
 for(const road of roads){
  for(let k=1;k<road.length;k++){
   const a=road[k-1],b=road[k],dx=b[0]-a[0],dy=b[1]-a[1];
   const t=Math.max(0,Math.min(1,((x-a[0])*dx+(y-a[1])*dy)/(dx*dx+dy*dy||1)));
   const d=Math.hypot(x-a[0]-t*dx,y-a[1]-t*dy);
   if(d<62)near=Math.max(near,1-d/62);
  }
 }
 return near;
}

export function groundHeight(x,y,zone=viewZone,river=regionData(zone).river){
 let h=1.45*Math.sin(x*.0054)*Math.cos(y*.0066)+.72*Math.sin(x*.013+y*.01)+.28*Math.sin(x*.028-y*.022);
 if(zone==='forge')h=h*.92+.28*Math.sin(x*.01+y*.007)+.16;
 if(zone==='fen')h=h*.34-.08;
 if(zone==='citadel')h=.2+.46*Math.sin(x*.008)*Math.cos(y*.009)+.14*Math.sin(y*.018);
 h*=1-.7*roadNear(x,y,zone);
 if(river&&x>river.x&&x<river.x+river.w){
  const bridge=river.bridges.some(([y0,hh])=>y>y0&&y<y0+hh);
  h=bridge?.22:Math.min(h,-.15)-.85;
 }
 return h;
}

function groundAt(point){
 return groundHeight(fromX(point.x),fromZ(point.z),viewZone,regionData(viewZone).river);
}

export function placeCamera(camera,player,w,h,shake=0){
 const px=toX(player.x),pz=toZ(player.y);
 const gy=groundHeight(player.x,player.y,viewZone,regionData(viewZone).river);
 look.set(px,gy+1.2,pz);
 const dist=Math.max(11.4,Math.min(14.2,w/108));
 camera.aspect=w/Math.max(1,h);
 camera.fov=36;
 camera.near=.1;
 camera.far=220;
 camera.position.set(look.x-dist*.74+shake,look.y+dist*.58,look.z+dist*.74-shake*.4);
 camera.lookAt(look);
 camera.updateProjectionMatrix();
 camera.updateMatrixWorld();
 return look;
}

export function projectWorld(player,x,y,w,h,lift=.2){
 placeCamera(cam,player,w,h);
 const gy=groundHeight(x,y,viewZone,regionData(viewZone).river);
 ndc.set(toX(x),gy+lift,toZ(y)).project(cam);
 return {x:(ndc.x*.5+.5)*w,y:(-ndc.y*.5+.5)*h};
}

export function cameraFor(player,w,h){
 const p=projectWorld(player,player.x,player.y,w,h,1.1);
 return {cx:player.x,cy:player.y,scale:1,w,h,sx:p.x,sy:p.y,mode:'3d'};
}

export function unprojectScreen(player,sx,sy,w,h){
 placeCamera(cam,player,w,h);
 const nx=sx/w*2-1,ny=-(sy/h*2-1);
 ray.setFromCamera({x:nx,y:ny},cam);
 const origin=ray.ray.origin,dir=ray.ray.direction;
 let prev=0;
 for(let t=.35;t<96;t+=.28){
  hit.copy(origin).addScaledVector(dir,t);
  if(hit.y<=groundAt(hit)){
   let a=prev,b=t;
   for(let i=0;i<8;i++){
    const m=(a+b)/2;
    hit.copy(origin).addScaledVector(dir,m);
    if(hit.y<=groundAt(hit))b=m;else a=m;
   }
   hit.copy(origin).addScaledVector(dir,b);
   return {x:fromX(hit.x),y:fromZ(hit.z)};
  }
  prev=t;
 }
 const plane=new THREE.Plane(new THREE.Vector3(0,1,0),0);
 if(!ray.ray.intersectPlane(plane,hit))return {x:player.x,y:player.y};
 return {x:fromX(hit.x),y:fromZ(hit.z)};
}

export function inWorld(p){return p.x>=0&&p.y>=0&&p.x<=WORLD.width&&p.y<=WORLD.height;}
