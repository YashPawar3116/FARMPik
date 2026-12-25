import assert from 'node:assert/strict';
import {isLotIntent} from '../app/assistant-intent.js';
for (const text of ['create a lot','new lot','I want to sell 50 quintals of onions','sell 20 kg onions','मला ५० क्विंटल कांदा विकायचा आहे','लॉट तयार करा']) assert.equal(isLotIntent(text),true,text);
for (const text of ['where should I sell onions','When should I sell my crop','How to sell wheat','How does rainfall affect onions?','कांदा कुठे विकावा','कांद्याचा भाव किती','How can I store onions?']) assert.equal(isLotIntent(text),false,text);
console.log('13 assistant intent checks passed');
