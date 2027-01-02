// Turns the save into the few numbers the widgets show
function ygoSummary(dump,content){
const J=x=>typeof x==='string'?JSON.parse(x):x,row=(dump.saves||[]).find(r=>r[0]==='shadow-run-mobile');if(!row)return null;
const s=J(row[1]),load=n=>s[n]?J(J(s[n]).payload):null;
const p=load('profile.json')||{},slot=load('run-slots.json')?.active||1,r=load(slot===1?'run.json':`run-${slot}.json`);
const name=i=>content.characters[i]?.name||'Duelist';
const sleeves=content.cardSleeves||[],earned=new Set(p.sleeves_earned||[]),next=sleeves.find(x=>!earned.has(x.id));
const uses={};for(const h of p.run_history||[])uses[h.character]=(uses[h.character]||0)+1;
const fav=Object.keys(uses).sort((a,b)=>uses[b]-uses[a])[0];
return{run:r?{name:name(r.character),foe:r.opponent!=null?name(r.opponent):'',stage:String(r.stage||''),round:r.duel?.round||0,lp:r.lp||0,gold:r.gold||0,level:r.challenge_level||0,who:r.character}:null,
got:earned.size,total:sleeves.length,next:next?.text||'',wins:p.wins||0,runs:p.runs||0,duels:p.victories||0,best:p.best_hit||0,gold:p.max_gold||0,top:p.highest_challenge_level||0,
fav:fav!=null?name(+fav):'',favRuns:uses[fav]||0,favId:fav!=null?+fav:-1};
}
if(typeof window!=='undefined')window.__ygoSummaryNow=async()=>JSON.stringify(ygoSummary(JSON.parse(await __ygoDump()),await(await fetch('content.json')).json()));
else module.exports=ygoSummary;
