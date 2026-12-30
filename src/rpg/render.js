import {cameraFor as camera3d,projectWorld,unprojectScreen} from './gl/coords.js';
import {drawGL,webglAvailable,glStatus,worldToScreenGL,screenToWorldGL} from './gl/renderer.js';
import {drawFallback,fallbackCamera,fallbackScreen,fallbackWorld} from './fallback.js';

let mode=null;
function pick(canvas){
 if(mode)return mode;
 mode=webglAvailable(canvas)?'3d':'2d';
 return mode;
}
export function cameraFor(player,w,h){return camera3d(player,w,h);}
export function draw(canvas,s,ui){
 try{
  if(pick(canvas)==='3d')return drawGL(canvas,s,ui);
 }catch(err){
  console.error(err);
  if(!webglAvailable(canvas))mode='2d';
  else return cameraFor(s.player,canvas.clientWidth||1,canvas.clientHeight||1);
 }
 return drawFallback(canvas,s,ui);
}
export function screenToWorld(canvas,clientX,clientY,player,view){
 if(mode==='2d'){const rect=canvas.getBoundingClientRect();return fallbackWorld(view,clientX-rect.left,clientY-rect.top);}
 return screenToWorldGL(canvas,clientX,clientY,player);
}
export function worldToScreen(canvas,player,x,y,view){
 if(mode==='2d')return fallbackScreen(view,x,y);
 return worldToScreenGL(canvas,player,x,y);
}
export function rendererStatus(){return mode==='2d'?{renderer:'fallback'}:glStatus();}
export {projectWorld,unprojectScreen};
