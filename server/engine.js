const {MAX_SEATS,handRule}=require('./options')
const {randomInt}=require('node:crypto')
const {odds}=require('./equity')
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
function player(u,i,buy,bank){
 return {i,name:u.name,skin:u.skin,stack:buy,bank,played:0,won:0,big:0,high:0,comb:'—',place:0}
}
function game(users,now=Date.now(),{buy=20000,first=0,turnMs=30000,bankMs=30000,levelMs=240000,mode='Classique',variant='No Limit'}={}){
 const ps=users.map((u,i)=>player(u,i,buy,bankMs))
 const g={ps,buy,first,turnMs,levelMs,mode,variant,history:[],start:now,hand:0,d:randomInt(ps.length),log:[],seq:0}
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
 if(ps.length>MAX_SEATS)throw new RangeError('Trop de joueurs à la table')
 delete g.equity;delete g.win;delete g.tie;delete g.cases
 g.level=(g.first||0)+Math.floor((now-g.start)/(g.levelMs||240000))
 g.bb=2*blind(g.level)
 delete g.rabbit;delete g.shown
 g.actions=[];g.raises=0
 g.deck=deck();g.board=[];g.result=[];g.hand++;g.phase='play';g.seq++
 g.rule=handRule(g.variant,g.hand)
 for(const p of ps){
  Object.assign(p,{entered:false,raised:false,opportunity:false,initial:p.stack,fold:!p.stack,total:0,bet:0,last:null,status:'',cards:[]})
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
 g.log.push('Main '+g.hand+' • '+g.rule+(g.rule==='Bomb Pot'?' • ante '+g.bb:' • '+g.bb/2+' / '+g.bb))
 if(g.rule==='Bomb Pot'){
  // Keep the blind positions for the next rotation. Antes are dead money.
  for(const p of ps)if(!p.fold){
   pay(p,g.bb)
   g.actions.push({i:p.i,street:0,a:'Ante',amount:p.bet})
   p.bet=0
  }
  g.price=0;g.step=g.bb
  revealStreet(g)
  return advance(g,g.d,now)
 }
 pay(ps[g.sbSeat],g.bb/2);pay(ps[g.bbSeat],g.bb)
 for(const i of [g.sbSeat,g.bbSeat])g.actions.push({i,street:0,a:i===g.sbSeat?'SB':'BB',amount:ps[i].bet})
 g.price=g.step=g.bb
 advance(g,g.bbSeat,now)
}
function revealStreet(g){
 g.deck.pop()
 g.board.push(...g.deck.splice(0,g.board.length?1:3))
}
function advance(g,i,now){
 const {ps}=g
 while(true){
  const left=ps.filter(p=>!p.fold)
  if(left.length===1)return settle(g,now)
  const many=ps.filter(active).length>1
  if(!many)g.price=Math.max(...left.map(p=>p.bet))
  g.turn=next(g,i,p=>active(p)&&(p.bet<g.price||many&&p.last===null))
  if(g.turn>=0){g.until=now+(g.turnMs||30000);return}
  if(g.board.length===5)return settle(g,now)
  if(!many){
   g.phase='runout';g.until=now+1900
   if(g.board.length)Object.assign(g,odds(left,g.board))
   return
  }
  revealStreet(g)
  for(const p of ps){p.bet=0;p.last=null;if(active(p))p.status=''}
  g.price=0;g.step=g.bb;i=g.d
 }
}
function legal(g){
 const p=g.ps[g.turn],stackTotal=p.stack+p.bet
 const call=Math.min(p.stack,g.price-p.bet)
 // Raising to pot means matching first, then raising by the whole pot after that call.
 const max=g.rule==='Pot Limit'?Math.min(stackTotal,g.price+call+g.ps.reduce((n,q)=>n+q.total,0)):stackTotal
 const raise=max>g.price&&(p.last===null||g.price-p.last>=g.step)&&g.ps.some(q=>q!==p&&active(q)&&q.stack+q.bet>g.price)
 const shoveOnly=g.rule==='Tapis ou Fold'&&raise
 return {call,raise,min:shoveOnly?max:Math.min(g.price+g.step,max),max,shoveOnly}
}
function act(g,i,seq,a,n,now=Date.now(),timeout=false){
 if(g.paused||g.phase!=='play'||g.turn!==i||g.seq!==seq||!timeout&&now>=g.until)return false
 const p=g.ps[i],l=legal(g),before=p.bet
 if(a==='bank'){
  if(!p.bank||g.extension)return false
  g.extension=p.bank
  g.until+=p.bank
  p.bank=0
  g.seq++
  return true
 }
 if(a==='fold'){p.fold=true;p.status='Fold'}
 else if(a===(l.call?'call':'check')&&(!l.shoveOnly||!l.call)){p.status=l.call?'Call':'Check';pay(p,l.call)}
 else if(a==='raise'&&l.raise&&Number.isSafeInteger(n)&&n>=l.min&&n<=l.max){
  p.status=g.price?'Raise':'Bet'
  pay(p,n-p.bet);g.step=Math.max(g.step,n-g.price);g.price=n
 }else return false
 if(!g.board.length){
  if(g.raises===1&&l.raise&&!p.opportunity){
   p.opportunity=true
   p.chances=(p.chances||0)+1
   if(a==='raise')p.three=(p.three||0)+1
  }
  if(a==='raise')g.raises=(g.raises||0)+1
  if(a==='raise'&&!p.raised){p.raised=true;p.pfr=(p.pfr||0)+1}
  if(!p.entered&&p.bet>before){p.entered=true;p.vpip=(p.vpip||0)+1}
 }
 ;(g.actions??=[]).push({i,street:g.board.length,a,amount:p.bet-before,total:p.bet,timeout})
 if(g.extension){
  p.bank=Math.min(g.extension,Math.max(0,g.until-now))
  delete g.extension
 }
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
 delete g.equity;delete g.win;delete g.tie;delete g.cases
 g.turn=-1;g.phase='pause';g.until=now+7500
 const show=ps.filter(p=>!p.fold).length>1
 const hands=ps.map(p=>{
  if(p.fold||!show)return null
  const h=best([...board,...p.cards])
  if(h.name==='Quinte flush royale')p.royal=(p.royal||0)+1
  if(h.score>p.high){p.high=h.score;p.comb=h.name}
  return h
 })
 const winners=new Set(),awards=[],knockouts=new Map()
 const allIn=ps.filter(p=>!p.fold&&!p.stack)
 g.result=[]
 for(const {size,ids,refund} of pots(ps)){
  const award={size,refund,paid:[]}
  awards.push(award)
  if(refund){award.paid.push({i:ids[0],amount:size});ps[ids[0]].stack+=size;continue}
  const top=Math.max(...ids.map(i=>hands[i]?.score||0))
  const order=i=>(i-g.d-1+ps.length)%ps.length
  const win=ids.filter(i=>(hands[i]?.score||0)===top).sort((a,b)=>order(a)-order(b))
  for(const id of ids)knockouts.set(id,win)
  win.forEach((i,j)=>{
   const amount=Math.floor(size/win.length)+Number(j<size%win.length)
   const p=ps[i];p.stack+=amount;p.big=Math.max(p.big,size);winners.add(i)
   award.paid.push({i,amount})
   g.result.push({i,amount,name:hands[i]?.name||'Sans opposition',cards:hands[i]?.cards||[]})
   g.log.push(p.name+' +'+amount)
  })
 }
 for(const p of allIn)if(winners.has(p.i))p.allInWins=(p.allInWins||0)+1
 g.history=[{hand:g.hand,rule:g.rule,names:ps.map(p=>p.name),actions:g.actions||[],awards,
  revealed:ps.map(p=>show&&!p.fold?p.cards:[]),board:[...board],results:g.result.map(({i,amount,name})=>({i,amount,name}))},...(g.history||[])].slice(0,12)
 for(const i of winners){
  const p=ps[i];p.won++
  if(!show&&board.length===5&&g.actions?.some(a=>a.i===i&&a.street===5&&a.a==='raise')&&best([...board,...p.cards]).name==='Carte haute')p.bluffs=(p.bluffs||0)+1
 }
 const gone=ps.filter(p=>p.initial&&!p.stack).sort((a,b)=>a.initial-b.initial)
 for(const loser of gone){
  const winners=knockouts.get(loser.i)||[]
  winners.forEach((id,j)=>{
   const p=ps[id]
   p.kos=(p.kos||0)+1
   if(g.mode==='Bounty')p.points=(p.points||0)+Math.floor(100/winners.length)+Number(j<100%winners.length)
  })
 }
 let count=ps.filter(p=>p.initial).length
 for(const p of gone){p.place=count--;p.seconds=Math.floor((now-g.start)/1000)}
 for(const p of ps){p.total=p.bet=0}
 if(ps.reduce((s,p)=>s+p.stack,0)!==(g.pool??ps.length*(g.buy||10000)))throw Error('Conservation')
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
  revealStreet(g)
  for(const p of g.ps)p.bet=0
  g.seq++
  advance(g,g.d,now)
  return true
 }
 if(g.phase==='pause'){deal(g,now);return true}
 if(g.phase==='play')return act(g,g.turn,g.seq,legal(g).call?'fold':'check',0,now,true)
 return false
}
module.exports={player,clearLegacyBreak,pause,game,act,legal,tick,pots,deck,five,best,blind,settle,deal}
