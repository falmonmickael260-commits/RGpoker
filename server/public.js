// Explicit projection. Never include a game, session or player object by reference.
function publicTable(g){
 return {
  hand:g.hand,rule:g.rule,board:[...g.board],bb:g.bb,pot:g.ps.reduce((n,p)=>n+p.total,0),
  lines:g.log.slice(-4),turn:g.turn,phase:g.phase,paused:!!g.paused,
  players:g.ps.map(({name,stack,bet,status,fold})=>({name,stack,bet,status,fold}))
 }
}
const views=new Map()
function observe(w,r){
 if(!r?.g||r.delay==null||r.g.phase==='end')return false
 let v=views.get(r)
 if(!v){v={listeners:new Set(),queue:[]};views.set(r,v)}
 v.listeners.add(w)
 w.once('close',()=>{v.listeners.delete(w);if(!v.listeners.size)views.delete(r)})
 w.send(JSON.stringify({watch:[],delay:r.delay}))
 return true
}
function stream(rooms,now){
 for(const [r,v] of views){
  if(rooms.get(r.code)!==r||!r.g||r.delay==null||v.id&&v.id!==r.g.id){
   for(const w of v.listeners)w.close()
   views.delete(r);continue
  }
  v.id=r.g.id
  v.queue.push({at:now+r.delay*1000,data:JSON.stringify({watch:(r.g.tables||[r.g]).map(publicTable),delay:r.delay,ended:r.g.phase==='end',winner:r.g.winner||r.g.ps?.find(p=>p.place===1)?.name})})
  while(v.queue[0]?.at<=now){
   const {data}=v.queue.shift()
   for(const w of v.listeners)if(w.readyState===1){
    if(w.bufferedAmount>524288)w.terminate()
    else w.send(data)
   }
  }
 }
}
module.exports={publicTable,observe,stream}
