import test from 'node:test';
import assert from 'node:assert/strict';
import {createGame,save,load,validSave,SAVE_KEY} from './state.js';
import {tutorialPrompt,markTutorial,migrateTutorial,TUTORIAL_IDS} from './tutorial.js';
import {objective} from './story.js';

const storage=()=>{const m=new Map();return {getItem:k=>m.get(k)??null,setItem:(k,v)=>m.set(k,v)};};

test('new journeys start with an opening tutorial and a concrete tracked objective',()=>{
 const s=createGame();
 assert.deepEqual(s.tutorial.seen,[]);
 assert.equal(tutorialPrompt(s).id,'move');
 assert.match(objective(s).text,/Rook/);
 assert.ok(objective(s).title);
 assert.ok(validSave(s));
});

test('dismissed tutorial prompts stay dismissed after reload',()=>{
 const mem=storage(),s=createGame();
 markTutorial(s,'move');
 assert.equal(tutorialPrompt(s).id,'talk');
 assert.ok(save(mem,s));
 const loaded=load(mem);
 assert.ok(loaded.tutorial.seen.includes('move'));
 assert.equal(tutorialPrompt(loaded).id,'talk');
});

test('old saves without tutorial data migrate without losing progress',()=>{
 const mem=storage(),s=createGame();
 s.quests.metRook=true;s.player.coins=12;delete s.tutorial;
 assert.ok(validSave(s));
 save(mem,s);
 const loaded=load(mem);
 assert.equal(loaded.player.coins,12);
 assert.ok(loaded.quests.metRook);
 assert.deepEqual(loaded.tutorial.seen,TUTORIAL_IDS);
});

test('fresh old saves at camp still receive the opening tutorial',()=>{
 const s=createGame();delete s.tutorial;migrateTutorial(s);
 assert.deepEqual(s.tutorial.seen,[]);
 assert.equal(tutorialPrompt(s).id,'move');
});

test('invalid tutorial payloads are rejected',()=>{
 const s=createGame();s.tutorial={seen:['not-a-prompt']};
 assert.equal(validSave(s),false);
 const mem=storage();mem.setItem(SAVE_KEY,JSON.stringify(s));
 assert.equal(load(mem),null);
});
