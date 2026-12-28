const test=require('node:test')
const assert=require('node:assert/strict')
const {spawn}=require('node:child_process')
const fs=require('node:fs')
const {once}=require('node:events')
const WS=require('ws')
const sleep=ms=>new Promise(resolve=>setTimeout(resolve,ms))

test('a disconnect pauses the tournament, resumes on return, and expires after the grace period',async t=>{
 const dir=fs.mkdtempSync('rgpoker-disconnect-')
 const ownerKey=String(require('node:crypto').randomInt(10000000,100000000))
 let child
 async function boot(){
  child=spawn(process.execPath,['server.js'],{env:{...process.env,OWNER_KEY:ownerKey,PORT:18978,DATA_DIR:dir,DISCONNECT_GRACE_MS:'1200'}})
  await once(child.stdout,'data')
 }
 t.after(async()=>{
  for(const w of clients)if(w.readyState===WS.OPEN)w.close()
  if(child&&!child.killed){child.kill();await once(child,'exit').catch(()=>{})}
  fs.rmSync(dir,{recursive:true,force:true})
 })
 const clients=[]
 async function wait(fn,ms=5000){
  const end=Date.now()+ms
  while(!fn()){
   if(Date.now()>end)assert.fail('timeout waiting for server state')
   await sleep(20)
  }
 }
 async function connect(message){
  const w=new WS('ws://localhost:18978')
  clients.push(w)
  w.on('message',raw=>{
   const x=JSON.parse(raw)
   if(x.token)w.token=x.token
   if(x.error)w.error=x.error
   if(x.users)w.s=x
  })
  await once(w,'open')
  w.send(JSON.stringify(message))
  await wait(()=>w.s||w.error)
  assert.equal(w.error,undefined,w.error)
  return w
 }
 await boot()
 const owner=await connect({a:'create',ownerKey,name:'Hote',skin:0})
 const guest=await connect({a:'join',code:owner.s.code,name:'Invite',skin:1})
 owner.send(JSON.stringify({a:'ready'}))
 guest.send(JSON.stringify({a:'ready'}))
 await wait(()=>owner.s.users.every(u=>u.ready)&&guest.s.users.every(u=>u.ready))
 owner.send(JSON.stringify({a:'start'}))
 await wait(()=>owner.s.g&&guest.s.g)
 const hand=owner.s.g.id
 const originalUntil=owner.s.g.until

 guest.close()
 await wait(()=>owner.s.g?.disconnectPauseUntil&&owner.s.g.paused)
 const firstPauseUntil=owner.s.g.disconnectPauseUntil
 assert.ok(firstPauseUntil>Date.now())
 assert.equal(owner.s.g.id,hand)

 const returned=await connect({a:'resume',code:owner.s.code,token:guest.token})
 await wait(()=>owner.s.g&&!owner.s.g.disconnectPauseUntil&&!owner.s.g.paused&&returned.s.g&&!returned.s.g.paused)
 assert.equal(owner.s.g.id,hand)
 assert.equal(owner.s.g.turn,returned.s.g.turn)
 assert.ok(owner.s.g.until>originalUntil,'the action deadline must be extended by the pause duration')

 returned.close()
 await wait(()=>owner.s.g?.disconnectPauseUntil&&owner.s.g.paused)
 await wait(()=>owner.s.g&&!owner.s.g.disconnectPauseUntil&&!owner.s.g.paused,4000)
 assert.equal(owner.s.g.id,hand,'grace-period expiry must not restart or discard the hand')
})
