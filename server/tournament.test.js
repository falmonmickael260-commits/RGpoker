const test=require('node:test'),assert=require('node:assert/strict')
const {start,step,ranking,locate,toggle}=require('./tournament')
const {legal,act}=require('./engine')
for(const count of [10,25,50,100])test('tournoi synchronisé '+count,()=>{
 const users=Array.from({length:count},(_,i)=>({name:'P'+i,skin:i%12}))
 let now=1000,t=start(users,now,{cap:6,buy:20000})
 toggle(t,now);assert.equal(step(t,now+1000),false);toggle(t,now+=1000)
 let final=false
 for(let k=0;k<500&&t.phase!=='end';k++){
  t=JSON.parse(JSON.stringify(t))
  const rows=ranking(t)
  assert.equal(new Set(rows.map(p=>p.uid)).size,count)
  assert.equal(rows.reduce((s,p)=>s+p.stack,0),count*20000)
  const sizes=t.tables.map(g=>g.ps.length)
  assert.ok(Math.max(...sizes)<=6&&Math.min(...sizes)>=2&&Math.max(...sizes)-Math.min(...sizes)<=1)
  if(sizes.length===1)final=true
  for(const g of t.tables){
   while(g.phase==='play'){
    const l=legal(g),i=g.turn
    assert.deepEqual(locate(t,g.ps[i].uid),[g,i])
    assert.ok(act(g,i,g.seq,l.raise?'raise':l.call?'call':'check',l.max,now))
   }
  }
  now+=2000
  step(t,now)
 }
 assert.equal(t.phase,'end')
 assert.equal(ranking(t)[0].stack,count*20000)
 assert.ok(final)
})

test('10 places maximum, de la distribution initiale aux grands tournois',()=>{
 const {game}=require('./engine')
 const {validate,capacity}=require('./options')
 const users=Array.from({length:100},(_,i)=>({name:'J'+i,skin:i%12}))
 const opts={buy:20000}
 assert.equal(start(users.slice(0,10),0,opts).ps.length,10)
 assert.throws(()=>game(users.slice(0,11),0),RangeError)
 assert.equal(validate({users:[]},{cap:11}),null)
 assert.equal(capacity({rules:{mode:'Sit & Go'},cap:11}),10)
 for(const [players,sizes] of [[11,[6,5]],[20,[10,10]],[21,[7,7,7]],[100,Array(10).fill(10)]]){
  const t=start(users.slice(0,players),0,opts)
  assert.deepEqual(t.tables.map(g=>g.ps.length),sizes)
  assert.equal(new Set(ranking(t).map(p=>p.uid)).size,players)
 }
})

test('11e inscription tardive puis fusion à dix après restauration',()=>{
 const users=Array.from({length:10},(_,i)=>({name:'J'+i,skin:i}))
 let t=start(users,0,{buy:20000,late:5,cap:10})
 t.waiting.push({name:'J10',skin:10,uid:10})
 function finishHands(now){
  for(const g of t.tables)while(g.phase==='play')assert.ok(act(g,g.turn,g.seq,'fold',0,now))
 }
 finishHands(10)
 t=JSON.parse(JSON.stringify(t))
 t.cap=11 // A stale saved limit must not create an oversized table.
 step(t,8000)
 assert.deepEqual(t.tables.map(g=>g.ps.length),[6,5])
 finishHands(8010)
 const [out,winner]=t.tables[0].ps
 winner.stack+=out.stack
 out.stack=0
 step(t,16000)
 assert.deepEqual(t.tables.map(g=>g.ps.length),[10])
 assert.equal(t.out.length,1)
 assert.equal(ranking(t).reduce((sum,p)=>sum+p.stack,0),220000)
})
