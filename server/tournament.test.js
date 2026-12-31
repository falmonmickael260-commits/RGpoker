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
