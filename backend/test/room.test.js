import {test} from 'node:test';
import assert from 'node:assert/strict';
import {validateRoom,validCode,newCode,hashToken} from '../src/room.js';
test('room capacity and name validation',()=>{
  for(const n of [2,3,4]) assert.equal(validateRoom(n,'Guest'),true);
  for(const n of [0,1,5,2.5,'2']) assert.equal(validateRoom(n,'Guest'),false);
  assert.equal(validateRoom(2,' '),false);
});
test('codes and token hashes',async()=>{
  for(let i=0;i<100;i++) assert.ok(validCode(newCode()));
  assert.equal(validCode('123'),false);
  assert.equal((await hashToken('secret')).length,64);
  assert.notEqual(await hashToken('secret'),await hashToken('other'));
});
