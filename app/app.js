import {numberFromSpeech} from './numbers.js';
import {isLotIntent} from './assistant-intent.js';
import {chooseFemaleVoice} from './voice-selection.js';
const $=s=>document.querySelector(s), esc=x=>String(x??'').replace(/[&<>"']/g,c=>({'&':'&amp;','<':'&lt;','>':'&gt;','"':'&quot;',"'":'&#39;'}[c]));
const safe=v=>{try{const u=new URL(v);return u.protocol==='https:'?u.href:''}catch{return ''}};
const base=(window.FARMPIK_API_URL||'').replace(/\/$/,'');
const entry=new URLSearchParams(location.search);
const entryLang=entry.get('lang');
if(entryLang==='en'||entryLang==='mr')localStorage.setItem('fp2_lang',entryLang);
if(entry.get('embed')==='1')document.body.classList.add('embedded');
let lang=localStorage.getItem('fp2_lang')==='mr'?'mr':'en',session=null;
try{session=JSON.parse(localStorage.getItem('fp2_session')||'null')}catch{}
let cameraStream=null;
let illustratedCrops=new Set();
let screen='home',version=0,marketTab='listings',cropList=[],locations=[],selectedGP=null,lotCache=[],imgURLs=[],busy=false,toastTimer;
const L=(a,b)=>lang==='mr'?b:a, rupee=n=>'₹'+Number(n??0).toLocaleString('en-IN',{maximumFractionDigits:0}), num=n=>n==null?'—':Number(n).toLocaleString('en-IN',{maximumFractionDigits:2});
const titles={home:['Home','मुख्यपृष्ठ','⌂'],marketplace:['Marketplace','बाजारपेठ','⇄'],market:['Market intelligence','बाजारभाव','▥'],weather:['Weather','हवामान','☀'],schemes:['Schemes','योजना','▣'],news:['Agriculture news','कृषी बातम्या','▧'],lots:['My lots','माझे लॉट','▤'],profile:['Profile','प्रोफाइल','♙'],newlot:['New lot','नवीन लॉट','＋'],offers:['Offers','ऑफर','↔'],requirement:['Buyer demand','खरेदी मागणी','＋']};
const navIds=['home','marketplace','weather','schemes','profile'];
const title=k=>L(...titles[k].slice(0,2));
const cropName=k=>{const c=cropList.find(x=>x.key===k);return c?L(c.en,c.mr):k};
const status=s=>L(s,({DRAFT:'मसुदा',ACTIVE:'सक्रिय',RESERVED:'आरक्षित',SOLD:'विक्री झाली',CLOSED:'बंद',PENDING:'प्रलंबित',ACCEPTED:'स्वीकृत',REJECTED:'नाकारले',WITHDRAWN:'मागे घेतले',COMPLETED:'पूर्ण'})[s]||s);
const input=(a,b,n,type='text',extra='',val='',id=n)=>`<div class="field"><label for="${id}">${L(a,b)}</label><input name="${n}" id="${id}" type="${type}" ${extra} value="${esc(val)}"></div>`;
const select=(a,b,n,options,val='')=>`<div class="field"><label for="${n}">${L(a,b)}</label><select name="${n}" id="${n}"><option value="">${L('Select','निवडा')}</option>${options.map(([v,en,mr])=>`<option value="${esc(v)}" ${v===val?'selected':''}>${esc(L(en,mr??en))}</option>`).join('')}</select></div>`;
const btn=(a,b,at='',cls='btn')=>`<button class="${cls}" ${at}>${L(a,b)}</button>`;
const panel=s=>'<div class="panel">'+s+'</div>';
const brandArt={newlot:'listproduce',marketplace:'findbuyers',market:'market',schemes:'schemes',offers:'trackorders',lots:'listproduce',requirement:'findbuyers',profile:'farmgroups'};
const head=(k,a='',b='')=>`<section class="service-heading"><div><h1>${title(k)}</h1>${a?'<p class="subtitle">'+L(a,b)+'</p>':''}</div>${brandArt[k]?'<img alt="" src="/brand/'+brandArt[k]+'.webp">':''}</section>`;
const empty=(a,b)=>'<div class="empty">'+L(a,b)+'</div>';
const notice=(a,b,kind='notice')=>'<div class="'+kind+'">'+L(a,b)+'</div>';
const error=e=>'<div class="error" role="alert">'+esc(e.message||e)+'</div>';
const loading=()=>empty('Loading…','माहिती मिळवत आहे…');
const optCrops=()=>cropList.map(c=>[c.key,c.en,c.mr]);
const cropPicker=()=>`<div class="crop-picker span"><h3>${L('Choose your crop','आपले पीक निवडा')}</h3><div class="crop-grid">${['onion','tomato','potato','wheat','rice','maize','sugarcane','grapes','pomegranate','banana','cotton','soybean'].filter(k=>illustratedCrops.has(k)&&cropList.some(c=>c.key===k)).map(k=>`<button type="button" class="crop-chip" data-action="pick-crop" data-value="${k}"><img src="/brand/crops/${k}.webp" alt=""><span>${esc(cropName(k))}</span></button>`).join('')}</div></div>`;
const unitOptions=[['kg','Kilogram','किलो'],['quintal','Quintal','क्विंटल'],['ton','Tonne','टन']];
function toast(msg){clearTimeout(toastTimer);$('#toast').textContent=msg;$('#toast').hidden=false;toastTimer=setTimeout(()=>$('#toast').hidden=true,4300)}
function saveSession(s){const changed=session?.user?.id!==s?.user?.id;session=s;s?localStorage.setItem('fp2_session',JSON.stringify(s)):localStorage.removeItem('fp2_session');if(changed)resetConversation()}
async function api(path,method='GET',body=null){
 const headers={};if(session?.token)headers.Authorization='Bearer '+session.token;if(body!==null&&!(body instanceof FormData))headers['Content-Type']='application/json';
 let r;try{r=await fetch(base+path,{method,headers,body:body===null?undefined:body instanceof FormData?body:JSON.stringify(body),signal:AbortSignal.timeout(120000)})}catch{throw new Error(L('Cannot reach FARMPik. Check internet and the deployed backend address.','FARMPik सर्व्हरशी संपर्क झाला नाही. इंटरनेट आणि सर्व्हर पत्ता तपासा.'))}
 let j;try{j=await r.json()}catch{j={}}
 if(!r.ok){if(r.status===401&&path!=='/api/auth/login'&&path!=='/api/auth/register'){saveSession(null)}let d=Array.isArray(j.detail)?j.detail.map(x=>x.msg).join('; '):j.detail||'Request failed ('+r.status+')';throw new Error(d)}
 return j;
}
function load(target,promise,render){const current=version;return promise.then(d=>{if(current===version&&$(target))$(target).innerHTML=render(d);return d}).catch(e=>{if(current===version&&$(target))$(target).innerHTML=error(e);return null})}
function chrome(){
 document.documentElement.lang=lang;$('#tagline').textContent=L('Farmer services','शेतकरी सेवा');$('#lang-toggle').textContent=lang==='en'?'मराठी':'English';$('#identity').textContent=L('Independent agricultural service platform','स्वतंत्र कृषी सेवा व्यासपीठ');$('#fab-name').textContent=L('Sakhi','सखी');$('#sakhi-name').textContent=L('Sakhi','सखी');$('#sakhi-sub').textContent=L('Your farming companion','तुमची शेती सोबती');$('#chat-text').placeholder=L('Speak or type','बोला किंवा लिहा');$('#ai-notice').textContent=L('AI advice and speech text may be sent to a model provider. Do not share passwords, Aadhaar or bank details.','AI सल्ला आणि आवाजासाठीचा मजकूर बाह्य AI सेवेकडे जाऊ शकतो. पासवर्ड, आधार किंवा बँक माहिती देऊ नका.');$('#new-chat').textContent=L('New chat','नवीन संवाद');$('#voice-replay').textContent=L('Repeat voice','पुन्हा ऐका');$('#handsfree').textContent=handsfree?L('Hands-free on','हँड्स-फ्री सुरू'):L('Hands-free off','हँड्स-फ्री बंद');
 $('#nav').innerHTML=navIds.map(k=>`<button data-go="${k}" class="${screen===k?'active':''}"><strong>${titles[k][2]}</strong>${title(k)}</button>`).join('');
}
function go(k){if(!titles[k])return;cameraStream?.getTracks().forEach(t=>t.stop());cameraStream=null;imgURLs.forEach(URL.revokeObjectURL);imgURLs=[];screen=k;render();window.scrollTo(0,0)}
let nextAfterLogin=null;
function requireLogin(k){if(session)return true;nextAfterLogin=k;go('profile');toast(L('Sign in to continue.','पुढे जाण्यासाठी लॉग इन करा.'));return false}
function service(k,a,b){return `<button class="service" data-go="${k}"><span class="service-icon">${titles[k][2]}</span><strong>${title(k)}</strong><small>${L(a,b)}</small><span class="arrow">→</span></button>`}
function home(){let u=session?.user;
 return `<div class="welcome"><div><h1>${u?esc(L('Namaskar, ','नमस्कार, ')+u.name):L('Namaskar, farmer!','नमस्कार, शेतकरी मित्रांनो!')}</h1><p>${L('One place for selling produce, crop planning and farmer services.','शेतमाल विक्री, शेती नियोजन आणि शेतकरी सेवांसाठी एकच व्यासपीठ.')}</p>${u?.role==='buyer'?btn('Post buyer demand','खरेदी मागणी नोंदवा','data-go="requirement"'):btn('Create crop lot','शेतमालाचा लॉट तयार करा','data-go="newlot"')}</div><img class="brand-field" src="/brand/dashboard.webp" alt=""></div>
 <div class="section-title"><h2>${L('Services','सेवा')}</h2></div><div class="services">${service('marketplace','Find buyers and available produce','खरेदीदार व उपलब्ध शेतमाल')}${service('market','Compare mandi rates after transport','वाहतूक खर्चासह बाजारभाव')}${service('weather','Gram Panchayat forecasts','ग्रामपंचायत हवामान अंदाज')}${service('schemes','Check government scheme eligibility','योजना पात्रता तपासा')}${service('news','Recent farming updates','ताज्या कृषी घडामोडी')}${service('lots','Manage your produce lots','शेतमाल लॉट व्यवस्थापन')}</div>
 <div class="section-title"><h2>${L('Latest agriculture news','ताज्या कृषी बातम्या')}</h2>${btn('View all','सर्व पहा','data-go="news"','secondary')}</div>${panel('<div id="home-news">'+loading()+'</div>')}`
}
function profile(){
 if(!session)return head('profile','Create a single FARMPik account or sign in.','एक FARMPik खाते तयार करा किंवा लॉग इन करा.')+panel(`<h2>${L('Sign in','लॉग इन')}</h2><form id="login">${input('Username','वापरकर्ता नाव','username','text','required autocomplete="username" minlength="4"')}${input('Password','पासवर्ड','password','password','required minlength="8" autocomplete="current-password"')}${btn('Sign in','लॉग इन','type="submit"')}<div class="form-result"></div></form>`)+panel(`<h2>${L('Create an account','खाते तयार करा')}</h2><form id="register">${input('Name','नाव','name','text','required minlength="2"')}${input('Username','वापरकर्ता नाव','username','text','required minlength="4" pattern="[A-Za-z0-9_]+"','','register-username')}${input('Password (8+ characters)','पासवर्ड (किमान ८ अक्षरे)','password','password','required minlength="8" autocomplete="new-password"','','register-password')}${select('Account type','खाते प्रकार','role',[['farmer','Farmer','शेतकरी'],['buyer','Buyer','खरेदीदार'],['fpo','FPO','शेतकरी उत्पादक संस्था']],'farmer')}${btn('Register','नोंदणी करा','type="submit"')}<div class="form-result"></div></form>`);
 const u=session.user;return head('profile')+panel(`<div class="row"><h2>${esc(u.name)}</h2><span class="pill">${esc(u.role)}</span></div><form id="profile"><div class="form-grid">${input('Full name','पूर्ण नाव','name','text','required',u.name)}${input('District','जिल्हा','district','text','',u.district)}${input('Taluka','तालुका','taluka','text','',u.taluka)}${input('Village','गाव','village','text','',u.village)}</div>${btn('Save details','माहिती जतन करा','type="submit"')}<div class="form-result"></div></form><div class="actions">${btn('My offers','माझ्या ऑफर','data-go="offers"','secondary')}${btn('Sign out','लॉग आउट','data-action="logout"','danger')}</div>`)
}
function lotCard(x,mine=false){const u=session?.user;return `<article class="record"><div class="row"><h3>${esc(cropName(x.crop))} · ${num(x.quantity)} ${esc(x.unit)}</h3><span class="pill">${esc(status(x.status))}</span></div><p>${esc(x.village)}, ${esc(x.district)} · ${rupee(x.price)}/${L('quintal','क्विंटल')}</p><p>${esc(x.from_date)} – ${esc(x.until)} ${x.grade?'· '+esc(x.grade):''}</p><div class="actions">${mine?(x.status==='DRAFT'?btn('Publish','प्रकाशित करा',`data-action="publish" data-id="${x.id}"`)+btn('Add photo','फोटो जोडा',`data-action="photo" data-id="${x.id}"`,'secondary')+btn('Close','बंद करा',`data-action="close-lot" data-id="${x.id}"`,'danger'):x.status==='ACTIVE'?btn('Find matches','जुळणी शोधा',`data-action="matches" data-id="${x.id}"`)+btn('Close','बंद करा',`data-action="close-lot" data-id="${x.id}"`,'danger'):x.status==='RESERVED'?btn('Mark sold','विक्री झाली',`data-action="sold" data-id="${x.id}"`):''):(u?.role!=='farmer'&&x.owner!==u?.id?btn('Make offer','ऑफर द्या',`data-action="offer" data-id="${x.id}"`):'')}${btn('Photos','फोटो',`data-action="view-photos" data-id="${x.id}"`,'secondary')}</div><div id="detail-${x.id}"></div></article>`}
function lots(){return head('lots','Manage drafts, active lots and reserved produce.','मसुदे, सक्रिय लॉट आणि आरक्षित शेतमाल व्यवस्थापित करा.')+(session&&session.user.role!=='buyer'?btn('Create lot','लॉट तयार करा','data-go="newlot"'):'')+panel('<div id="lots-result">'+(session?loading():empty('Sign in to view lots.','लॉट पाहण्यासाठी लॉग इन करा.')+btn('Sign in','लॉग इन','data-go="profile"'))+'</div>')}
function newlot(){
 let u=session?.user||{};
 return head('newlot','A new lot is saved as a draft before publishing.','नवीन लॉट प्रकाशित करण्यापूर्वी मसुदा म्हणून जतन होतो.')+panel(`<form id="lot"><div class="form-grid">${cropPicker()}${select('Crop','पीक','crop',optCrops())}${input('Variety (optional)','वाण (ऐच्छिक)','variety')}${input('Quantity','प्रमाण','quantity','number','required min=".01" step="any"')}${select('Quantity unit','एकक','unit',unitOptions,'quintal')}${input('Expected price (₹/quintal)','अपेक्षित भाव (₹/क्विंटल)','price','number','required min="0" step="any"')}${input('District','जिल्हा','district','text','required',u.district)}${input('Taluka','तालुका','taluka','text','',u.taluka)}${input('Village','गाव','village','text','required',u.village)}${input('Available from','उपलब्ध पासून','from_date','date','required')}${input('Available until','उपलब्ध पर्यंत','until','date','required')}${input('Earliest harvest (days)','काढणी लवकर (दिवस)','harvest_min_days','number','required min="1" max="365"','1')}${input('Latest harvest (days)','काढणी उशिरा (दिवस)','harvest_max_days','number','required min="1" max="365"','1')}${input('Payment needed by (optional)','पैसे मिळण्याची तारीख (ऐच्छिक)','payment_by','date')}${input('Quality grade (optional)','गुणवत्ता श्रेणी (ऐच्छिक)','grade')}${input('Latitude (optional)','अक्षांश (ऐच्छिक)','lat','number','step="any" min="-90" max="90"')}${input('Longitude (optional)','रेखांश (ऐच्छिक)','lon','number','step="any" min="-180" max="180"')}</div>
 ${btn('Use GPS','GPS वापरा','type="button" data-action="gps-lot"','secondary')}<label class="check"><input type="checkbox" name="partial">${L('Partial sale allowed','अंशतः विक्री चालेल')}</label>${input('Minimum sale quantity if partial','अंशतः विक्री किमान प्रमाण','min_quantity','number','min=".01" step="any"')}<label class="check"><input type="checkbox" name="negotiable" checked>${L('Price negotiable','भावात तडजोड चालेल')}</label><label class="check"><input type="checkbox" name="aggregate">${L('Open to FPO aggregation','FPO एकत्रीकरण चालेल')}</label><label class="check"><input type="checkbox" required>${L('I confirm the lot details and location.','लॉटची माहिती व ठिकाण मी निश्चित केले आहे.')}</label><div class="actions">${btn('Save draft','मसुदा जतन करा','type="submit"')}${btn('Talk to create lot','बोलून लॉट तयार करा','type="button" data-action="voice-lot"','secondary')}</div><div class="form-result"></div></form>`)
}
function requirement(){let u=session?.user||{};return head('requirement','Post what you need to buy.','आपल्याला कोणता शेतमाल खरेदी करायचा आहे ते नोंदवा.')+panel(`<form id="requirement"><div class="form-grid">${cropPicker()}${select('Crop','पीक','crop',optCrops())}${input('Variety (optional)','वाण (ऐच्छिक)','variety')}${input('Quantity','प्रमाण','quantity','number','required min=".01" step="any"')}${select('Unit','एकक','unit',unitOptions,'quintal')}${input('Budget (₹/quintal)','बजेट (₹/क्विंटल)','price','number','required min="0" step="any"')}${input('Delivery district','वितरण जिल्हा','district','text','required',u.district)}${input('Delivery start','वितरण सुरू','from_date','date','required')}${input('Delivery end','वितरण अंतिम','until','date','required')}${input('Quality grade','गुणवत्ता श्रेणी','grade')}</div><label class="check"><input name="partial" type="checkbox">${L('Partial quantity accepted','अंशतः प्रमाण स्वीकारले जाईल')}</label>${btn('Publish demand','मागणी प्रकाशित करा','type="submit"')}<div class="form-result"></div></form>`)}
function reqCard(x){return `<article class="record"><div class="row"><h3>${esc(cropName(x.crop))} · ${num(x.quantity)} ${esc(x.unit)}</h3><span class="pill">${esc(status(x.status))}</span></div><p>${esc(x.district)} · ${rupee(x.price)}/${L('quintal','क्विंटल')}</p><p>${esc(x.from_date)} – ${esc(x.until)}</p>${x.owner===session?.user.id&&x.status==='ACTIVE'?btn('Close demand','मागणी बंद करा',`data-action="close-req" data-id="${x.id}"`,'danger'):''}</article>`}
function marketplace(){return head('marketplace','Connect farmers, buyers and FPOs.','शेतकरी, खरेदीदार व FPO जोडणी.')+
 `<div class="tabs">${[['listings','Available lots','उपलब्ध लॉट'],['demands','Buyer demands','खरेदी मागण्या'],['offers','Offers','ऑफर']].map(([k,a,b])=>btn(a,b,`data-action="tab" data-tab="${k}"`,'secondary '+(marketTab===k?'active':''))).join('')}</div><div class="actions">${btn('My lots','माझे लॉट','data-go="lots"','secondary')}${session?.user.role!=='farmer'?btn('Post buyer demand','खरेदी मागणी नोंदवा','data-go="requirement"'):btn('Create crop lot','लॉट तयार करा','data-go="newlot"')}</div>${panel('<div id="marketplace-results">'+(session?loading():empty('Sign in to access marketplace.','बाजारपेठेसाठी लॉग इन करा.')+btn('Sign in','लॉग इन','data-go="profile"'))+'</div>')}` }
function offerCard(x){const seller=x.seller===session.user.id;return `<div class="record"><div class="row"><h3>${esc(cropName(x.crop))} · ${num(x.quantity_kg)} kg</h3><span class="pill">${esc(status(x.status))}</span></div><p>${rupee(x.price)}/${L('quintal','क्विंटल')} · ${esc(x.buyer_name)}</p><div class="actions">${x.status==='PENDING'?(seller?btn('Accept & reserve','स्वीकारा व आरक्षित करा',`data-action="offer-decision" data-id="${x.id}" data-value="accept"`)+btn('Reject','नाकारा',`data-action="offer-decision" data-id="${x.id}" data-value="reject"`,'danger'):btn('Withdraw','मागे घ्या',`data-action="offer-decision" data-id="${x.id}" data-value="withdraw"`,'secondary')):''}</div></div>`}
function offersPage(){return head('offers','Offers and reservations; no payments are processed.','ऑफर आणि आरक्षण; येथे पैसे हस्तांतरित होत नाहीत.')+panel('<div id="offers-result">'+(session?loading():empty('Sign in first.','आधी लॉग इन करा.'))+'</div>')}
function weather(){return head('weather','Gram Panchayat model output and current source forecasts.','ग्रामपंचायत मॉडेल अंदाज आणि सध्याचा मूळ अंदाज.')+panel(`<h2>${L('Hyperlocal model','स्थानिक मॉडेल')}</h2><div id="gp-list">${loading()}</div><div id="gp-result"></div>`)+panel(`<h2>${L('Live forecast','सध्याचा अंदाज')}</h2><p class="subtitle">${L('Open-Meteo, not model-corrected.','Open-Meteo, मॉडेलने सुधारलेले नाही.')}</p><form id="weather-live"><div class="form-grid">${input('Latitude','अक्षांश','lat','number','required step="any" min="-90" max="90"')}${input('Longitude','रेखांश','lon','number','required step="any" min="-180" max="180"')}</div><div class="actions">${btn('Use GPS','GPS वापरा','type="button" data-action="gps-weather"','secondary')}${btn('Get live forecast','सध्याचा अंदाज मिळवा','type="submit"')}</div><div class="form-result"></div></form>`)}
function forecast(g){return (g.status==='historical'?notice('Archived model forecasts. These dates are not current; do not use for today’s farm decisions.','संग्रहित मॉडेल अंदाज. आजच्या शेती निर्णयासाठी वापरू नका.','warning'):notice('Downscaled model output. Check target date.','स्थानिक मॉडेल अंदाज; तारीख तपासा.'))+`<h3>${esc(g.name)} · ${esc(g.block)}</h3><div class="weather-days">${g.days.map(x=>`<div class="weather-day"><time>${esc(x.date)}</time><strong>${num(x.temperature)}°C</strong><small>☂ ${num(x.rainfall)} mm</small><small>${L('Humidity','आर्द्रता')} ${num(x.humidity)}%</small><small>${L('Wind','वारा')} ${num(x.wind)} km/h</small></div>`).join('')}</div>${g.lat!=null?btn('Use GP for live forecast','ग्रामपंचायतचा सध्याचा अंदाज','data-action="gp-live"','secondary'):''}`}
function liveWeather(x){const a=x.data;return notice('Open-Meteo forecast — not corrected by GP model.','Open-Meteo अंदाज — GP मॉडेलने सुधारलेले नाही.')+`<div class="weather-days">${a.time.map((d,i)=>`<div class="weather-day"><time>${esc(d)}</time><strong>${num(a.temperature_2m_max[i])}°</strong><small>${num(a.temperature_2m_min[i])}° min</small><small>☂ ${num(a.precipitation_sum[i])} mm</small><small>${num(a.precipitation_probability_max[i])}%</small></div>`).join('')}</div>`}
function market(){return head('market','Compare net sale proceeds, transport and price trends.','निव्वळ विक्री उत्पन्न, वाहतूक आणि बाजारभावाची तुलना.')+panel(`<form id="market"><div class="form-grid">${select('Crop','पीक','crop',optCrops())}${input('Quantity (quintals)','प्रमाण (क्विंटल)','quantity','number','required min=".01" step="any"')}${input('Farm latitude','शेत अक्षांश','lat','number','required step="any" min="-90" max="90"')}${input('Farm longitude','शेत रेखांश','lon','number','required step="any" min="-180" max="180"')}${select('Vehicle','वाहन','vehicle',[['pickup','Pickup','पिकअप'],['tractor','Tractor','ट्रॅक्टर'],['tempo','Tempo','टेम्पो'],['truck','Truck','ट्रक']],'pickup')}${input('Vehicle rent ₹/km','वाहन भाडे ₹/किमी','rent','number','required min="1" step="any"')}</div><div class="actions">${btn('Use GPS','GPS वापरा','type="button" data-action="gps-market"','secondary')}${btn('Compare markets','बाजार तुलना','type="submit" name="mode" value="compare"')}${btn('7-day trend','७ दिवसांचा कल','type="submit" name="mode" value="trend"','secondary')}</div><div class="form-result"></div></form>`)}
function marketResult(x,mode){if(mode==='trend')return x.status==='insufficient'?notice('Insufficient recent data for a trend.','बाजारभाव कलासाठी पुरेसा डेटा नाही.','warning'):`<h3>${esc(x.signal)}</h3><p>${L('Price slope','भाव बदल')} ${num(x.price_slope)} · ${L('Arrival slope','आवक बदल')} ${num(x.arrival_slope)}</p>${x.series.map(d=>`<div class="record">${esc(d.date)} · ${rupee(d.price)} · ${num(d.arrival)}</div>`).join('')}`;
 return notice('Indicative proceeds after estimated transport only. Not guaranteed profit.','अंदाजित वाहतूक खर्च वजा केल्यानंतरचे उत्पन्न. नफ्याची हमी नाही.')+(x.results?.length?x.results.map(r=>`<div class="record"><div class="row"><h3>${esc(r.apmc_name)}</h3><strong>${rupee(r.net_profit_avg_rs)}</strong></div><p>${L('Modal price','बाजारभाव')} ${rupee(r.price_per_quintal_rs)}/qtl · ${num(r.distance_km)} km</p><p>${L('Transport','वाहतूक')} ${rupee(r.transport_cost_avg_rs)} · ${esc(r.price_date||'')}</p></div>`).join(''):empty('No market data returned.','बाजार माहिती मिळाली नाही.'))}
function schemes(){let u=session?.user||{};return head('schemes','Check available schemes and missing documents.','योजना पात्रता आणि आवश्यक कागदपत्रे तपासा.')+panel(`<form id="schemes"><div class="form-grid">${input('District','जिल्हा','district','text','',u.district)}${input('Taluka','तालुका','taluka','text','',u.taluka)}${input('Age','वय','age','number','min="18" max="110"')}${select('Category','प्रवर्ग','caste',[['general','General','सर्वसाधारण'],['obc','OBC','इमाव'],['sc','SC','अजा'],['st','ST','अज']])}${select('Gender','लिंग','gender',[['male','Male','पुरुष'],['female','Female','स्त्री'],['other','Other','इतर']])}${input('Land (hectares)','जमीन (हेक्टर)','land_ha','number','min="0" step="any"')}${select('Ownership','जमीन मालकी','land_ownership',[['own','Owned','स्वतःची'],['joint','Joint','संयुक्त'],['leased','Leased','भाड्याची']])}${select('7/12 extract','सातबारा उतारा','land_record_712_status',[['yes','Available','उपलब्ध'],['no','No','नाही']])}${select('Aadhaar linked','आधार जोडलेले','aadhaar_status',[['yes','Yes','होय'],['no','No','नाही']])}${select('Income tax payer','आयकर दाता','is_income_tax_filer',[['yes','Yes','होय'],['no','No','नाही']])}${select('Farmer ID registered','शेतकरी ID नोंदणी','farmer_id_status',[['yes','Yes','होय'],['no','No','नाही']])}</div><p class="muted">${L('Leave unknown answers blank. Preliminary eligibility is not government approval.','अज्ञात माहिती रिकामी ठेवा. प्राथमिक पात्रता म्हणजे सरकारी मंजुरी नाही.')}</p>${btn('Check eligibility','पात्रता तपासा','type="submit"')}<div class="form-result"></div></form>`)}
function schemeResult(d){let s=[...d.results].sort((a,b)=>String(a.status).localeCompare(String(b.status)));return `<div class="section-title"><h2>${d.count} ${L('schemes evaluated','योजना तपासल्या')}</h2></div><div class="field"><label>${L('Result status','पात्रता स्थिती')}</label><select id="scheme-filter"><option value="">${L('All','सर्व')}</option>${[...new Set(s.map(x=>x.status))].map(v=>`<option>${esc(v)}</option>`).join('')}</select></div>`+s.map(x=>`<article class="record scheme-card" data-status="${esc(x.status)}"><h3>${esc(L(x.scheme_name,x.scheme_name_mr||x.scheme_name))}</h3><span class="pill">${esc(x.status)}</span><p>${esc(x.primary_reason)}</p>${x.missing_documents?.length?'<p>'+L('Documents: ','कागदपत्रे: ')+esc(x.missing_documents.join(', '))+'</p>':''}${x.missing_fields?.length?'<p>'+L('Missing answers: ','उत्तर आवश्यक: ')+esc(x.missing_fields.join(', '))+'</p>':''}${safe(x.presentation?.official_url)?'<a href="'+esc(safe(x.presentation.official_url))+'" target="_blank" rel="noopener">'+L('Official source','अधिकृत स्रोत')+'</a>':''}</article>`).join('')}
function newsRows(d,max=12){return d.items?.length?d.items.slice(0,max).map(x=>`<article class="record news"><a href="${esc(safe(x.url))}" target="_blank" rel="noopener noreferrer"><h3>${esc(x.title)}</h3><p>${esc(x.source)} · ${x.published_at?esc(new Date(x.published_at).toLocaleDateString(lang==='mr'?'mr-IN':'en-IN')):''}</p></a></article>`).join(''):empty('No recent headlines.','ताज्या बातम्या उपलब्ध नाहीत.')}
function news(){return head('news','Recent agricultural headlines from source publishers.','स्रोत प्रकाशकांच्या ताज्या कृषी बातम्या.')+panel(`<form id="news">${select('Topic','विषय','topic',[['all','All agriculture','सर्व शेती'],['market','Market','बाजारभाव'],['schemes','Schemes','योजना'],['weather','Weather','हवामान']],'all')}${btn('Refresh','अद्ययावत करा','type="submit"' )}<div class="form-result" id="news-result">${loading()}</div></form><p class="muted">Google News RSS</p>`)}
function cards(items,draw,a,b){return items.length?items.map(draw).join(''):empty(a,b)}
function render(){cameraStream?.getTracks().forEach(t=>t.stop());cameraStream=null;version++;chrome();const views={home,marketplace,market,weather,schemes,news,lots,profile,newlot,offers:offersPage,requirement};$('#main').innerHTML=views[screen]();
 if(screen==='home')load('#home-news',api('/api/news?lang='+lang),d=>newsRows(d,3));
 if(screen==='news')load('#news-result',api('/api/news?lang='+lang),newsRows);
 if(screen==='lots'&&session)load('#lots-result',api('/api/lots/mine'),x=>{lotCache=x;return cards(x,i=>lotCard(i,true),'No lots yet.','अद्याप लॉट नाहीत.')});
 if(screen==='offers'&&session)load('#offers-result',api('/api/offers'),x=>cards(x,offerCard,'No offers yet.','अद्याप ऑफर नाहीत.'));
 if(screen==='marketplace'&&session){
  if(marketTab==='listings')load('#marketplace-results',api('/api/lots'),x=>{lotCache=x;return cards(x,i=>lotCard(i),'No active lots.','सक्रिय लॉट नाहीत.')});
  else if(marketTab==='demands')load('#marketplace-results',api('/api/requirements'),x=>cards(x,reqCard,'No buyer demands.','खरेदी मागण्या नाहीत.'));
  else load('#marketplace-results',api('/api/offers'),x=>cards(x,offerCard,'No offers.','ऑफर नाहीत.'));
 }
 if(screen==='weather')load('#gp-list',api('/api/weather/locations'),x=>{locations=x;return `<div class="field"><label>${L('Block','तालुका')}</label><select id="block"><option value="">${L('Choose block','तालुका निवडा')}</option>${[...new Set(x.map(g=>g.district+' / '+g.block))].map(b=>`<option>${esc(b)}</option>`).join('')}</select></div><div id="gp-select"></div>`});
}
const formData=f=>Object.fromEntries(new FormData(f));
function typed(d,numbers=[],bools=[]){let o={};for(const [k,v] of Object.entries(d))if(v!=='')o[k]=numbers.includes(k)?Number(v):v;for(const k of bools)o[k]=d[k]==='on';return o}
const gps=()=>new Promise((res,rej)=>navigator.geolocation?navigator.geolocation.getCurrentPosition(p=>res(p.coords),()=>rej(new Error(L('GPS unavailable. Grant permission.','GPS मिळाला नाही. परवानगी द्या.'))),{enableHighAccuracy:true,timeout:15000,maximumAge:0}):rej(new Error('GPS unavailable')));
async function fillGPS(){const p=await gps();$('#main #lat').value=p.latitude;$('#main #lon').value=p.longitude}
document.addEventListener('change',async e=>{
 if(e.target.id==='block'){const b=e.target.value;$('#gp-result').innerHTML='';$('#gp-select').innerHTML=select('Gram Panchayat','ग्रामपंचायत','gp-id',locations.filter(g=>g.district+' / '+g.block===b).map(g=>[g.id,g.name,g.name]));return}
 if(e.target.id==='gp-id'&&e.target.value){$('#gp-result').innerHTML=loading();await load('#gp-result',api('/api/weather/gp/'+encodeURIComponent(e.target.value)),x=>{selectedGP=x;return forecast(x)})}
 if(e.target.id==='scheme-filter')document.querySelectorAll('.scheme-card').forEach(x=>x.hidden=e.target.value&&x.dataset.status!==e.target.value);
 if(e.target.dataset.photoLot&&e.target.files?.[0]){const fd=new FormData();fd.append('file',e.target.files[0]);try{await api('/api/lots/'+e.target.dataset.photoLot+'/evidence','POST',fd);toast(L('Photo saved.','फोटो जतन झाला.'));e.target.remove()}catch(err){toast(err.message)}}
});
document.addEventListener('submit',async e=>{
 const f=e.target;if(f.id==='chat-form')return;e.preventDefault();
 const d=formData(f),target=f.querySelector('.form-result'),b=e.submitter;if(b)b.disabled=true;
 try{
 if(target)target.innerHTML=loading();
 switch(f.id){
 case 'register':case 'login':{const s=await api('/api/auth/'+f.id,'POST',d);saveSession(s);let goTo=nextAfterLogin||'home';nextAfterLogin=null;go(goTo);toast(L('Signed in.','लॉग इन झाले.'));break}
 case 'profile':{const u=await api('/api/me','PATCH',d);saveSession({...session,user:u});toast(L('Profile saved.','माहिती जतन झाली.'));if(target)target.innerHTML='';break}
 case 'lot':{
  const payload=typed(d,['quantity','price','lat','lon','harvest_min_days','harvest_max_days','min_quantity'],['partial','negotiable','aggregate']);if(!payload.partial)delete payload.min_quantity;
  const x=await api('/api/lots','POST',payload);go('lots');toast(L('Draft saved. Publish it when ready.','मसुदा जतन झाला. तयार झाल्यावर प्रकाशित करा.'));break
 }
 case 'requirement':await api('/api/requirements','POST',typed(d,['quantity','price'],['partial']));marketTab='demands';go('marketplace');toast(L('Demand published.','मागणी प्रकाशित झाली.'));break;
 case 'market':{let mode=b?.value||'compare';const x=await api('/api/market/'+mode,'POST',typed(d,['quantity','price','lat','lon','rent']));target.innerHTML=marketResult(x,mode);break}
 case 'weather-live':target.innerHTML=liveWeather(await api('/api/weather/live?lat='+encodeURIComponent(d.lat)+'&lon='+encodeURIComponent(d.lon)));break;
 case 'schemes':target.innerHTML=schemeResult(await api('/api/schemes/check','POST',{...typed(d,['age','land_ha']),preferred_language:lang}));break;
 case 'news':target.innerHTML=newsRows(await api('/api/news?lang='+lang+'&topic='+encodeURIComponent(d.topic||'all')));break;
 default:if(f.dataset.offerLot){await api('/api/offers','POST',{lot_id:f.dataset.offerLot,quantity_kg:+d.quantity_kg,price:+d.price});f.innerHTML=notice('Offer submitted.','ऑफर पाठवली.')}
 }
 }catch(err){if(target)target.innerHTML=error(err);else toast(err.message)}finally{if(b)b.disabled=false}
});
document.addEventListener('click',async e=>{
 const link=e.target.closest('a[target="_blank"]');if(link&&window.FarmVoice&&safe(link.href)){e.preventDefault();try{window.FarmVoice.openExternal(link.href)}catch{}return}
 const a=e.target.closest('[data-go],[data-action]');if(!a)return;
 if(a.dataset.go){const k=a.dataset.go;if(['newlot','requirement'].includes(k)&&!requireLogin(k))return;if(k==='newlot'&&session?.user.role==='buyer'){toast(L('Use a farmer or FPO account to sell.','विक्रीसाठी शेतकरी किंवा FPO खाते वापरा.'));return}if(k==='requirement'&&session?.user.role==='farmer'){toast(L('Use a buyer or FPO account.','खरेदीदार किंवा FPO खाते वापरा.'));return}go(k);return}
 const k=a.dataset.action,id=a.dataset.id; a.disabled=true;
 try{
 switch(k){
 case 'logout':await api('/api/auth/logout','POST').catch(()=>{});saveSession(null);flow=null;go('home');break;
 case 'pick-crop':{const sel=$('#main #crop');if(sel){sel.value=a.dataset.value;document.querySelectorAll('.crop-chip').forEach(c=>c.classList.toggle('selected',c===a));}break}
 case 'tab':marketTab=a.dataset.tab;render();break;
 case 'gps-market':case 'gps-weather':case 'gps-lot':await fillGPS();break;
 case 'gp-live':if(selectedGP){$('#main #lat').value=selectedGP.lat;$('#main #lon').value=selectedGP.lon;$('#weather-live').requestSubmit()}break;
 case 'publish':if(confirm(L('Publish this lot to the marketplace?','हा लॉट बाजारपेठेत प्रकाशित करायचा?'))){await api('/api/lots/'+id+'/publish','POST');render()}break;
 case 'close-lot':if(confirm(L('Close this lot and reject pending offers?','लॉट बंद करून प्रलंबित ऑफर नाकारायच्या?'))){await api('/api/lots/'+id+'/close','POST');render()}break;
 case 'sold':if(confirm(L('Mark reserved lot sold?','आरक्षित लॉट विकला असे नोंदवायचे?'))){await api('/api/lots/'+id+'/sold','POST');render()}break;
 case 'close-req':if(confirm(L('Close demand?','मागणी बंद करायची?'))){await api('/api/requirements/'+id+'/close','POST');render()}break;
 case 'matches':{const div=$('#detail-'+id);div.innerHTML=loading();const r=await api('/api/matches/'+id);div.innerHTML=r.length?r.map(x=>`<div class="record"><strong>${esc(x.requirement.district)} · ${num(x.score)}%</strong><p>${num(x.quantity_kg)} kg · ${rupee(x.requirement.price)}/qtl</p></div>`).join(''):empty('No compatible active demand.','जुळणारी सक्रिय मागणी नाही.');break}
 case 'photo':{const div=$('#detail-'+id);cameraStream?.getTracks().forEach(t=>t.stop());cameraStream=null;const el=document.createElement('input');el.type='file';el.accept='image/*';el.setAttribute('capture','environment');el.dataset.photoLot=id;div.replaceChildren(el);
 if(navigator.mediaDevices?.getUserMedia){try{cameraStream=await navigator.mediaDevices.getUserMedia({video:{facingMode:{ideal:'environment'},width:{ideal:1280}},audio:false});const video=document.createElement('video');video.autoplay=true;video.playsInline=true;video.muted=true;video.className='camera';video.srcObject=cameraStream;div.prepend(video);const capture=document.createElement('button');capture.className='btn';capture.type='button';capture.textContent=L('Capture photo','फोटो घ्या');capture.onclick=async()=>{try{if(!video.videoWidth)throw Error(L('Camera is starting.','कॅमेरा सुरू होत आहे.'));capture.disabled=true;const canvas=document.createElement('canvas');canvas.width=video.videoWidth;canvas.height=video.videoHeight;canvas.getContext('2d').drawImage(video,0,0);const blob=await new Promise(r=>canvas.toBlob(r,'image/jpeg',.8));if(!blob)throw Error('Capture failed');const fd=new FormData();fd.append('file',blob,'photo.jpg');await api('/api/lots/'+id+'/evidence','POST',fd);toast(L('Photo saved.','फोटो जतन झाला.'));cameraStream?.getTracks().forEach(t=>t.stop());cameraStream=null;div.innerHTML=''}catch(err){toast(err.message);capture.disabled=false}};div.append(capture)}catch{}}break}
 case 'view-photos':{const div=$('#detail-'+id);div.innerHTML=loading();const imgs=await api('/api/lots/'+id+'/evidence');div.innerHTML=imgs.length?'':empty('No evidence photos.','पुराव्याचे फोटो नाहीत.');for(const x of imgs){const res=await fetch(base+'/api/evidence/'+x.id,{headers:{Authorization:'Bearer '+session.token}});if(!res.ok)continue;const url=URL.createObjectURL(await res.blob());imgURLs.push(url);const img=document.createElement('img');img.src=url;img.alt=L('Lot photo','लॉट फोटो');img.className='camera';div.append(img)}break}
 case 'offer':{const x=lotCache.find(x=>x.id===id);if(!x)break;$('#detail-'+id).innerHTML=`<form data-offer-lot="${id}">${input('Quantity (kg)','प्रमाण (किलो)','quantity_kg','number','required min=".01" step="any"',x.quantity_kg)}${input('Price (₹/quintal)','भाव (₹/क्विंटल)','price','number','required min="0" step="any"',x.price)}${btn('Submit offer','ऑफर पाठवा','type="submit"')}<div class="form-result"></div></form>`;break}
 case 'offer-decision':if(confirm(L('Confirm offer action? No money will be transferred.','ऑफरची कृती निश्चित करा? पैसे हस्तांतरित होणार नाहीत.'))){await api('/api/offers/'+id+'/decision','POST',{decision:a.dataset.value});render()}break;
 case 'voice-lot':openAssistant();startLot('');break;
 case 'chat-choice':await handleChat(a.dataset.value);break;
 case 'chat-login':closeAssistant();go('profile');break;
 case 'chat-cancel':{const saved=!!flow?.publishId;flow=null;$('#chat-actions').innerHTML='';respond(saved?L('Your saved draft is unchanged.','तुमचा जतन केलेला मसुदा तसाच आहे.'):L('Cancelled. Nothing was submitted.','रद्द केले. काहीही पाठवले नाही.'));break}
 }
 }catch(err){toast(err.message)}finally{a.disabled=false}
});
const avatarMarkup='<div class="figure"><div class="bun"></div><div class="hair"></div><div class="body"><div class="saree"></div></div><div class="neck"></div><div class="ear"></div><div class="ear right"></div><div class="face"><div class="part"></div><div class="bindi"></div><div class="eye left"></div><div class="eye right"></div><div class="nose"></div><div class="mouth"></div></div><div class="hand"></div></div>';
document.querySelectorAll('.avatar').forEach(a=>a.innerHTML=avatarMarkup);
let assistantOpen=false,flow=null,handsfree=false,listening=false,speechGen=0,sr=null,speechTimer;
let aiHistory=[],aiEpoch=0,speechAbort=null,speechAudio=null,speechUrl=null,voicePending=false;
let lastSpeech=null,lastBlob=null,nativeGeneration=null,followTimer=null;
function resetConversation(){aiEpoch++;aiHistory=[];flow=null;stopSpeech();lastSpeech=null;lastBlob=null;$('#voice-replay').hidden=true;$('#messages').replaceChildren();$('#chat-actions').replaceChildren();$('#chat-text').value='';}
function voiceState(state){
 document.querySelectorAll('.avatar').forEach(a=>{a.classList.toggle('speaking',state==='speaking');a.classList.toggle('listening',state==='listening')});
 const labels={speaking:L('Speaking…','बोलत आहे…'),listening:L('Listening…','ऐकत आहे…'),thinking:L('Finding information…','माहिती शोधत आहे…'),preparing:L('Preparing Sakhi’s voice…','सखीचा आवाज तयार होत आहे…'),tap:L('Tap Repeat voice to hear Sakhi.','सखीचा आवाज ऐकण्यासाठी पुन्हा ऐका दाबा.'),unavailable:L('Voice is unavailable. Retry or read the message.','आवाज सध्या उपलब्ध नाही. पुन्हा प्रयत्न करा किंवा संदेश वाचा.')};
 $('#voice-status').textContent=labels[state]||L('Tap the microphone to speak','बोलण्यासाठी मायक्रोफोन दाबा');
}
function bubble(t,who='assistant',links=[]){const m=document.createElement('div');m.className='bubble '+who;m.textContent=t;for(const item of links){if(!safe(item.url))continue;const a=document.createElement('a');a.href=safe(item.url);a.target='_blank';a.rel='noopener noreferrer';a.textContent=item.title;m.append(a)}$('#messages').append(m);$('#messages').scrollTop=$('#messages').scrollHeight}
function releaseAudio(){
 if(speechAudio){speechAudio.onplaying=null;speechAudio.onended=null;speechAudio.onerror=null;speechAudio.pause();speechAudio.removeAttribute('src');speechAudio=null}
 if(speechUrl){URL.revokeObjectURL(speechUrl);speechUrl=null}
}
function finished(){
 clearTimeout(speechTimer);voicePending=false;nativeGeneration=null;releaseAudio();voiceState('idle');
 if(handsfree&&assistantOpen&&!listening){clearTimeout(followTimer);followTimer=setTimeout(()=>{if(handsfree&&assistantOpen&&!busy&&!voicePending&&!listening)listen()},450)}
}
function stopSpeech(){
 speechGen++;clearTimeout(speechTimer);clearTimeout(followTimer);voicePending=false;nativeGeneration=null;
 if(speechAbort){speechAbort.abort();speechAbort=null}releaseAudio();
 try{window.speechSynthesis?.cancel()}catch{}try{window.FarmVoice?.stopSpeaking()}catch{}voiceState('idle');
}
function voiceUnavailable(gen){
 if(gen!==speechGen)return;voicePending=false;nativeGeneration=null;clearTimeout(speechTimer);releaseAudio();voiceState('unavailable');
}
function localFemale(text,language,gen){
 if(gen!==speechGen||!assistantOpen)return;
 voicePending=false;releaseAudio();
 // The new native bridge refuses unknown-gender or wrong-language voices.
 if(window.FarmVoice&&typeof window.FarmVoice.speakFemale==='function'){
  try{
   nativeGeneration=String(gen);voiceState('speaking');
   window.FarmVoice.speakFemale(text,language,nativeGeneration);
   speechTimer=setTimeout(()=>voiceUnavailable(gen),Math.max(12000,text.length*170));return;
  }catch{}
 }
 if('speechSynthesis' in window){
  const selected=chooseFemaleVoice(window.speechSynthesis.getVoices(),language);
  if(selected){
   try{const utterance=new SpeechSynthesisUtterance(text);
    utterance.voice=selected;utterance.lang=selected.lang;utterance.rate=.93;
    utterance.onstart=()=>{if(gen===speechGen)voiceState('speaking')};
    utterance.onend=()=>{if(gen===speechGen)finished()};utterance.onerror=()=>voiceUnavailable(gen);
    window.speechSynthesis.speak(utterance);
    speechTimer=setTimeout(()=>voiceUnavailable(gen),Math.max(12000,text.length*170));return;
   }catch{}
  }
 }
 voiceUnavailable(gen);
}
function playSpeechBlob(blob,gen){
 if(gen!==speechGen||!assistantOpen)return;
 voicePending=false;releaseAudio();speechUrl=URL.createObjectURL(blob);
 const a=new Audio(speechUrl);speechAudio=a;
 a.onplaying=()=>{if(gen===speechGen){voiceState('speaking');clearTimeout(speechTimer);speechTimer=setTimeout(()=>voiceUnavailable(gen),Math.max(15000,(Number.isFinite(a.duration)?a.duration*1000:150000)+10000))}};
 a.onended=()=>{if(gen===speechGen)finished()};
 a.onerror=()=>{if(gen===speechGen){lastBlob=null;releaseAudio();localFemale(lastSpeech.text,lastSpeech.lang,gen)}};
 // Browser autoplay policies may require a new user tap after the asynchronous request.
 try{a.play().catch(()=>{if(gen===speechGen){releaseAudio();voiceState('tap')}})}catch{if(gen===speechGen){releaseAudio();voiceState('tap')}}
}
async function speak(t,language=lang){
 stopSpeech();if(!assistantOpen)return;const gen=speechGen;
 t=String(t??'').trim().slice(0,2500);if(!t)return;
 lastSpeech={text:t,lang:language};lastBlob=null;$('#voice-replay').hidden=false;
 voicePending=true;voiceState('preparing');
 const ctrl=new AbortController();speechAbort=ctrl;
 const timer=setTimeout(()=>ctrl.abort(),47000);
 try{
  const headers={'Content-Type':'application/json'};if(session?.token)headers.Authorization='Bearer '+session.token;
  const r=await fetch(base+'/api/assistant/voice',{method:'POST',headers,body:JSON.stringify({text:t,lang:language}),signal:ctrl.signal});
  if(!r.ok||!String(r.headers.get('content-type')).toLowerCase().startsWith('audio/'))throw Error('Voice unavailable');
  const blob=await r.blob();if(!blob.size)throw Error('Empty audio');
  if(gen!==speechGen||!assistantOpen)return;
  lastBlob=blob;playSpeechBlob(blob,gen);
 }catch(e){if(gen===speechGen&&assistantOpen){localFemale(t,language,gen)}}
 finally{clearTimeout(timer);if(speechAbort===ctrl)speechAbort=null}
}
$('#voice-replay').onclick=()=>{
 if(!lastSpeech||!assistantOpen||listening)return;
 if(lastBlob){const blob=lastBlob;stopSpeech();playSpeechBlob(blob,speechGen)}
 else speak(lastSpeech.text,lastSpeech.lang);
};
function respond(t,links=[]){bubble(t,'assistant',links);speak(t)}
function openAssistant(){assistantOpen=true;$('#assistant').hidden=false;$('#avatar-button').hidden=true;voiceState('idle');if(!$('#messages').children.length){respond(L('Namaskar! I am Sakhi. Ask me about your crop, irrigation, pests or storage. I can also help you create lots, find market prices, weather, schemes and news.','नमस्कार! मी सखी. पीक, सिंचन, कीड किंवा साठवणुकीबद्दल विचारा. लॉट तयार करणे, बाजारभाव, हवामान, योजना आणि बातम्यांसाठीही मी मदत करेन.'));$('#chat-actions').innerHTML=btn('Create lot','लॉट तयार करा','data-action="chat-choice" data-value="create lot"','secondary')+btn('News','बातम्या','data-action="chat-choice" data-value="agriculture news"','secondary')}}
function closeAssistant(){assistantOpen=false;handsfree=false;$('#handsfree').setAttribute('aria-pressed','false');stopSpeech();try{sr?.abort()}catch{}listening=false;$('#assistant').hidden=true;$('#avatar-button').hidden=false;chrome()}
$('#avatar-button').onclick=openAssistant;$('#assistant-close').onclick=closeAssistant;$('#new-chat').onclick=()=>{if(busy)return;if(flow&&!confirm(L('Discard this unsaved lot conversation?','हा न जतन केलेला लॉट संवाद रद्द करायचा?')))return;resetConversation();openAssistant()};
$('#handsfree').onclick=()=>{handsfree=!handsfree;$('#handsfree').setAttribute('aria-pressed',String(handsfree));chrome();if(handsfree&&!voicePending&&!document.querySelector('.avatar.speaking'))listen();if(!handsfree&&sr)sr.abort()};
$('#lang-toggle').onclick=()=>{lang=lang==='en'?'mr':'en';localStorage.setItem('fp2_lang',lang);try{window.FarmVoice?.setLanguage(lang)}catch{}stopSpeech();render();if(assistantOpen)respond(L('English selected. How can I help?','मराठी निवडली. मी कशी मदत करू?'))};
function listen(){
 if(busy||listening||!assistantOpen)return;stopSpeech();voiceState('listening');listening=true;
 if(window.FarmVoice){try{window.FarmVoice.listen(lang);return}catch{}}
 const SR=window.SpeechRecognition||window.webkitSpeechRecognition;
 if(!SR){listening=false;voiceState('idle');toast(L('Speech unavailable. Please type.','आवाज ओळख उपलब्ध नाही. लिहा.'));return}
 sr=new SR();sr.lang=lang==='mr'?'mr-IN':'en-IN';sr.interimResults=false;sr.continuous=false;
 sr.onresult=e=>{listening=false;handleChat(e.results[0][0].transcript)};sr.onerror=()=>{listening=false;handsfree=false;$('#handsfree').setAttribute('aria-pressed','false');chrome();voiceState('idle')};sr.onend=()=>{listening=false;if(!busy&&!voicePending&&!document.querySelector('.avatar.speaking'))voiceState('idle')};
 try{sr.start()}catch{listening=false;voiceState('idle')}
}
window.farmpikNative=(type,value)=>{if(type==='speech'){listening=false;if(assistantOpen&&value)handleChat(value)}else if(type==='speechError'){listening=false;handsfree=false;$('#handsfree').setAttribute('aria-pressed','false');chrome();voiceState('idle');if(value)toast(value)}else if(type==='ttsDone'){if(!listening&&nativeGeneration===value)finished()}else if(type==='ttsError'){if(nativeGeneration===value)voiceUnavailable(speechGen)}};
$('#mic').onclick=listen;$('#chat-form').onsubmit=e=>{e.preventDefault();let v=$('#chat-text').value.trim();if(v){$('#chat-text').value='';handleChat(v)}};
const norm=s=>String(s).trim().toLowerCase().replace(/[०-९]/g,c=>'०१२३४५६७८९'.indexOf(c));
const yes=t=>/^(yes|confirm|save|हो|होय|निश्चित करा|बरोबर|ठीक आहे|जतन करा)$/i.test(norm(t));
const no=t=>/^(no|नाही|नको)$/i.test(norm(t));
const ymd=(offset=0)=>{let d=new Date();d.setDate(d.getDate()+offset);return [d.getFullYear(),String(d.getMonth()+1).padStart(2,'0'),String(d.getDate()).padStart(2,'0')].join('-')};
function parseDate(t){t=norm(t);if(t==='today'||t==='आज')return ymd();if(t==='tomorrow'||t==='उद्या')return ymd(1);let m=t.match(/^(\d{4})-(\d{1,2})-(\d{1,2})$/);if(!m){const q=t.match(/^(\d{1,2})[/-](\d{1,2})[/-](\d{4})$/);if(q)m=[q[0],q[3],q[2],q[1]]}if(!m)return null;const x=m[1]+'-'+m[2].padStart(2,'0')+'-'+m[3].padStart(2,'0'),d=new Date(x+'T12:00:00');return !isNaN(d)&&d.getMonth()+1===+m[2]&&d.getDate()===+m[3]?x:null}
function findCrop(t){const s=norm(t);return cropList.find(c=>[c.key.replaceAll('_',' '),c.en.toLowerCase(),c.mr].some(v=>/[a-z]/.test(v)?(' '+s.replace(/[^a-z0-9 ]/g,' ')+' ').includes(' '+v+' '):s.includes(v)))}
function findUnit(t){t=norm(t);return /quintal|qtl|क्विंटल|क्विं/.test(t)?'quintal':/kg|kilo|किलो/.test(t)?'kg':/ton|टन/.test(t)?'ton':null}
const lotSteps=[
 ['crop','Which crop do you want to sell?','कोणते पीक विकायचे आहे?'],
 ['quantity','How much produce? You can say 50 quintals.','किती शेतमाल आहे? उदाहरणार्थ ५० क्विंटल सांगा.'],
 ['unit','Kilogram, quintal, or tonne?','किलो, क्विंटल की टन?'],
 ['price','Expected price in rupees per quintal?','प्रति क्विंटल किती रुपये भाव अपेक्षित आहे?'],
 ['district','Which district is the crop in?','शेतमाल कोणत्या जिल्ह्यात आहे?'],
 ['village','Which village?','कोणते गाव?'],
 ['from_date','When is the crop available? Say today, tomorrow or YYYY-MM-DD.','माल कधी उपलब्ध आहे? आज, उद्या किंवा YYYY-MM-DD सांगा.'],
 ['until','Until which date? Say YYYY-MM-DD or tomorrow.','माल कोणत्या तारखेपर्यंत उपलब्ध आहे? YYYY-MM-DD किंवा उद्या सांगा.'],
 ['harvest_min_days','Earliest harvest in how many days?','काढणी लवकरात लवकर किती दिवसांनी?'],
 ['harvest_max_days','Latest harvest in how many days?','काढणी जास्तीत जास्त किती दिवसांनी?'],
 ['partial','Can buyers purchase only part of the lot? Yes or no.','अंशतः विक्री चालेल का? होय किंवा नाही.'],
 ['min_quantity','What minimum quantity can be sold, in the same unit?','किमान किती प्रमाण विकता येईल? तेच एकक वापरा.'],
 ['negotiable','Is the price negotiable? Yes or no.','भावात तडजोड चालेल का? होय किंवा नाही.'],
 ['aggregate','Can the lot be aggregated through an FPO? Yes or no.','FPO मार्फत एकत्रीकरण चालेल का? होय किंवा नाही.']
];
function choices(html=''){$('#chat-actions').innerHTML=html+btn('Cancel','रद्द करा','data-action="chat-cancel"','secondary')}
function startLot(t){
 if(!requireLogin('newlot')){respond(L('Please sign in first, then ask me to create a lot.','आधी लॉग इन करा, नंतर लॉट तयार करायला सांगा.'));$('#chat-actions').innerHTML=btn('Sign in','लॉग इन','data-action="chat-login"','secondary');return}
 if(session.user.role==='buyer'){respond(L('A farmer or FPO account can create a sale lot.','शेतकरी किंवा FPO खाते लॉट तयार करू शकते.'));return}
 let u=session.user;flow={data:{district:u.district||undefined,village:u.village||undefined,taluka:u.taluka||'',variety:'',grade:''},confirm:false};
 let crop=findCrop(t),q=numberFromSpeech(t),unit=findUnit(t);if(crop)flow.data.crop=crop.key;if(q&&unit){flow.data.quantity=q;flow.data.unit=unit}advance();
}
function advance(){
 let d=flow.data;let missing=lotSteps.find(([k])=>k==='min_quantity'?d.partial&&d[k]==null:d[k]==null||d[k]==='');
 if(!missing){flow.confirm=true;respond(L('Please confirm your draft lot:','मसुदा लॉट तपासा:')+'\n'+cropName(d.crop)+' · '+d.quantity+' '+d.unit+'\n'+rupee(d.price)+L(' per quintal',' प्रति क्विंटल')+'\n'+d.village+', '+d.district+'\n'+d.from_date+' — '+d.until+'\n'+L('Harvest window: ','काढणी कालावधी: ')+d.harvest_min_days+'–'+d.harvest_max_days+'\n'+L('Partial sale: ','अंशतः विक्री: ')+(d.partial?L('Yes, minimum ','होय, किमान ')+d.min_quantity:L('No','नाही'))+'\n'+L('Negotiable: ','तडजोड: ')+(d.negotiable?L('Yes','होय'):L('No','नाही'))+' · '+L('FPO: ','FPO: ')+(d.aggregate?L('Yes','होय'):L('No','नाही'))+'\n'+L('Say confirm to save a draft. Publishing is a separate action.','मसुदा जतन करण्यासाठी निश्चित करा म्हणा. प्रकाशित करणे वेगळे आहे.'));
 choices(btn('Confirm draft','मसुदा निश्चित करा','data-action="chat-choice" data-value="confirm"'));return}
 flow.step=missing[0];respond(L(missing[1],missing[2]));choices(['partial','negotiable','aggregate'].includes(flow.step)?btn('Yes','होय','data-action="chat-choice" data-value="yes"','secondary')+btn('No','नाही','data-action="chat-choice" data-value="no"','secondary'):'')
}
async function continueLot(t){
 if(/^(cancel|stop|रद्द|थांब)$/i.test(norm(t))){flow=null;$('#chat-actions').innerHTML='';respond(L('Cancelled.','रद्द केले.'));return}
 if(flow.publishId){
  if(no(t)||/^(later|keep draft|नंतर|मसुदा)$/i.test(norm(t))){flow=null;$('#chat-actions').innerHTML='';respond(L('Your lot remains saved as a draft.','तुमचा लॉट मसुदा म्हणून जतन आहे.'));return}
  if(!yes(t)&&!/^(publish|publish lot|प्रकाशित करा|लॉट प्रकाशित करा)$/i.test(norm(t))){respond(L('Say publish to make the lot visible to buyers, or later to keep the draft.','लॉट खरेदीदारांना दाखवण्यासाठी प्रकाशित करा, किंवा नंतर म्हणा.'));return}
  const id=flow.publishId;
  try{await api('/api/lots/'+id+'/publish','POST');flow=null;$('#chat-actions').innerHTML='';go('lots');respond(L('Your lot is published and visible to buyers.','तुमचा लॉट प्रकाशित झाला आहे आणि खरेदीदारांना दिसेल.'))}
  catch(e){flow=null;$('#chat-actions').innerHTML='';go('lots');respond(L('Publication was not confirmed. Check My Lots before retrying. ','प्रकाशन निश्चित झाले नाही. पुन्हा प्रयत्नापूर्वी माझे लॉट तपासा. ')+e.message)}return;
 }
 if(flow.confirm){if(!yes(t)){respond(L('Say confirm to save, or cancel.','जतन करण्यासाठी निश्चित करा किंवा रद्द करा.'));return}
  try{const draft=await api('/api/lots','POST',flow.data);flow={publishId:draft.id};go('lots');respond(L('Your draft lot is saved. Say publish to make it visible to buyers now, or later to keep it as a draft.','तुमचा मसुदा लॉट जतन झाला. खरेदीदारांना दिसण्यासाठी प्रकाशित करा म्हणा, किंवा मसुदा ठेवण्यासाठी नंतर म्हणा.'));choices(btn('Publish now','आता प्रकाशित करा','data-action="chat-choice" data-value="publish"')+btn('Keep draft','मसुदा ठेवा','data-action="chat-choice" data-value="later"','secondary'))}catch(e){flow=null;$('#chat-actions').innerHTML='';respond(L('The server did not confirm the draft. Check My Lots before retrying. ','सर्व्हरने मसुदा निश्चित केला नाही. पुन्हा प्रयत्नापूर्वी माझे लॉट तपासा. ')+e.message)}return}
 let k=flow.step,d=flow.data,v=null;
 if(k==='crop'){let crop=findCrop(t);v=crop?.key}
 else if(k==='quantity'){v=numberFromSpeech(t);let u=findUnit(t);if(u)d.unit=u}
 else if(k==='unit')v=findUnit(t);
 else if(['from_date','until'].includes(k))v=parseDate(t);
 else if(['partial','negotiable','aggregate'].includes(k))v=yes(t)?true:no(t)?false:null;
 else if(['district','village'].includes(k))v=t.trim().slice(0,100);
 else v=numberFromSpeech(t);
 if(v==null||v===''||(typeof v==='number'&&(v<0||v===0&&k!=='price'))||(k==='until'&&v<d.from_date)||(k==='harvest_max_days'&&v<d.harvest_min_days)||(['harvest_min_days','harvest_max_days'].includes(k)&&(!Number.isInteger(v)||v>365))||(k==='min_quantity'&&v>d.quantity)){respond(L('That answer is incomplete or invalid. Please try again.','हे उत्तर अपूर्ण किंवा चुकीचे आहे. पुन्हा सांगा.'));return}
 d[k]=v;advance();
}
async function handleChat(text){
 text=String(text).trim().slice(0,1200);if(!text||busy||!assistantOpen)return;
 busy=true;const epoch=aiEpoch;$('#mic').disabled=true;$('#new-chat').disabled=true;stopSpeech();bubble(text,'user');voiceState('thinking');
 try{
  if(flow){await continueLot(text);return}
  if(isLotIntent(text)){startLot(text);return}
  $('#chat-actions').innerHTML='';
  const a=await api('/api/assistant','POST',{text,lang,history:aiHistory});
  if(epoch!==aiEpoch)return;
  if(a.navigate)go(a.navigate);
  if(a.mode==='advisory'){
   aiHistory=[...aiHistory,{role:'user',content:text},{role:'assistant',content:a.reply}].slice(-6);
  }
  if(a.mode==='signin_required'){
   if(session)saveSession(null);
   $('#chat-actions').innerHTML=btn('Sign in','लॉग इन','data-action="chat-login"','secondary');
  }
  respond(a.reply,a.items||[]);
 }catch(e){if(epoch===aiEpoch)respond(e.message)}
 finally{busy=false;$('#mic').disabled=false;$('#new-chat').disabled=false;if(!lastSpeech&&!voicePending&&!document.querySelector('.avatar.speaking'))voiceState('idle')}
}
try{illustratedCrops=new Set(await (await fetch('/brand/crops.json')).json())}catch{}
try{cropList=await api('/api/crops')}catch{cropList=[{key:'onion',en:'Onion',mr:'कांदा'},{key:'wheat',en:'Wheat',mr:'गहू'}]}
if(session){try{const u=await api('/api/me');saveSession({...session,user:u})}catch{}}
const initialModule=entry.get('module'), initialTab=entry.get('tab');
if(['listings','demands','offers'].includes(initialTab))marketTab=initialTab;
if(initialModule==='assistant'){render();openAssistant();}
else if(Object.hasOwn(titles,initialModule)){
 if(['newlot','lots','offers','requirement','marketplace'].includes(initialModule)&&!session)requireLogin(initialModule);
 else if(initialModule==='newlot'&&session?.user.role==='buyer'){go('marketplace');toast(L('Use a farmer or FPO account to sell.','विक्रीसाठी शेतकरी किंवा FPO खाते वापरा.'))}
 else if(initialModule==='requirement'&&session?.user.role==='farmer'){go('marketplace');toast(L('Use a buyer or FPO account.','खरेदीदार किंवा FPO खाते वापरा.'))}
 else go(initialModule);
}else render();
