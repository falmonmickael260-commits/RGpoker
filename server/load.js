// Local only. Restore seeded sessions so the test measures connections and play.
const fs=require('node:fs'),crypto=require('node:crypto'),os=require('node:os')
const {spawn}=require('node:child_process'),{once}=require('node:events')
const assert=require('node:assert/strict'),WS=require('ws')
const sleep=ms=>new Promise(r=>setTimeout(r,ms))
async function until(fn){
 for(let i=0;i<1200;i++){if(fn())return;await sleep(25)}
 throw Error('timeout '+fn)
}
async function run(n){
 const dir=fs.mkdtempSync(os.tmpdir()+'/rg-load-'),port=19200+n
 const key=String(crypto.randomInt(10000000,100000000)),code='2222'
 const tokens=Array.from({length:n},()=>crypto.randomUUID())
 const users=tokens.map((token,i)=>({name:'Seat'+i,skin:i%12,seat:crypto.randomUUID(),key:crypto.createHash('sha256').update(token).digest('hex')}))
 const ownerProof=crypto.createHmac('sha256',key).update(code+':'+users[0].key).digest('hex')
 fs.writeFileSync(dir+'/2222.json',JSON.stringify({code,ownerProof,host:0,users,buy:20000,cap:6,chat:[],saved:Date.now()}))
 const child=spawn(process.execPath,['server.js'],{env:{...process.env,PORT:port,OWNER_KEY:key,DATA_DIR:dir},stdio:['ignore','pipe','inherit']})
 const clients=[]
 let bytes=0,frames=0
 try{
  await once(child.stdout,'data')
  for(let i=0;i<n;i++){
   if(i===75)await sleep(10100)
   const w=new WS('ws://127.0.0.1:'+port)
   clients.push(w)
   w.put=data=>w.send(JSON.stringify(data))
   w.on('message',d=>{
    const m=JSON.parse(d)
    bytes+=d.length;frames++
    assert.ok(!m.error,m.error)
    if(m.users)w.s=m
    if(m.g?.phase==='play'){
     assert.equal(m.g.ps[m.me].uid,i)
     assert.equal(m.g.ps.flatMap(p=>p.cards).length,2)
     assert.ok(!m.g.deck&&!m.g.tables)
    }
   })
   await once(w,'open')
   w.put({a:'resume',code,token:tokens[i]})
  }
  await until(()=>clients.every(w=>w.s))
  clients.forEach(w=>w.put({a:'ready'}))
  await until(()=>clients.every(w=>w.s.users.every(u=>u.ready)))
  const t=Date.now()
  clients[0].put({a:'start'})
  await until(()=>clients.every(w=>w.s.g?.phase==='play'))
  const actors=clients.filter(w=>w.s.g.legal)
  assert.equal(actors.length,Math.ceil(n/6))
  for(const w of actors){
   const g=w.s.g
   w.put({id:g.id,seq:g.seq,a:'raise',n:g.legal.max,actionId:g.legal.actionId})
  }
  await until(()=>clients.every(w=>w.s.g.seq>1))
  const ms=Date.now()-t
  const drops=actors.slice()
  drops.forEach(w=>w.terminate())
  await until(()=>clients.filter(w=>!drops.includes(w)).every(w=>!w.s.g.paused&&w.s.users.every((u,i)=>w.s.g.ps[i].stack||!u.on)))
  assert.equal(clients.find(w=>!drops.includes(w)).s.ranks.reduce((s,p)=>s+p.stack,0),n*20000)
  console.log({n,ms,frames,bytes})
 }finally{
  clients.forEach(w=>w.terminate())
  child.kill()
  if(child.exitCode===null&&!child.signalCode)await once(child,'exit')
  fs.rmSync(dir,{recursive:true,force:true})
 }
}
;(async()=>{for(const n of [10,25,50,100])await run(n)})()
