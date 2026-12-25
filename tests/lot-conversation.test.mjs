import assert from 'node:assert/strict';
import {readFileSync} from 'node:fs';
import vm from 'node:vm';
import {numberFromSpeech} from '../app/numbers.js';

// Exercise the actual production conversation functions, without a microphone or cloud key.
const source=readFileSync(new URL('../app/app.js',import.meta.url),'utf8');
const logic=source.slice(source.indexOf('const norm=s=>'),source.indexOf('async function handleChat('));
const calls=[],messages=[],transitions=[];
const chatActions={innerHTML:''};
const context=vm.createContext({
  numberFromSpeech,lang:'mr',cropList:[{key:'onion',en:'Onion',mr:'कांदा'}],
  session:{user:{role:'farmer',district:'',village:'',taluka:''}},flow:null,
  requireLogin:()=>true,L:(a,b)=>b,respond:t=>messages.push(t),
  btn:()=>'',cropName:()=> 'कांदा',rupee:n=>'₹'+n,$:()=>chatActions,
  go:k=>transitions.push(k),
  api:async(path,method,body)=>{calls.push({path,method,body});return {id:'lot-123'}},
});
vm.runInContext(logic,context);
await vm.runInContext(`startLot('लॉट तयार करा');`,context);
for(const t of ['कांदा','50 क्विंटल','1500','नाशिक','दरेगाव','आज','उद्या','1','2','नाही','होय','नाही']) {
  context._input=t; await vm.runInContext('continueLot(_input)',context);
}
assert.equal(calls.length,0,'No create action before farmer confirmation');
await vm.runInContext("continueLot('निश्चित करा')",context);
assert.equal(calls.length,1);
assert.equal(calls[0].path,'/api/lots');
assert.equal(calls[0].body.crop,'onion');
assert.equal(calls[0].body.quantity,50);
assert.equal(calls[0].body.unit,'quintal');
assert.equal(calls[0].body.district,'नाशिक');
assert.equal(calls[0].body.village,'दरेगाव');
await vm.runInContext("continueLot('प्रकाशित करा')",context);
assert.equal(calls.length,2);
assert.equal(calls[1].path,'/api/lots/lot-123/publish');
assert.match(messages.at(-1),/प्रकाशित झाला/);
assert.equal(transitions.at(-1),'lots');
assert.equal(context.flow,null);
console.log('Marathi lot dialogue: data collection, draft confirmation and explicit voice publication passed');
