import * as THREE from 'three';
import {WORLD} from '../data.js';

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
const ground=new THREE.Plane(new THREE.Vector3(0,1,0),0);
const hit=new THREE.Vector3();

export function groundHeight(x,y,zone='march',river=null){
 let h=.18*Math.sin(x*.011)*Math.cos(y*.013)+.1*Math.sin(x*.027+y*.019);
 if(zone==='forge')h+=.16*Math.sin(x*.02)+.08;
 if(zone==='fen')h*=.35;
 if(zone==='citadel')h=.08+.06*Math.sin(x*.015);
 if(river&&x>river.x&&x<river.x+river.w){
  const bridge=river.bridges.some(([y0,hh])=>y>y0&&y<y0+hh);
  h=bridge?.16:h-.9;
 }
 return h;
}

export function placeCamera(camera,player,w,h,shake=0){
 const px=toX(player.x),pz=toZ(player.y);
 look.set(px,1.15,pz);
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
 ndc.set(toX(x),lift,toZ(y)).project(cam);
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
 if(!ray.ray.intersectPlane(ground,hit))return {x:player.x,y:player.y};
 return {x:fromX(hit.x),y:fromZ(hit.z)};
}

export function inWorld(p){return p.x>=0&&p.y>=0&&p.x<=WORLD.width&&p.y<=WORLD.height;}
