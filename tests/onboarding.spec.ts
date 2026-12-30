import {test,expect} from '@playwright/test';
import {game,ui,advance,speak,mapWalk} from './fixtures/rpg.js';

const url='http://localhost:4173/';

test('new player path: start screen, how to play, new game, tracked objective, first tutorial',async({page},info)=>{
 await page.setViewportSize({width:1440,height:900});
 const errors:string[]=[];page.on('pageerror',e=>errors.push(e.message));
 await page.goto(url);
 await expect(page.getByRole('heading',{name:'Cinderborn'})).toBeVisible();
 await expect(page.locator('#panel [data-ui="new"]')).toHaveText('New Game');
 await expect(page.locator('#panel [data-ui="help"]')).toHaveText('How to Play');
 await expect(page.locator('[data-ui="continue"]')).toHaveCount(0);
 await expect(page.locator('#panel')).toContainText('You are Ash');
 await page.screenshot({path:info.outputPath('start-screen.png')});

 await page.locator('#panel [data-ui="help"]').click();
 await expect(page.locator('#panel')).toContainText('HOW TO PLAY');
 await expect(page.locator('#panel')).toContainText('WASD');
 await expect(page.locator('#panel')).toContainText('Veilstep');
 await page.screenshot({path:info.outputPath('how-to-play.png')});
 await ui(page,'help-back');
 await expect(page.locator('#panel [data-ui="new"]')).toBeVisible();
 await expect(page.locator('[data-ui="continue"]')).toHaveCount(0);

 await page.locator('#panel [data-ui="new"]').click();
 await expect(page.locator('#quest-title')).toHaveText('A borrowed name');
 await expect(page.locator('#quest-text')).toContainText('Rook');
 await expect(page.locator('#tutorial')).toBeVisible();
 await expect(page.locator('#tutorial')).toContainText('Walk the camp');
 await page.screenshot({path:info.outputPath('first-objective-and-tutorial.png')});
 expect((await game(page)).objective.title).toBe('A borrowed name');
 expect((await game(page)).screen).toBeNull();

 await page.keyboard.press('KeyH');
 await expect(page.locator('#panel')).toContainText('HOW TO PLAY');
 await page.keyboard.press('Escape');
 await expect(page.locator('#overlay')).toBeHidden();

 await page.locator('#tutorial button').click();
 await expect(page.locator('#tutorial')).toContainText('Speak with the camp');
 await page.locator('#tutorial button').click();
 await expect(page.locator('#tutorial')).toBeHidden();
 await page.reload();
 await expect(page.locator('[data-ui="continue"]')).toBeVisible();
 await expect(page.locator('[data-ui="new"]')).toHaveCount(0);
 await ui(page,'continue');
 expect((await game(page)).tutorial.seen).toContain('move');
 expect(errors).toEqual([]);
});

test('legacy mode entries explain where the player is and how to return',async({page})=>{
 await page.goto('http://localhost:4173/trial.html');
 await expect(page.locator('#modal-heading')).toContainText('Causeway');
 await expect(page.locator('#modal-content').getByRole('link',{name:'Return to Cinderborn'})).toBeVisible();
 await page.locator('#modal-content [data-action="help"]').click();
 await expect(page.getByRole('dialog')).toContainText('Read. Decide. Act.');
 await page.keyboard.press('Escape');
 await expect(page.getByRole('button',{name:/Enter the causeway|Continue your trial/})).toBeVisible();

 await page.goto('http://localhost:4173/conclave.html');
 await expect(page.locator('#title')).toContainText('original turn-based Conclave campaign');
 await expect(page.locator('#title').getByRole('link',{name:'Return to Cinderborn'})).toBeVisible();
});

test('first minutes keep a next objective after talking to Rook',async({page},info)=>{
 await page.goto(url);await ui(page,'new');
 await page.keyboard.down('ArrowUp');await advance(page,400);await page.keyboard.up('ArrowUp');
 await expect(page.locator('#quest-title')).not.toHaveText('');
 await page.screenshot({path:info.outputPath('opening-guidance.png')});
});

test('the first road fight pauses for a combat lesson before a strike lands',async({page})=>{
 await page.goto(url);await ui(page,'new');await speak(page,'rook','begin');
 await mapWalk(page,{x:700,y:840});
 for(let i=0;i<80;i++){await advance(page,120);if((await game(page)).screen==='lesson')break;}
 await expect(page.locator('#panel')).toContainText('THE ROAD BITES');
 await expect(page.locator('#panel')).toContainText('Veilstep');
 const before=await game(page);
 expect(before.player.hp).toBe(before.player.maxHp);
 expect(before.enemies.some(e=>e.mark)).toBe(false);
 await ui(page,'lesson-done');
 await expect(page.locator('#overlay')).toBeHidden();
 expect((await game(page)).tutorial.seen).toContain('lesson');
});
