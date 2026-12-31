const {randomUUID,randomInt}=require('node:crypto')
const {game,deal,tick,pause,act}=require('./engine')
const finished=g=>['pause','end'].includes(g.phase)
function locate(t,uid){
 if(!t?.tables)return [t,uid]
 for(const g of t.tables){
  const i=g.ps.findIndex(p=>p.uid===uid)
  if(i>=0)return [g,i]
 }
 return [null,-1]
}
function start(users,now,opts){
 const cap=opts.cap||10
 if(users.length<=cap)return {...game(users,now,opts),id:randomUUID()}
 const t={tables:[],cap,id:randomUUID(),seq:0,start:now,phase:'multi',out:[],pool:users.length*opts.buy}
 const entries=users.map(({name,skin},uid)=>({name,skin,uid}))
 for(let j=entries.length-1;j>0;j--){
  const k=randomInt(j+1)
  ;[entries[j],entries[k]]=[entries[k],entries[j]]
 }
 const n=Math.ceil(entries.length/cap)
 for(let j=0;j<n;j++){
  const group=entries.filter((_,k)=>k%n===j)
  const g=game(group,now,opts)
  g.id=randomUUID()
  g.ps.forEach((p,k)=>p.uid=group[k].uid)
  t.tables.push(g)
 }
 return t
}
function ranking(t){
 const rows=t.tables.flatMap((g,j)=>g.ps.map(p=>({uid:p.uid,name:p.name,stack:p.stack+p.total,table:j+1})))
 if(t.winner)rows.push({name:t.winner,stack:t.pool,table:1,uid:t.champion})
 return rows.sort((a,b)=>b.stack-a.stack).concat(t.out)
}
function regroup(t,now){
 const all=t.tables.flatMap(g=>g.ps)
 if(all.reduce((s,p)=>s+p.stack,0)!==t.pool)throw Error('Conservation tournoi')
 const dead=all.filter(p=>!p.stack).sort((a,b)=>b.initial-a.initial)
 t.out=dead.map(({uid,name})=>({uid,name,stack:0,table:0})).concat(t.out)
 const remaining=all.length-dead.length
 if(remaining===1){
  t.champion=all.find(p=>p.stack).uid;t.winner=all.find(p=>p.stack).name
  t.tables=[];t.phase='end';t.seq++
  return
 }
 const n=Math.ceil(remaining/t.cap)
 const groups=t.tables.map(g=>g.ps.filter(p=>p.stack))
 const spare=groups.splice(n).flat()
 const targets=groups.map((_,j)=>Math.floor(remaining/n)+Number(j<remaining%n))
 groups.forEach((group,j)=>spare.push(...group.splice(targets[j])))
 t.tables.length=n
 t.tables.forEach((g,j)=>{
  const group=groups[j]
  while(group.length<targets[j])group.push(spare.pop())
  if(group.length!==g.ps.length||group.some((p,i)=>p!==g.ps[i])){
   // Resume rotation after the former big blind wherever possible.
   const old=g.ps
   const next=old.slice(g.bbSeat+1).concat(old.slice(0,g.bbSeat+1)).find(p=>group.includes(p))
   const bb=next?group.indexOf(next):randomInt(group.length)
   g.ps=group
   g.d=(bb+3*group.length-3)%group.length
   g.bbSeat=(bb+group.length-1)%group.length
   g.history=[];g.log=[];g.id=randomUUID()
  }
  g.pool=group.reduce((sum,p)=>sum+p.stack,0)
  group.forEach((p,i)=>{p.i=i;p.place=0;delete p.seconds})
  deal(g,now)
 })
 t.seq++
}
function step(t,now){
 if(!t.tables)return tick(t,now)
 if(t.paused||t.phase==='end')return false
 let changed=false
 for(const g of t.tables)if(!finished(g)&&tick(g,now))changed=true
 if(t.tables.every(g=>finished(g)&&now>=g.until)){regroup(t,now);return true}
 return changed
}
function toggle(t,now){
 if(!t.tables)return pause(t,now)
 if(t.phase==='end')return false
 if(t.paused){t.start+=now-t.paused;delete t.paused}
 else t.paused=now
 for(const g of t.tables){
  if(g.paused){const dt=now-g.paused;g.start+=dt;g.until+=dt;delete g.paused}
  else g.paused=now
  g.seq++
 }
 t.seq++
 return true
}
function play(t,uid,m){
 const [g,i]=locate(t,uid)
 if(!g||g.id!==m.id||m.actionId!==undefined&&m.actionId!==g.id+':'+g.seq)return false
 return act(g,i,m.seq,m.a,m.n)
}
module.exports={start,step,locate,ranking,toggle,play}
