const test=require('node:test'),a=require('node:assert/strict')
const {start,step,extras,lateOpen,ranking}=require('./tournament')
const {act,settle}=require('./engine')
const {capacity,validate}=require('./options')
const {createProfiles,capture}=require('./profiles')
const users=Array.from({length:4},(_,i)=>({name:'P'+i,key:'k'+i}))
const opts={buy:20000,cap:4,late:5,addon:true,rebuys:1}
test('capacités et modes incompatibles',()=>{
 a.equal(capacity({rules:{mode:'Heads-up'}}),2)
 a.equal(capacity({rules:{mode:'Sit & Go'},cap:6}),6)
 for(const m of [{mode:'Heads-up'},{mode:'Freezeout',addon:true},{rebuys:-5},{late:4},{mode:'Sit & Go',late:10}])a.equal(validate({users},m),null)
})
test('entrée tardive ouvre une nouvelle table, add-on unique et conservation',()=>{
 const t=start(users,0,opts),g=t.tables[0]
 a.ok(lateOpen(t,1));a.ok(!lateOpen(t,300000))
 const m={a:'addon',hand:1,id:g.id}
 a.ok(extras(t,0,m));a.ok(!extras(t,0,m))
 t.waiting.push({uid:4,name:'P4',skin:1})
 while(g.phase==='play')act(g,g.turn,g.seq,'fold',0,1)
 step(t,8000)
 a.deepEqual(t.tables.map(q=>q.ps.length),[3,2])
 a.equal(ranking(t).reduce((s,q)=>s+q.stack,0),120000)
 a.equal(t.pool,120000)
 a.ok(!extras(t,0,m))
})
test('prime et recave ne sont pas créditées deux fois',()=>{
 const t=start(users.slice(0,2),0,{...opts,mode:'Bounty'}),g=t.tables[0]
 g.board='2h 4d 7s 8s Jd'.split(' ')
 g.ps.forEach((p,i)=>{p.cards=i?['Ks','Kd']:['As','Ad'];p.stack=0;p.total=20000})
 settle(g,1)
 a.equal(g.ps[0].points,100)
 const uid=g.ps[1].uid,m={a:'rebuy',hand:1,id:g.id}
 a.ok(extras(t,uid,m));a.ok(!extras(t,uid,m))
 step(t,8000)
 a.equal(t.pool,60000)
 a.equal(g.ps[1].rebuys,1)
 a.ok(!extras(t,uid,m))
})
test('rabbit sans mutation du paquet, révélation volontaire du seul gagnant',()=>{
 const g=start(users.slice(0,2),0,{buy:20000})
 const loser=g.turn
 act(g,loser,g.seq,'fold',0,10)
 const before=JSON.stringify(g.deck),m={id:g.id,hand:1,a:'rabbit'}
 a.ok(extras(g,loser,m));a.equal(g.rabbit.length,5)
 a.equal(JSON.stringify(g.deck),before)
 m.a='show'
 a.ok(!extras(g,loser,m));a.ok(extras(g,1-loser,m))
 a.equal(g.history[0].revealed.flat().length,2)
})
test('profil persistant sans double comptage après restauration',()=>{
 const fs=require('node:fs'),dir=fs.mkdtempSync(require('node:os').tmpdir()+'/rgprofile-')
 try{
  const g=start(users.slice(0,2),0,{buy:20000})
  const r={users:structuredClone(users),g}
  g.phase='end';g.tracked=true;g.ps[0].place=1;g.ps[1].place=2
  capture(r,g)
  createProfiles(dir).finish(r)
  const db=createProfiles(dir)
  db.finish(r)
  a.equal(db.view(users[0]).mine.wins,1)
  a.equal(db.view(users[0]).mine.events,1)
 }finally{fs.rmSync(dir,{recursive:true})}
})
