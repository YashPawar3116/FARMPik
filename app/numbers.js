const english={zero:0,one:1,two:2,three:3,four:4,five:5,six:6,seven:7,eight:8,nine:9,ten:10,eleven:11,twelve:12,thirteen:13,fourteen:14,fifteen:15,sixteen:16,seventeen:17,eighteen:18,nineteen:19,twenty:20,thirty:30,forty:40,fifty:50,sixty:60,seventy:70,eighty:80,ninety:90};
const marathi={शून्य:0,एक:1,दोन:2,तीन:3,चार:4,पाच:5,सहा:6,सात:7,आठ:8,नऊ:9,दहा:10,अकरा:11,बारा:12,तेरा:13,चौदा:14,पंधरा:15,सोळा:16,सतरा:17,अठरा:18,एकोणीस:19,वीस:20,एकवीस:21,पंचवीस:25,तीस:30,पस्तीस:35,चाळीस:40,पंचेचाळीस:45,पन्नास:50,पंचावन्न:55,साठ:60,पासष्ट:65,सत्तर:70,पंच्याहत्तर:75,ऐंशी:80,नव्वद:90,शंभर:100,दोनशे:200,तीनशे:300,चारशे:400,पाचशे:500,सहाशे:600,सातशे:700,आठशे:800,नऊशे:900};
export function numberFromSpeech(input) {
 const s=String(input).toLowerCase().replace(/[०-९]/g,c=>'०१२३४५६७८९'.indexOf(c)).replaceAll(',','');
 const direct=s.match(/\d+(\.\d+)?/); if(direct)return Number(direct[0]);
 const parts=s.replace(/[-–]/g,' ').split(/\s+/);let total=0,current=0,found=false;
 for(const token of parts){
  const t=token.replace(/^[.,!?;:]+|[.,!?;:]+$/g,'');
  if(Object.hasOwn(english,t)||Object.hasOwn(marathi,t)){current+=english[t]??marathi[t];found=true;continue}
  if(['hundred','शे','शंभर'].includes(t)){current=Math.max(1,current)*100;found=true;continue}
  const scale=({thousand:1000,हजार:1000,lakh:100000,लाख:100000,crore:10000000,कोटी:10000000})[t];
  if(scale){total+=Math.max(1,current)*scale;current=0;found=true}
 }
 return found?total+current:null;
}
