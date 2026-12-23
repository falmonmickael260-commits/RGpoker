const test=require('node:test'),assert=require('node:assert/strict')
const {spawn}=require('node:child_process'),fs=require('node:fs'),{once}=require('node:events')
const WS=require('ws')
const sleep=ms=>new Promise(r=>setTimeout(r,ms))
test('10 clients, reprise, transfert, confidentialité, tournoi',async t=>{
 const dir=fs.mkdtempSync('test-')
 let child
 async function boot(){
 child=spawn(process.execPath,['server.js'],{env:{...process.env,PORT:18977,DATA_DIR:dir}})
 await once(child.stdout,'data')
 }
 t.after(()=>{child.kill();fs.rmSync(dir,{recursive:true,force:true})})
 await boot()
 async function connect(m){
 const w=new WS('ws://localhost:18977')
 w.on('message',d=>{const x=JSON.parse(d);if(x.token)w.token=x.token;else if(x.error)w.error=x.error;else w.s=x})
 w.put=x=>w.send(JSON.stringify(x))
 await once(w,'open');w.put(m);await wait(()=>w.s||w.error);return w
 }
 async function wait(fn){for(let j=0;j<500;j++){if(fn())return;await sleep(5)}assert.fail('timeout '+fn)}
 const c=[await connect({a:'create',name:'P0',skin:0})],code=c[0].s.code
 for(let i=1;i<10;i++)c.push(await connect({a:'join',name:'P'+i,skin:i,code}))
 const tokens=c.map(w=>w.token)
 c[0].close();await wait(()=>c[1].s.host===1)
 c[0]=await connect({a:'resume',code,token:tokens[0]})
 c.forEach(w=>w.put({a:'ready'}));await wait(()=>c[1].s.users.every(u=>u.ready))
 c[1].put({a:'start'});await wait(()=>c.every(w=>w.s.g))
 const cards=c.map((w,i)=>w.s.g.ps[i].cards)
 assert.equal(new Set(cards.flat()).size,20)
 c.forEach(w=>{assert.equal(w.s.g.ps.flatMap(p=>p.cards).length,2);assert.ok(!w.s.g.deck)})
 assert.ok((await connect({a:'resume',code,token:'bad'})).error)
 assert.ok((await connect({a:'join',code,name:'late',skin:1})).error)
 child.kill();await once(child,'exit');await boot()
 for(let i=0;i<10;i++){
 c[i]=await connect({a:'resume',code,token:tokens[i]})
 assert.deepEqual(c[i].s.g.ps[i].cards,cards[i])
 }
 for(let k=0;k<200;k++){
 const g=c[0].s.g
 if(g.phase==='end')break
 if(g.phase==='pause'){await sleep(7700);continue}
 const w=c[g.turn];await wait(()=>w.s.g.seq===g.seq)
 const l=w.s.g.legal
 w.put({a:l.raise?'raise':l.call?'call':'check',n:l.max,id:g.id,seq:g.seq})
 await wait(()=>c[0].s.g.seq!==g.seq)
 }
 assert.equal(c[0].s.g.phase,'end');assert.equal(c[0].s.g.ps.find(p=>p.place===1).stack,100000)
})
