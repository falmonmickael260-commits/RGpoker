const WS=require('ws'),assert=require('node:assert/strict')
const {execFileSync}=require('node:child_process')
const addr=process.env.URL||'ws://127.0.0.1:18082'
async function open(m){
 return new Promise((ok,fail)=>{
 const w=new WS(addr)
 w.on('error',fail)
 w.sendMsg=x=>w.send(JSON.stringify(x))
 w.on('open',()=>w.sendMsg(m))
 w.on('message',d=>{
 const x=JSON.parse(d)
 if(x.error)fail(Error(x.error))
 if(x.token)w.token=x.token
 if(x.users){w.s=x;ok(w)}
 })
 })
}
const wait=ms=>new Promise(r=>setTimeout(r,ms))
;(async()=>{
 const a=await open({a:'create',ownerKey:process.env.OWNER_KEY,name:'A',skin:1})
 const code=a.s.code,b=await open({a:'join',name:'B',skin:2,code})
 a.sendMsg({a:'ready'});b.sendMsg({a:'ready'});await wait(250)
 a.sendMsg({a:'start'});await wait(300)
 assert.ok(a.s.g)
 execFileSync('docker',['restart','-t','1',process.env.CONTAINER||'royale-qa'])
 await wait(1200)
 for(const w of [a,b]){
 const r=await open({a:'resume',code,token:w.token})
 assert.deepEqual(r.s.g.ps,w.s.g.ps)
 assert.equal(r.s.g.turn,w.s.g.turn)
 r.close()
 }
 console.log('Docker volume restart OK')
})()
