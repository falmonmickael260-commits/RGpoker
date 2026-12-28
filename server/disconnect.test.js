test('a disconnect does not pause the tournament and the hand keeps progressing',async t=>{
 const dir=fs.mkdtempSync('rgpoker-disconnect-')
 const ownerKey=String(require('node:crypto').randomInt(10000000,100000000))
 const child=spawn(process.execPath,['server.js'],{env:{...process.env,OWNER_KEY:ownerKey,PORT:18978,DATA_DIR:dir}})
 const clients=[]
 t.after(async()=>{
  for(const w of clients)if(w.readyState===WS.OPEN)w.close()
  if(!child.killed){child.kill();await once(child,'exit').catch(()=>{})}
  fs.rmSync(dir,{recursive:true,force:true})
 })
 await once(child.stdout,'data')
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
 const owner=await connect({a:'create',ownerKey,name:'Hote',skin:0})
 const guest=await connect({a:'join',code:owner.s.code,name:'Invite',skin:1})
 owner.send(JSON.stringify({a:'ready'}))
 guest.send(JSON.stringify({a:'ready'}))
 await wait(()=>owner.s.users.every(u=>u.ready)&&guest.s.users.every(u=>u.ready))
 owner.send(JSON.stringify({a:'start'}))
 await wait(()=>owner.s.g&&guest.s.g)
 const hand=owner.s.g.id
 guest.close()
 await wait(()=>owner.s.users[1].on===false)
 assert.equal(owner.s.g.paused,undefined,'disconnect must not pause the tournament')
 assert.equal(owner.s.g.disconnectPauseUntil,undefined,'disconnect must not create an automatic pause')
 await sleep(1500)
 assert.equal(owner.s.g.paused,undefined,'the tournament remains unpaused while the player is offline')
 assert.equal(owner.s.g.id,hand,'the same hand must remain active')
})
test('the host can expel an unready lobby guest without locking the lobby',async t=>{
 const dir=fs.mkdtempSync('rgpoker-expel-')
 const ownerKey=String(require('node:crypto').randomInt(10000000,100000000))
 const child=spawn(process.execPath,['server.js'],{env:{...process.env,OWNER_KEY:ownerKey,PORT:18979,DATA_DIR:dir}})
 const clients=[]
 t.after(async()=>{
  for(const w of clients)if(w.readyState===WS.OPEN)w.close()
  if(!child.killed){child.kill();await once(child,'exit').catch(()=>{})}
  fs.rmSync(dir,{recursive:true,force:true})
 })
 await once(child.stdout,'data')
 async function wait(fn,ms=5000){
  const end=Date.now()+ms
  while(!fn()){
   if(Date.now()>end)assert.fail('timeout waiting for lobby update')
   await sleep(20)
  }
 }
 async function connect(message){
  const w=new WS('ws://localhost:18979')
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
 const owner=await connect({a:'create',ownerKey,name:'Hote',skin:0})
 const guest=await connect({a:'join',code:owner.s.code,name:'Invite',skin:1})
 await wait(()=>owner.s.users.length===2)
 const seat=owner.s.users[1].seat
 owner.send(JSON.stringify({a:'remove',seat}))
 await wait(()=>owner.s.users.length===1)
 await wait(()=>guest.error==='Accès retiré')
 assert.equal(owner.s.locked,false,'expelling a guest must not close new entries')
 const replacement=await connect({a:'join',code:owner.s.code,name:'Nouveau',skin:2})
 assert.equal(replacement.s.users.length,2,'a new guest can join after an expulsion')
})
