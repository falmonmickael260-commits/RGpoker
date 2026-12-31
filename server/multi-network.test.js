const test=require('node:test'),assert=require('node:assert/strict')
const {spawn}=require('node:child_process'),fs=require('node:fs'),{once}=require('node:events')
const os=require('node:os'),crypto=require('node:crypto'),WS=require('ws')
const sleep=ms=>new Promise(r=>setTimeout(r,ms))
test('deux tables WebSocket, pause, transferts, finale et revanche',async t=>{
 const dir=fs.mkdtempSync(os.tmpdir()+'/rg-multi-'),port=18979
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
 async function wait(fn,ms=5000){
  const end=Date.now()+ms
  while(!fn()){if(Date.now()>end)assert.fail('Timeout '+fn);await sleep(20)}
 }
 let code,auto=false,final=false
 for(let i=0;i<8;i++){
  const w=new WS('ws://127.0.0.1:'+port)
  clients.push(w)
  w.put=m=>w.send(JSON.stringify(m))
  w.on('message',d=>{
   const m=JSON.parse(d)
   if(!m.users)return
   w.s=m
   const g=m.g
   if(!g)return
   assert.equal(m.uid,i)
   assert.equal(!!m.monitor,i===0)
   assert.equal(m.ranks.reduce((s,p)=>s+p.stack,0),160000)
   if(g.phase==='ranking'){assert.ok(!g.ps);return}
   assert.equal(g.ps[m.me].uid,i)
   if(g.phase==='play')assert.equal(g.ps.flatMap(p=>p.cards).length,2)
   if(g.hand>1&&m.ranks.every(row=>row.table<=1))final=true
   if(auto&&g.legal&&w.last!==g.legal.actionId){
    w.last=g.legal.actionId
    w.put({a:g.legal.raise?'raise':g.legal.call?'call':'check',id:g.id,seq:g.seq,n:g.legal.max,actionId:w.last})
   }
  })
  await once(w,'open')
  w.put({a:i?'join':'create',code,ownerKey:i?undefined:key,name:'Guest'+i,skin:i})
  await wait(()=>w.s)
  code=w.s.code
 }
 const host=clients[0]
 host.put({a:'settings',buy:20000,cap:4,locked:false,first:0})
 await wait(()=>clients.every(w=>w.s.cap===4))
 clients.forEach(w=>w.put({a:'ready'}))
 await wait(()=>host.s.users.every(u=>u.ready))
 host.put({a:'start'})
 await wait(()=>clients.every(w=>w.s.g))
 assert.equal(host.s.monitor.length,2)
 host.put({a:'pause',...host.s.control})
 await wait(()=>clients.every(w=>w.s.g.paused))
 auto=true
 host.put({a:'pause',...host.s.control})
 await wait(()=>clients.every(w=>w.s.g.ended),120000)
 assert.ok(final)
 assert.equal(host.s.ranks[0].stack,160000)
 host.put({a:'again'})
 await wait(()=>clients.every(w=>!w.s.g&&w.s.users.length===8))
})
