const {randomInt}=require('node:crypto')
const {equity}=require('./equity')
const ranks='23456789TJQKA', names=['Carte haute','Paire','Double paire','Brelan','Quinte','Couleur','Full','Carré','Quinte flush','Quinte flush royale']
const levels=[10,20,30,50,75,100,150,200,300,400,500,750,1000,1500,2000,3000,5000,7500,10000,15000]
const blind=i=>levels[i]??Math.min(500000,Math.round(15*1.5**(i-19))*1000)
function deck(){
 const d=[...ranks].flatMap(r=>[...'shdc'].map(s=>r+s))
 for(let i=51;i;i--){const j=randomInt(i+1);[d[i],d[j]]=[d[j],d[i]]}
 return d
}
function five(cards){
 const counts={}
 for(const c of cards){const v=ranks.indexOf(c[0])+2;counts[v]=(counts[v]||0)+1}
 const a=Object.keys(counts).map(Number).sort((x,y)=>counts[y]-counts[x]||y-x)
 const flush=cards.every(c=>c[1]===cards[0][1])
 if(a.join()==='14,5,4,3,2')a.push(a.shift())
 const straight=a.length===5&&a[0]-a[3]===3&&(a[4]===a[0]-4||a[4]===14)
 const m=counts[a[0]],n=counts[a[1]]
 const type=straight&&flush?(a[0]===14?9:8):m===4?7:m===3&&n===2?6:flush?5:straight?4:m===3?3:n===2?2:m===2?1:0
 return {cards,name:names[type],score:[0,1,2,3,4].reduce((s,i)=>s*15+(a[i]||0),type)}
}
function best(cs){
 if(cs.length===5)return five(cs)
 if(cs.length===6)return cs.map((_,i)=>five(cs.filter((_,k)=>k!==i))).sort((a,b)=>b.score-a.score)[0]
 let b={score:-1}
 for(let i=0;i<7;i++)for(let j=0;j<i;j++){
  const h=five(cs.filter((_,k)=>k!==i&&k!==j))
  if(h.score>b.score)b=h
 }
 return b
}
function game(users,now=Date.now(),{buy=20000,first=0}={}){
 const ps=users.map((u,i)=>({i,name:u.name,skin:u.skin,stack:buy,played:0,won:0,big:0,high:0,comb:'—',place:0}))
 const g={ps,buy,first,history:[],start:now,hand:0,d:randomInt(ps.length),log:[],seq:0}
 deal(g,now)
 return g
}
function next(g,i,ok){
 for(let k=0;k<g.ps.length;k++){i=(i+1)%g.ps.length;if(ok(g.ps[i]))return i}
 return -1
}
function pay(p,n){
 const x=Math.min(p.stack,n)
 p.stack-=x;p.bet+=x;p.total+=x
 if(!p.stack)p.status='Tapis'
}
const active=p=>!p.fold&&p.stack>0
function deal(g,now){
 const {ps}=g
 delete g.equity
 g.level=(g.first||0)+Math.floor((now-g.start)/240000)
 g.bb=2*blind(g.level)
 g.deck=deck();g.board=[];g.result=[];g.hand++;g.phase='play';g.seq++
 for(const p of ps){
  Object.assign(p,{initial:p.stack,fold:!p.stack,total:0,bet:0,last:null,status:'',cards:[]})
  if(p.stack)p.played++
 }
 const alive=p=>p.stack>0
 const heads=ps.filter(alive).length===2
 if(g.hand>1){
  if(heads){g.bbSeat=next(g,g.bbSeat,alive);g.d=next(g,g.bbSeat,alive)}
  else g.d=next(g,g.d,alive)
 }
 g.sbSeat=heads?g.d:next(g,g.d,alive)
 g.bbSeat=next(g,g.sbSeat,alive)
 for(let k=0;k<2;k++)for(let j=1;j<=ps.length;j++){
  const p=ps[(g.d+j)%ps.length];if(p.stack)p.cards.push(g.deck.pop())
 }
 pay(ps[g.sbSeat],g.bb/2);pay(ps[g.bbSeat],g.bb)
 g.price=g.step=g.bb
 g.log.push('Main '+g.hand+' • '+g.bb/2+' / '+g.bb)
 advance(g,g.bbSeat,now)
}
function advance(g,i,now){
 const {ps}=g
 while(true){
  const left=ps.filter(p=>!p.fold)
  if(left.length===1)return settle(g,now)
  const many=ps.filter(active).length>1
  if(!many)g.price=Math.max(...left.map(p=>p.bet))
  g.turn=next(g,i,p=>active(p)&&(p.bet<g.price||many&&p.last===null))
  if(g.turn>=0){g.until=now+30000;return}
  if(g.board.length===5)return settle(g,now)
  if(!many){
   g.phase='runout';g.until=now+1900
   g.equity=equity(left,g.board)
   return
  }
  g.deck.pop()
  g.board.push(...g.deck.splice(0,g.board.length?1:3))
  for(const p of ps){p.bet=0;p.last=null;if(active(p))p.status=''}
  g.price=0;g.step=g.bb;i=g.d
 }
}
function legal(g){
 const p=g.ps[g.turn],max=p.stack+p.bet
 const min=g.price+g.step
 const raise=max>g.price&&(p.last===null||g.price-p.last>=g.step)&&g.ps.some(q=>q!==p&&active(q)&&q.stack+q.bet>g.price)
 return {call:Math.min(p.stack,g.price-p.bet),raise,min:Math.min(min,max),max}
}
function act(g,i,seq,a,n,now=Date.now(),timeout=false){
 if(g.paused||g.phase!=='play'||g.turn!==i||g.seq!==seq||!timeout&&now>=g.until)return false
 const p=g.ps[i],l=legal(g)
 if(a==='fold'){p.fold=true;p.status='Fold'}
 else if(a===(l.call?'call':'check')){p.status=l.call?'Call':'Check';pay(p,l.call)}
 else if(a==='raise'&&l.raise&&Number.isSafeInteger(n)&&n>=l.min&&n<=l.max){
  p.status=g.price?'Raise':'Bet'
  pay(p,n-p.bet);g.step=Math.max(g.step,n-g.price);g.price=n
 }else return false
 p.last=g.price;g.seq++
 g.log.push(p.name+' · '+p.status+' '+p.bet)
 g.log=g.log.slice(-12)
 advance(g,i,now)
 return true
}
function pots(ps){
 let prev=0,out=[]
 for(const x of [...new Set(ps.map(p=>p.total))].sort((a,b)=>a-b)){
  if(!x)continue
  const contributors=ps.filter(p=>p.total>=x),size=(x-prev)*contributors.length
  prev=x
  const ids=contributors.filter(p=>!p.fold).map(p=>p.i)
  const refund=contributors.length===1
  if(refund)ids.splice(0,ids.length,contributors[0].i)
  const last=out.at(-1)
  if(last&&!refund&&last.ids.join()===ids.join())last.size+=size
  else out.push({size,ids,refund})
 }
 return out
}
function settle(g,now){
 const {ps,board}=g
 delete g.equity
 g.turn=-1;g.phase='pause';g.until=now+7500
 const show=ps.filter(p=>!p.fold).length>1
 const hands=ps.map(p=>{
  if(p.fold||!show)return null
  const h=best([...board,...p.cards])
  if(h.score>p.high){p.high=h.score;p.comb=h.name}
  return h
 })
 const winners=new Set()
 g.result=[]
 for(const {size,ids,refund} of pots(ps)){
  if(refund){ps[ids[0]].stack+=size;continue}
  const top=Math.max(...ids.map(i=>hands[i]?.score||0))
  const order=i=>(i-g.d-1+ps.length)%ps.length
  const win=ids.filter(i=>(hands[i]?.score||0)===top).sort((a,b)=>order(a)-order(b))
  win.forEach((i,j)=>{
   const amount=Math.floor(size/win.length)+Number(j<size%win.length)
   const p=ps[i];p.stack+=amount;p.big=Math.max(p.big,size);winners.add(i)
   g.result.push({i,amount,name:hands[i]?.name||'Sans opposition',cards:hands[i]?.cards||[]})
   g.log.push(p.name+' +'+amount)
  })
 }
 g.history=[{hand:g.hand,board:[...board],results:g.result.map(({i,amount,name})=>({i,amount,name}))},...(g.history||[])].slice(0,12)
 for(const i of winners)ps[i].won++
 const gone=ps.filter(p=>p.initial&&!p.stack).sort((a,b)=>a.initial-b.initial)
 let count=ps.filter(p=>p.initial).length
 for(const p of gone){p.place=count--;p.seconds=Math.floor((now-g.start)/1000)}
 for(const p of ps){p.total=p.bet=0}
 if(ps.reduce((s,p)=>s+p.stack,0)!==ps.length*(g.buy||20000))throw Error('Conservation')
 if(count===1){
  g.phase='end'
  const p=ps.find(p=>p.stack);p.place=1;p.seconds=Math.floor((now-g.start)/1000)
 }
}
// Release an automatic break stored by an older server without changing the
// time already spent in the break, the current hand, or a manual pause.
function clearLegacyBreak(g,now){
 if(!g.breakUntil)return false
 const elapsed=Math.max(0,Math.min(now,g.breakUntil)-g.paused)
 g.start+=elapsed
 g.until+=elapsed
 delete g.breakUntil
 delete g.paused
 delete g.breakTaken
 g.log.push('Reprise du tournoi')
 g.seq++
 return true
}
// Remove automatic disconnect-pause state left by older server versions.
function clearLegacyDisconnectPause(g,now){
 if(!Object.prototype.hasOwnProperty.call(g,'disconnectPauseUntil'))return false
 const pausedAt=Number(g.paused)
 if(Number.isFinite(pausedAt)&&pausedAt>0){
  const elapsed=Math.max(0,now-pausedAt)
  g.start+=elapsed
  g.until+=elapsed
 }
 delete g.disconnectPauseUntil
 delete g.paused
 g.seq++
 g.log.push('Reprise automatique supprimée')
 return true
}
function pause(g,now){
 if(g.phase==='end'||g.breakUntil)return false
 if(g.paused){
  const elapsed=now-g.paused
  g.start+=elapsed
  g.until+=elapsed
  delete g.paused
 }else{
  if(now>=g.until)return false
  g.paused=now
 }
 g.seq++
 return true
}
function tick(g,now){
 if(clearLegacyBreak(g,now))return true
 if(g.paused||now<g.until)return false
 if(g.phase==='runout'){
  g.deck.pop()
  g.board.push(...g.deck.splice(0,g.board.length?1:3))
  for(const p of g.ps)p.bet=0
  g.seq++
  advance(g,g.d,now)
  return true
 }
 if(g.phase==='pause'){deal(g,now);return true}
 if(g.phase==='play')return act(g,g.turn,g.seq,legal(g).call?'fold':'check',0,now,true)
 return false
}
module.exports={clearLegacyBreak,clearLegacyDisconnectPause,pause,game,act,legal,tick,pots,deck,five,best,blind,settle,deal}
