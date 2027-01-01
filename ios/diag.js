// Taps made while the page was frozen must not fire on whatever appears afterwards
(()=>{let beat=performance.now(),until=0;
const stuck=n=>n-beat>450&&!document.hidden;
setInterval(()=>{const n=performance.now();if(stuck(n))until=n+350;beat=n},100);
addEventListener('visibilitychange',()=>{beat=performance.now();until=0});
for(const t of ['touchstart','touchend','pointerdown','pointerup','mousedown','mouseup','click'])addEventListener(t,e=>{const n=performance.now();if(stuck(n))until=n+350;
if(n<until){e.stopImmediatePropagation();if(e.cancelable)e.preventDefault();if(t==='click')webkit.messageHandlers.log.postMessage('blocco: tap ignorato')}},{capture:true,passive:false});
})();
// Optional "light graphics" (three-finger menu): no shadows or blur, cheaper to draw
addEventListener('DOMContentLoaded',()=>{const s=document.createElement('style');s.textContent='.ygo-light *{box-shadow:none!important;backdrop-filter:none!important;-webkit-backdrop-filter:none!important}';document.head.appendChild(s)});
// Diagnostics written to ygo-log.txt. Save codes are masked, typed text is never read.
(()=>{
const t0=performance.now(),trail=[],seen=new Set();
const hide=s=>s.replace(/\bSB[-A-Z0-9]{8,}|\b[A-Z0-9]{4}(-[A-Z0-9]{4}){2,}\b|\b[a-f0-9]{32,}\b|\b[A-Z2-9]{5}-[A-Z2-9]{5}\b/gi,(m,...a)=>{const off=a[a.length-2],all=a[a.length-1];return all.slice(off-7,off)==='assets/'?m:'[codice]'});
const str=x=>{try{return x&&x.stack?x.message+' '+x.stack:typeof x==='object'?JSON.stringify(x):String(x)}catch(e){return '?'}};
const log=(k,m)=>webkit.messageHandlers.log.postMessage(hide('+'+((performance.now()-t0)/1000).toFixed(1)+'s '+k+' '+m).slice(0,4000));
const ctx=()=>' | tocchi: '+(trail.join(' > ')||'-')+' | finestra: '+([...document.querySelectorAll('dialog[open]')].map(d=>d.id||d.className||'?').join(',')||'-')+' | img '+document.images.length;
for(const k of ['error','warn']){const o=console[k];console[k]=(...a)=>{log(k,a.map(str).join(' ')+ctx());o.apply(console,a)}}
addEventListener('error',e=>{const t=e.target;if(t&&t!==window){const u=t.currentSrc||t.src||t.href;if(seen.has(u))return;seen.add(u);log('file',t.tagName+' non caricato '+u+ctx())}else log('js',e.message+' '+e.filename+':'+e.lineno+ctx())},true);
addEventListener('unhandledrejection',e=>log('promise',str(e.reason)+ctx()));
addEventListener('click',e=>{const b=e.target.closest?.('button,[role=button],a,summary,[data-action]');if(!b)return;const n=(b.getAttribute('aria-label')||b.id||b.textContent||b.className||'?').trim().replace(/\s+/g,' ').slice(0,30);trail.push(n);if(trail.length>6)trail.shift();log('tocco',n)},true);
new MutationObserver(ms=>{for(const m of ms)if(m.target.tagName==='DIALOG'){const d=m.target,name=d.id||d.className||'?';log(d.open?'apre':'chiude',name);if(d.open){const s=performance.now(),poll=()=>{const left=[...d.querySelectorAll('img')].filter(i=>!i.complete).length,w=(performance.now()-s)/1000;if(left&&w<30)return setTimeout(poll,500);if(w>1.5)log('attesa',name+' immagini dopo '+w.toFixed(1)+'s, mancanti '+left)};setTimeout(poll,100)}}}).observe(document,{subtree:true,attributes:true,attributeFilter:['open']});
let last=performance.now();
setInterval(()=>{const n=performance.now();if(n-last>1000&&!document.hidden)log('blocco',((n-last)/1000).toFixed(1)+'s'+ctx());last=n},500);
addEventListener('visibilitychange',()=>{last=performance.now();log('app',document.hidden?'in background':'in primo piano')});
for(const k of ['online','offline'])addEventListener(k,()=>log('rete',k));
addEventListener('resize',()=>log('schermo',innerWidth+'x'+innerHeight));
addEventListener('load',()=>{log('avvio','pagina caricata');navigator.storage?.estimate?.().then(e=>log('spazio','usati '+(e.usage/1e6|0)+' MB su '+(e.quota/1e6|0)))});
setInterval(()=>log('stato','nodi '+document.getElementsByTagName('*').length+ctx()),60000);
const f=window.fetch;window.fetch=async(...a)=>{const u=String(a[0]?.url||a[0]).split('?')[0].slice(0,150),s=performance.now();try{const r=await f(...a),d=performance.now()-s;if(!r.ok||d>2000)log('fetch',r.status+' '+(d|0)+'ms '+u);return r}catch(e){log('fetch','fallito '+u+' '+e.message+ctx());throw e}};
const W=window.Worker;if(W)window.Worker=class extends W{constructor(...a){super(...a);const p=new Map(),name=String(a[0]).split('/').pop();const send=this.postMessage.bind(this);
this.postMessage=(m,...r)=>{p.set(m?.id??'x',[performance.now(),String([m?.action,m?.type,m?.method,m?.path,m?.command,m?.op,m?.payload?.action].find(x=>typeof x==='string')||Object.keys(m||{}).join(','))]);send(m,...r)};
this.addEventListener('message',e=>{if(!window.__ready){window.__ready=1;webkit.messageHandlers.log.postMessage('pronto')}const k=e.data?.id??'x',q=p.get(k);if(q){p.delete(k);const d=performance.now()-q[0];if(d>1500)log('lento',name+' '+q[1]+' '+(d|0)+'ms'+ctx())}});
this.addEventListener('error',e=>log('worker',name+' '+e.message))}};
})();
// Save backup: dump and restore the game's save database
(()=>{
const req=r=>new Promise((a,b)=>{r.onsuccess=()=>a(r.result);r.onerror=()=>b(r.error)});
const b64=u=>{let s='';for(let i=0;i<u.length;i+=32768)s+=String.fromCharCode(...u.subarray(i,i+32768));return btoa(s)};
const bytes=s=>Uint8Array.from(atob(s),c=>c.charCodeAt(0));
const open=()=>req(indexedDB.open('ygo-rogue-saves'));
window.__ygoDump=async()=>{const db=await open(),out={};for(const n of db.objectStoreNames){const s=db.transaction(n).objectStore(n),[k,v]=await Promise.all([req(s.getAllKeys()),req(s.getAll())]);out[n]=k.map((x,i)=>[x,v[i]])}db.close();
return JSON.stringify(out,(k,v)=>v instanceof ArrayBuffer?{$ab:b64(new Uint8Array(v))}:v instanceof Uint8Array?{$u8:b64(v)}:v)};
window.__ygoRestore=async json=>{const data=JSON.parse(json,(k,v)=>v&&v.$ab!==undefined?bytes(v.$ab).buffer:v&&v.$u8!==undefined?bytes(v.$u8):v),db=await open();
for(const n of db.objectStoreNames){if(!data[n])continue;const t=db.transaction(n,'readwrite'),s=t.objectStore(n);s.clear();for(const[k,v]of data[n])s.keyPath===null?s.put(v,k):s.put(v);await new Promise((a,b)=>{t.oncomplete=a;t.onerror=t.onabort=()=>b(t.error)})}db.close();return true};
})();
// In the app the close button does nothing, and "Download the app" opens the save backup panel
addEventListener('DOMContentLoaded',()=>{const s=document.createElement('style');s.textContent=".close-game-button{display:none!important}.web-install-menu{font-size:0!important}.web-install-menu::after{content:'Save backups';font-size:13px}";document.head.appendChild(s)});
// All-in-One mod by tKwNw: button in Settings; the app downloads it from the author's release
(()=>{
new MutationObserver(()=>{for(const a of document.querySelectorAll('button')){if(![...a.attributes].some(x=>x.value==='cloud-restore-open')||a.parentNode.querySelector('.ygo-mod'))continue;
const b=document.createElement('button');b.type='button';b.className=a.className+' ygo-mod';b.textContent='All-in-One mod: extra eras';
b.onclick=e=>{e.stopPropagation();webkit.messageHandlers.log.postMessage('mod')};a.after(b)}}).observe(document,{subtree:true,childList:true});
const wait=s=>new Promise((ok,no)=>{let n=0;const t=setInterval(()=>{const e=document.querySelector(s);if(e){clearInterval(t);ok(e)}else if(++n>50){clearInterval(t);no(Error('missing '+s))}},200)});
// opens the game's own mod manager and hands it the file: trust, save choice and era options stay the game's
window.__ygoMod=async()=>{if(!document.querySelector('#mod-file')){document.querySelector('[data-do=settings-back]')?.click();(await wait('[data-do=mods],[aria-label=Mods]')).click()}
const i=await wait('#mod-file'),blob=await(await fetch('aio.zip')).blob();await new Promise(r=>setTimeout(r,1500));
const d=new DataTransfer();d.items.add(new File([blob],'All-In-One.zip',{type:'application/zip'}));const f=document.querySelector('#mod-file')||i;f.files=d.files;f.dispatchEvent(new Event('change',{bubbles:true}))};
})();
