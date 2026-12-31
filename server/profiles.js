const fs=require('node:fs')
const {ranking}=require('./tournament')
const fields=['played','won','big','high','comb','kos','points','allInWins','vpip','pfr','chances','three','bluffs','royal']
function capture(r,g){
 for(const p of g.ps){
  const u=r.users[p.uid??p.i]
  u.stats=Object.fromEntries(fields.map(k=>[k,p[k]??0]))
  if(!r.g.tables||r.g.tables.length===1)u.finalist=true
 }
}
function createProfiles(dir){
 const folder=dir+'/results'
 fs.mkdirSync(folder,{recursive:true,mode:0o700})
 const profiles=new Map(),seen=new Set()
 let leaders=[]
 function apply(data){
  if(seen.has(data.id))return
  seen.add(data.id)
  for(const {key,place,stats,finalist} of data.rows){
   const p=profiles.get(key)||{wins:0,events:0,best:place,score:0,finals:0,results:[],big:0,high:0,comb:'—'}
   p.events++
   p.finals+=Number(!!finalist)
   p.wins+=Number(place===1)
   p.best=Math.min(p.best,place)
   p.score+=data.rows.length-place+(place===1?10:0)
   p.results=[{place,size:data.rows.length,score:p.score},...p.results].slice(0,20)
   for(const k of fields)if(!['big','high','comb'].includes(k))p[k]=(p[k]||0)+(stats[k]||0)
   p.big=Math.max(p.big,stats.big||0)
   if(stats.high>p.high){p.high=stats.high;p.comb=stats.comb}
   p.badges=[]
   for(const [ok,title] of [[p.won,'Première main'],[p.wins,'Champion'],[p.royal,'Royale'],[p.bluffs>=5,'Roi du bluff'],[p.played>=100,'100 mains'],[p.wins>=10,'10 titres']])if(ok)p.badges.push(title)
   profiles.set(key,p)
  }
  leaders=[...profiles].sort((a,b)=>b[1].score-a[1].score)
  leaders.forEach(([,p],i)=>p.rank=i+1)
 }
 for(const file of fs.readdirSync(folder).filter(x=>x.endsWith('.json')).sort()){
  try{apply(JSON.parse(fs.readFileSync(folder+'/'+file)))}catch{console.warn('Résultat illisible',file)}
 }
 function finish(r){
  const t=r.g
  if(t?.phase!=='end'||seen.has(t.id)||!t.tracked)return
  const order=t.tables?ranking(t).map(p=>p.uid):[...t.ps].sort((a,b)=>a.place-b.place).map(p=>p.i)
  const rows=order.map((uid,i)=>{
   const u=r.users[uid]
   return {key:u.profile||u.key,stats:u.stats||{},finalist:u.finalist,place:i+1}
  })
  const data={id:t.id,rows}
  const path=folder+'/'+t.start+'-'+t.id+'.json'
  fs.writeFileSync(path+'.tmp',JSON.stringify(data),{mode:0o600,flush:true})
  fs.renameSync(path+'.tmp',path)
  apply(data)
 }
 function view(u){
  const key=u.profile||u.key
  return {mine:profiles.get(key)||null,top:leaders.slice(0,5).map(([id,p])=>({name:id===key?'Moi':'Joueur '+id.slice(0,6),score:p.score}))}
 }
 return {view,finish}
}
module.exports={capture,createProfiles}
