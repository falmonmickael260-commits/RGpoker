const test=require('node:test'),assert=require('node:assert/strict')
const {spawn}=require('node:child_process'),fs=require('node:fs'),{once}=require('node:events')
const WS=require('ws')
const sleep=ms=>new Promise(r=>setTimeout(r,ms))
test('10 clients, reprise, propriétaire exclusif, confidentialité, tournoi',async t=>{
 const dir=fs.mkdtempSync('test-')
 const key=String(require('crypto').randomInt(10000000,100000000))
 // A damaged saved room must not prevent other rooms from starting.
 fs.writeFileSync(dir+'/0000.json','{broken')
 let child
 async function boot(){
 child=spawn(process.execPath,['server.js'],{env:{...process.env,OWNER_KEY:key,PORT:18977,DATA_DIR:dir}})
 await once(child.stdout,'data')
 }
 t.after(()=>{child.kill();fs.rmSync(dir,{recursive:true,force:true})})
 await boot()
 async function connect(m){
 const w=new WS('ws://localhost:18977')
 w.on('message',d=>{const x=JSON.parse(d);if(x.token)w.token=x.token;else if(x.error)w.error=x.error;else if(x.pong)w.pong=x;else{w.s=x;w.snapshots=(w.snapshots||0)+1}})
 w.put=x=>w.send(JSON.stringify(x))
 await once(w,'open');w.put(m);await wait(()=>w.s||w.error);return w
 }
 async function wait(fn){for(let j=0;j<500;j++){if(fn())return;await sleep(5)}assert.fail('timeout '+fn)}
 for(const ownerKey of [undefined,'incorrect',123]){
  assert.ok((await connect({a:'create',ownerKey,name:'P0',skin:0})).error)
 }
 const c=[await connect({a:'create',ownerKey:key,name:'P0',skin:0})],code=c[0].s.code
 assert.match(code,/^\d{4}$/)
 assert.notEqual(code,'0000')
 assert.equal(fs.readFileSync(dir+'/0000.json','utf8'),'{broken')
 const extra=await connect({a:'join',code,name:'Invité',skin:5})
 extra.put({a:'ready'})
 await wait(()=>c[0].s.users[1].ready)
 c[0].put({a:'remove',seat:extra.s.users[1].seat})
 await wait(()=>c[0].error)
 assert.match(c[0].error,/déjà prêt/)
 assert.equal(c[0].s.users.length,2)
 c[0].error=null
 extra.put({a:'ready'})
 await wait(()=>!c[0].s.users[1].ready)
 const opts={a:'settings',buy:5000,first:1,locked:true}
 extra.put(opts);await wait(()=>extra.error)
 assert.equal(extra.s.buy,20000)
 c[0].put(opts);await wait(()=>extra.s.locked)
 assert.equal(extra.s.buy,5000)
 assert.ok((await connect({a:'join',code,name:'Autre',skin:6})).error)
 c[0].put({a:'remove',seat:extra.s.users[1].seat})
 await wait(()=>c[0].s.users.length===1)
 assert.ok((await connect({a:'resume',code,token:extra.token})).error)
 c[0].put({a:'settings',buy:10000,first:0,locked:false})
 await wait(()=>!c[0].s.locked)
 const inactive=await connect({a:'join',code,name:'Inactif',skin:1})
 c[0].put({a:'remove',seat:inactive.s.users[1].seat})
 await wait(()=>c[0].s.users.length===1&&inactive.error)
 assert.equal(c[0].s.locked,false)
 for(let i=1;i<10;i++)c.push(await connect({a:'join',name:'P'+i,skin:i,code}))
 const tokens=c.map(w=>w.token)
 c[0].close();await wait(()=>!c[1].s.users[0].on)
 assert.equal(c[1].s.host,0)
 assert.ok(!JSON.stringify(c[1].s).includes(key))
 c[0]=await connect({a:'resume',code,token:tokens[0]})
 c.forEach(w=>w.put({a:'ready'}));await wait(()=>c[1].s.users.every(u=>u.ready))
 c[1].put({a:'start'});await wait(()=>c[1].error)
 assert.ok(!c[1].s.g)
 c[0].put({a:'start'});await wait(()=>c.every(w=>w.s.g))
 const first=c[0].s.g
 // A stale blind level must receive both a heartbeat ack and a fresh snapshot.
 const snapshotsBeforePing=c[0].snapshots
 c[0].pong=null
 c[0].put({a:'ping',level:-1,echo:12345})
 await wait(()=>c[0].pong?.echo===12345&&c[0].snapshots>snapshotsBeforePing)
 assert.ok(c[0].pong.pong>0)
 assert.equal(c[0].s.g.id,first.id)
 c[0].pong=null
 c[0].put({a:'ping',level:first.levelNow,echo:67890})
 await wait(()=>c[0].pong?.echo===67890)
 const pause={a:'pause',id:first.id,seq:first.seq}
 c[1].error=null;c[1].put(pause);await wait(()=>c[1].error)
 assert.ok(!c[1].s.g.paused)
 c[0].put(pause)
 await wait(()=>c.every(w=>w.s.g.paused))
 const current=c[first.turn]
 current.error=null
 current.put({a:'fold',id:first.id,seq:current.s.g.seq})
 await wait(()=>current.error)
 assert.ok(!current.s.g.legal)
 c[0].put({...pause,seq:c[0].s.g.seq})
 await wait(()=>c.every(w=>!w.s.g.paused))
 assert.ok(c[0].s.g.until>first.until)
 // A stale action sends an authoritative state back, rather than leaving
 // the player looking at the old turn. Repeated bets can never debit twice.
 const turn=c[0].s.g.turn, bettor=c[turn],before=bettor.s.g
 const raise={actionId:before.legal.actionId,a:'raise',n:before.legal.min,id:before.id,seq:before.seq}
 assert.ok(before.legal.raise)
 bettor.error=null
 bettor.put({...raise,seq:before.seq-1})
 await wait(()=>bettor.error&&bettor.s.stateReply)
 assert.equal(bettor.s.g.seq,before.seq)
 assert.equal(bettor.s.g.turn,turn)
 const oldStack=before.ps[turn].stack,oldBet=before.ps[turn].bet
 bettor.error=null
 bettor.put(raise)
 bettor.put(raise)
 await wait(()=>bettor.error&&bettor.s.stateReply&&c.every(w=>w.s.g.seq>before.seq))
 assert.notEqual(bettor.s.g.turn,turn)
 assert.equal(bettor.s.ack,before.id+':'+before.seq)
 assert.equal(bettor.s.g.ps[turn].stack,oldStack-(raise.n-oldBet))
 const snapshots=bettor.snapshots
 bettor.put({a:'state'})
 await wait(()=>bettor.snapshots>snapshots&&bettor.s.stateReply)
 assert.equal(bettor.s.g.seq,before.seq+1)
 const cards=c.map((w,i)=>w.s.g.ps[i].cards)
 assert.equal(new Set(cards.flat()).size,20)
 c.forEach(w=>{assert.equal(w.s.g.ps.flatMap(p=>p.cards).length,2);assert.ok(!w.s.g.deck)})
 assert.ok((await connect({a:'resume',code,token:'bad'})).error)
 assert.ok((await connect({a:'join',code,name:'late',skin:1})).error)
 c[2].close();await wait(()=>!c[0].s.users[2].on)
 assert.ok((await connect({a:'join',code,name:'P2',skin:2})).error)
 assert.ok((await connect({a:'resume',code,name:'P2'})).error)
 c[2]=await connect({a:'resume',code,token:tokens[2]})
 assert.deepEqual(c[2].s.g.ps[2].cards,cards[2])
 if(c[0].s.g.turn===0){
  const g=c[0].s.g
  c[0].put({a:g.legal.call?'call':'check',seq:g.seq,id:g.id})
  await wait(()=>c[0].s.g.turn!==0)
 }
 c[0].close();await wait(()=>c.slice(1).every(w=>!w.s.users[0].on))
 const g=c[1].s.g
 assert.equal(c[1].s.host,0)
 const acting=c[g.turn]
 acting.put({a:acting.s.g.legal.call?'call':'check',seq:g.seq,id:g.id})
 await wait(()=>c[1].s.g.seq>g.seq)
 child.kill();await once(child,'exit');await boot()
 for(let i=0;i<10;i++){
 c[i]=await connect({a:'resume',code,token:tokens[i]})
 assert.deepEqual(c[i].s.g.ps[i].cards,cards[i])
 }
 async function waitLong(seq){for(let j=0;j<220;j++){if(c[0].s.g.seq!==seq||c[0].s.g.phase==='end')return;await sleep(50)}assert.fail('stalled')}
 for(let k=0;k<200;k++){
 const g=c[0].s.g
 if(g.phase==='end')break
 if(g.phase!=='play'){await waitLong(g.seq);continue}
 const w=c[g.turn];await wait(()=>w.s.g.seq===g.seq)
 const l=w.s.g.legal
 w.put({a:l.raise?'raise':l.call?'call':'check',n:l.max,id:g.id,seq:g.seq})
 await wait(()=>c[0].s.g.seq!==g.seq)
 }
 c[1].error=null
 c[1].put({a:'again'});await wait(()=>c[1].error)
 assert.equal(c[0].s.g.phase,'end');assert.equal(c[0].s.g.ps.find(p=>p.place===1).stack,100000)
})
