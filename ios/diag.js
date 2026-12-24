// Diagnostics written to ygo-log.txt. Save codes are masked, typed text is never read.
(()=>{
const t0=performance.now(),trail=[],seen=new Set();
const hide=s=>s.replace(/\bSB[-A-Z0-9]{8,}|\b[A-Z0-9]{4}(-[A-Z0-9]{4}){2,}\b|\b[a-f0-9]{32,}\b|\b[A-Z2-9]{5}-[A-Z2-9]{5}\b/gi,'[codice]');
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
this.addEventListener('message',e=>{const k=e.data?.id??'x',q=p.get(k);if(q){p.delete(k);const d=performance.now()-q[0];if(d>1500)log('lento',name+' '+q[1]+' '+(d|0)+'ms'+ctx())}});
this.addEventListener('error',e=>log('worker',name+' '+e.message))}};
})();
