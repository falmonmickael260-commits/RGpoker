const test=require('node:test'),assert=require('node:assert/strict')
const {spawn}=require('node:child_process'),fs=require('node:fs'),{once}=require('node:events')
const os=require('node:os'),crypto=require('node:crypto'),WS=require('ws')
const sleep=ms=>new Promise(r=>setTimeout(r,ms))
test('Sit & Go, réaction, révélation et inscription tardive via WebSocket',async t=>{
 const dir=fs.mkdtempSync(os.tmpdir()+'/rg-options-'),port=18980
 const key=String(crypto.randomInt(10000000,100000000))
 const child=spawn(process.execPath,['server.js'],{env:{...process.env,PORT:port,OWNER_KEY:key,DATA_DIR:dir}})
 const clients=[]
 t.after(async()=>{
  for(const w of clients)w.terminate()
  child.kill()
  if(child.exitCode===null&&!child.signalCode)await once(child,'exit')
  fs.rmSync(dir,{recursive:true,force:true})
 })
 await once(child.stdout,'data')
 async function wait(fn,ms=4000){
  const end=Date.now()+ms
  while(!fn()){if(Date.now()>end)assert.fail('Timeout '+fn);await sleep(15)}
 }
 async function connect(code){
  const w=new WS('ws://127.0.0.1:'+port)
  clients.push(w)
  w.put=m=>w.send(JSON.stringify(m))
  w.on('message',d=>{
   const m=JSON.parse(d)
   if(m.users)w.s=m
   if(m.error)w.error=m.error
   if(m.reaction)w.emoji=m.reaction
  })
  await once(w,'open')
  w.put({a:code?'join':'create',code,intro:clients.length===1,ownerKey:code?undefined:key,name:'Guest'+clients.length,skin:0})
  await wait(()=>w.s||w.error)
  return w
 }
 const h=await connect(),code=h.s.code
 const settings={a:'settings',buy:20000,cap:4,locked:false,first:0,mode:'Sit & Go',variant:'Pot Limit'}
 h.put(settings)
 await wait(()=>h.s.capacity===4)
 for(let i=0;i<3;i++)await connect(code)
 clients[1].put({...settings,mode:'Turbo',variant:'No Limit'})
 await wait(()=>clients[1].error)
 assert.equal(h.s.rules.mode,'Sit & Go')
 assert.equal(h.s.rules.variant,'Pot Limit')
 h.put({a:'start'})
 await wait(()=>h.error)
 assert.ok(!h.s.g)
 for(const w of clients)w.put({a:'ready'})
 await wait(()=>clients.every(w=>w.s.launchAt))
 const launchAt=h.s.launchAt
 assert.ok(clients.every(w=>!w.s.g))
 h.error=null
 h.put({...settings,mode:'Turbo',variant:'Bomb Pot'})
 await wait(()=>h.error)
 assert.equal(h.s.launchAt,launchAt)
 assert.ok((await connect(code)).error)
 await wait(()=>clients.slice(0,4).every(w=>w.s.g),7000)
 assert.ok(h.s.now>=launchAt)
 h.error=null
 h.put({...settings,mode:'Turbo',variant:'Bomb Pot'})
 await wait(()=>h.error)
 assert.equal(h.s.rules.mode,'Sit & Go')
 assert.equal(h.s.g.rule,'Pot Limit')
 const opening=clients[h.s.g.turn]
 assert.equal(opening.s.g.legal.max,70)
 opening.error=null
 opening.put({a:'raise',id:h.s.g.id,seq:h.s.g.seq,n:71,variant:'No Limit'})
 await wait(()=>opening.error&&opening.s.stateReply)
 assert.equal(opening.s.g.legal.max,70)
 assert.equal(opening.s.g.rule,'Pot Limit')
 assert.ok((await connect(code)).error)
 h.put({a:'reaction',symbol:'♥'})
 await wait(()=>clients[2].emoji==='♥')
 for(let j=0;j<3;j++){
  const g=h.s.g
  clients[g.turn].put({a:'fold',id:g.id,seq:g.seq})
  await wait(()=>h.s.g.seq>g.seq)
 }
 const g=h.s.g,win=g.result[0].i
 const other=clients[(win+1)%4]
 assert.deepEqual(other.s.g.ps[win].cards,[])
 const reveal={a:'show',id:g.id,hand:g.hand}
 other.error=null;other.put(reveal)
 await wait(()=>other.error)
 assert.deepEqual(other.s.g.ps[win].cards,[])
 clients[win].put(reveal)
 await wait(()=>other.s.g.ps[win].cards.length===2)
 other.put({...reveal,a:'rabbit'})
 await wait(()=>h.s.g.rabbit?.length===5)
 assert.equal(h.s.g.board.length,0)
 const host=await connect()
 const guest=await connect(host.s.code)
 guest.put({a:'ready'});host.put({a:'ready'})
 await wait(()=>host.s.users.every(u=>u.ready))
 guest.put({a:'start'})
 await wait(()=>guest.error)
 assert.ok(!host.s.launchAt&&!host.s.g)
 host.put({...settings,mode:'Turbo',levelMs:120000,late:5,addon:true,variant:'Bomb Pot'})
 await wait(()=>[host,guest].every(w=>w.s.rules.late===5))
 for(const w of [host,guest]){
  assert.equal(w.s.rules.mode,'Turbo')
  assert.equal(w.s.rules.variant,'Bomb Pot')
  assert.ok(w.s.users.every(u=>!u.ready))
  assert.ok(!w.s.launchAt&&!w.s.g)
 }
 guest.put({a:'ready'});host.put({a:'ready'})
 await wait(()=>host.s.users.every(u=>u.ready))
 host.put({a:'start'})
 await wait(()=>host.s.g)
 const newcomer=await connect(host.s.code)
 assert.equal(newcomer.s.g.waiting,true)
 assert.ok(!newcomer.s.g.ps)
 const hand=host.s.g
 assert.equal(hand.board.length,3)
 assert.equal(hand.rule,'Bomb Pot')
 host.put({a:'addon',id:hand.id,hand:1})
 await wait(()=>host.s.g.ps[host.s.me].requested)
 const actor=[host,guest].find(w=>w.s.g.legal)
 actor.put({a:'fold',id:hand.id,seq:hand.seq})
 await wait(()=>newcomer.s.g.hand===2,12000)
 assert.equal(newcomer.s.g.ps.length,3)
 assert.equal(newcomer.s.g.ps.flatMap(p=>p.cards).length,2)
 assert.equal(newcomer.s.g.levelMs,120000)
 assert.equal(newcomer.s.g.pool,80000)
 assert.equal(newcomer.s.g.rule,'Bomb Pot')
 assert.equal(newcomer.s.g.ps.reduce((s,p)=>s+p.total,0),60)
})
