const WS=require('ws'),assert=require('node:assert/strict')
const url=process.env.URL||'ws://127.0.0.1:8080'
let code,pongs=0,pings=0,closes=0
const peers=[]
async function join(i){
 return new Promise((ok,fail)=>{
 const w=new WS(url)
 peers.push(w)
 w.on('open',()=>w.send(JSON.stringify({a:i?'join':'create',ownerKey:i?undefined:process.env.OWNER_KEY,name:'Test'+i,skin:i,code})))
 w.on('message',d=>{
 const m=JSON.parse(d)
 if(m.error)fail(Error(m.error))
 if(m.token){code=m.code;ok()}
 if(m.pong)pongs++
 if(m.users)w.count=m.users.length
 })
 w.on('ping',()=>pings++)
 w.on('close',()=>closes++)
 w.on('error',fail)
 })
}
;(async()=>{
 for(let i=0;i<10;i++)await join(i)
 const timer=setInterval(()=>peers.slice(0,5).forEach(w=>w.send('{"a":"ping"}')),5000)
 setTimeout(()=>{
 clearInterval(timer)
 console.log({pongs,pings,closes})
 assert.equal(closes,0);assert.ok(pongs>=100&&pings>=70)
 peers.forEach(w=>{assert.equal(w.count,10);w.close()})
 },Number(process.env.SECONDS_TEST||125)*1000)
})()
