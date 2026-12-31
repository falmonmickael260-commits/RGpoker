const test=require('node:test'),assert=require('node:assert/strict')
const {spawn}=require('node:child_process'),fs=require('node:fs'),{once}=require('node:events')
const os=require('node:os'),crypto=require('node:crypto'),WS=require('ws')
const {game}=require('./engine')
test('historique compact, ancien client, reprise et resynchronisation complète',async t=>{
 const dir=fs.mkdtempSync(os.tmpdir()+'/rg-history-')
 const tokens=[crypto.randomUUID(),crypto.randomUUID()]
 const users=tokens.map((token,i)=>({name:'J'+i,skin:i,key:crypto.createHash('sha256').update(token).digest('hex')}))
 const g=game(users,Date.now())
 g.id=crypto.randomUUID()
 g.hand=13
 g.history=Array.from({length:12},(_,i)=>({hand:12-i,actions:Array.from({length:18},()=>({i:0,a:'call',street:0,amount:20})),revealed:[[],[]]}))
 fs.writeFileSync(dir+'/9999.json',JSON.stringify({users,code:'9999',chat:[],g}))
 const child=spawn(process.execPath,['server.js'],{env:{...process.env,PORT:'19164',DATA_DIR:dir}})
 const clients=[]
 t.after(async()=>{
  for(const w of clients)w.terminate()
  child.kill()
  if(child.exitCode===null&&!child.signalCode)await once(child,'exit')
  fs.rmSync(dir,{recursive:true,force:true})
 })
 await once(child.stdout,'data')
 async function recv(w){
  const [raw]=await once(w,'message',{signal:AbortSignal.timeout(3000)})
  const m=JSON.parse(raw)
  assert.equal(m.g.ps.flatMap(p=>p.cards).length,2)
  assert.ok(!m.g.deck)
  return m
 }
 async function resume(i,reuseHistory){
  const w=new WS('ws://127.0.0.1:19164')
  clients.push(w)
  await once(w,'open')
  w.send(JSON.stringify({a:'resume',code:'9999',token:tokens[i],reuseHistory}))
  const initial=await recv(w)
  assert.deepEqual(initial.g.history,g.history)
  return w
 }
 const a=await resume(0,true)
 const next=recv(a)
 const b=await resume(1,false)
 const partial=await next
 assert.equal(partial.reuseHistory,true)
 assert.equal(partial.g.history,undefined)
 const both=Promise.all([recv(a),recv(b)])
 const acting=[a,b][g.turn]
 acting.send(JSON.stringify({a:'call',seq:g.seq,id:g.id}))
 const [small,legacy]=await both
 assert.equal(small.reuseHistory,true)
 assert.deepEqual(legacy.g.history,g.history)
 assert.ok(JSON.stringify(small).length<JSON.stringify(legacy).length/2)
 const repair=recv(a)
 a.send(JSON.stringify({a:'state'}))
 const full=await repair
 assert.equal(full.stateReply,true)
 assert.deepEqual(full.g.history,g.history)
 console.log('Octets du même siège',Buffer.byteLength(JSON.stringify(small)),Buffer.byteLength(JSON.stringify(full)))
 await resume(0,true)
})
