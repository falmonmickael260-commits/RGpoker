// Public runout equity only. No access to burn cards, muck or server deck.
const ranks='23456789TJQKA', suits='shdc'
const pack=Array.from({length:52},(_,i)=>i)
function id(c){return ranks.indexOf(c[0])+13*suits.indexOf(c[1])}
function straight(bits){
 if(bits & 1<<14)bits|=2
 const ends=bits&(bits<<1)&(bits<<2)&(bits<<3)&(bits<<4)
 return ends?31-Math.clz32(ends):0
}
function high(bits,n){
 let s=0
 while(n--){const v=31-Math.clz32(bits);bits^=1<<v;s=16*s+v}
 return s
}
// Each category occupies a separate 20-bit range. Higher kickers sort first.
function strength(cs){
 const colors=[0,0,0,0]
 let single=0,pairs=0,trips=0,quads=0
 for(const c of cs){
  const bit=1<<(c%13+2)
  colors[Math.floor(c/13)]|=bit
  quads|=trips&bit;trips|=pairs&bit;pairs|=single&bit;single|=bit
 }
 for(const color of colors){
  let bits=color,n=0
  while(bits){n++;bits&=bits-1}
  if(n>=5){
   const end=straight(color)
   return end?0x800000+end:0x500000+high(color,5)
  }
 }
 if(quads)return 0x700000+16*high(quads,1)+high(single^quads,1)
 if(trips){
  const top=high(trips,1),rest=pairs^(1<<top)
  if(rest)return 0x600000+16*top+high(rest,1)
 }
 const end=straight(single)
 if(end)return 0x400000+end
 if(trips)return 0x300000+256*high(trips,1)+high(single^trips,2)
 if(pairs){
  const first=high(pairs,1),rest=pairs^(1<<first)
  if(!rest)return 0x100000+4096*first+high(single^pairs,3)
  const second=high(rest,1)
  return 0x200000+256*first+16*second+high(single^(1<<first)^(1<<second),1)
 }
 return high(single,5)
}
function odds(players,board){
 const holes=players.map(p=>p.cards.map(id)),base=board.map(id)
 const known=new Set([...base,...holes.flat()])
 const free=pack.filter(c=>!known.has(c))
 const wins=players.map(()=>0)
 const solo=players.map(()=>0),ties=players.map(()=>0)
 let n=0
 function tally(cards){
  const scores=holes.map(h=>strength([...cards,...h]))
  const top=Math.max(...scores),split=scores.filter(v=>v===top).length
  scores.forEach((v,i)=>{if(v===top){wins[i]+=1/split;(split===1?solo:ties)[i]++}})
  n++
 }
 if(base.length===4)for(const card of free)tally([...base,card])
 else if(base.length===3){
  for(let i=0;i<free.length;i++)for(let j=0;j<i;j++)tally([...base,free[i],free[j]])
 }else if(!base.length){
  const cards=[]
  function visit(from){
   if(cards.length===5)return tally(cards)
   for(let j=from;j<=free.length-5+cards.length;j++){
    cards.push(free[j]);visit(j+1);cards.pop()
   }
  }
  visit(0)
 }else throw Error('Invalid runout')
 const pct=values=>Object.fromEntries(players.map((p,i)=>[p.i,Math.round(values[i]*1000/n)/10]))
 return {equity:pct(wins),win:pct(solo),tie:pct(ties),cases:n}
}
const equity=(players,board)=>odds(players,board).equity
module.exports={strength,id,equity,odds}
const {isMainThread,parentPort}=require('node:worker_threads')
if(!isMainThread&&require.main===module){
 parentPort.on('message',players=>parentPort.postMessage(odds(players,[])))
}
