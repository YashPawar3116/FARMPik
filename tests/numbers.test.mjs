import assert from 'node:assert/strict';
import {numberFromSpeech} from '../app/numbers.js';
assert.equal(numberFromSpeech('५० क्विंटल'),50);
assert.equal(numberFromSpeech('पन्नास क्विंटल'),50);
assert.equal(numberFromSpeech('दोन हजार पाचशे रुपये'),2500);
assert.equal(numberFromSpeech('two thousand five hundred'),2500);
assert.equal(numberFromSpeech('50.5 quintals'),50.5);
assert.equal(numberFromSpeech('nothing'),null);
console.log('6 spoken-number checks passed');
