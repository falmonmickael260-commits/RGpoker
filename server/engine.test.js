const test=require('node:test'),a=require('node:assert/strict')
const {game,act,legal,tick,deck,five,best,blind,settle,deal}=require('./engine')
const make=n=>game(Array.from({length:n},(_,i)=>({name:'P'+i,skin:i})),0,{buy:10000})
const play=(g,x,n)=>act(g,g.turn,g.seq,x,n,g.until-1)
test('52 cartes, catégories, kickers, roue et égalité',()=>{
 a.equal(new Set(deck()).size,52)
 let score=0
 ;['As Ks Js 9d 3d','As Ad Js 9d 3d','As Ad Js Jd 3d','As Ad Ac Jd 3d','As 2d 3s 4s 5s','As Ks Js 9s 3s','As Ad Ac Js Jd','As Ad Ac Ah Jd','2s 3s 4s 5s 6s','As Ks Qs Js Ts'].forEach((s,i)=>{
 const h=five(s.split(' '));a.equal(Math.floor(h.score/15**5),i);a.ok(h.score>score);score=h.score})
 const b=s=>best(s.split(' ')).score
 a.ok(b('As Ad Kh 8s 6d 4s 2d')>b('As Ad Qh 8s 6d 4s 2d'))
 a.equal(b('As Ks Qs Js Ts 2d 3s'),b('As Ks Qs Js Ts 7d 8h'))
 a.ok(b('As 2s 3h 4d 5c 6s 9s')>b('As 2s 3h 4d 5c 8s 9s'))
})
test('relances courtes cumulées',()=>{
 const g=make(4),p=j=>g.ps[(g.turn+j)%4]
 p(1).stack=130-p(1).bet;p(2).stack=180-p(2).bet
 a.ok(!play(g,'raise',39));a.ok(play(g,'raise',100));a.ok(play(g,'raise',130))
 const h=structuredClone(g)
 play(h,'call');play(h,'call');a.ok(!legal(h).raise)
 play(g,'raise',180);play(g,'call');a.ok(legal(g).raise);a.equal(legal(g).min,260)
})
test('pots multiples, tapis et remboursement',()=>{
 const g=make(4)
 g.board='2h 4d 7s 8s Jd'.split(' ')
 g.ps.forEach((p,i)=>{p.cards=['As Ad','Ks Kd','Qs Qd','Ts Td'][i].split(' ');p.stack=0;p.total=[1000,3000,6000,30000][i]})
 settle(g,100);a.deepEqual(g.ps.map(p=>p.stack),[4000,6000,6000,24000])
})
test('jeton impair à gauche du bouton',()=>{
 const g=make(3);g.d=0;g.board='Ts Js Qs Ks As'.split(' ')
 g.ps.forEach((p,i)=>{p.total=11;p.stack=9989;p.fold=i===2})
 settle(g,1);a.deepEqual(g.ps.map(p=>p.stack),[10005,10006,9989])
})
test('duel, délais, niveaux',()=>{
 const g=make(2);a.equal(g.d,g.sbSeat);a.equal(g.turn,g.d)
 play(g,'call');tick(g,g.until);a.equal(g.turn,g.bbSeat)
 tick(g,420000);a.equal(g.bb,20);a.equal(g.level,0);a.equal(blind(19),15000);a.ok(blind(20)>15000)
})
for(let n=2;n<=10;n++)test('tournoi '+n,()=>{
 for(let z=0;z<20;z++){
 const g=make(n)
 for(let k=0;k<2000&&g.phase!=='end';k++){
 a.equal(g.ps.reduce((s,p)=>s+p.stack+p.total,0),10000*n)
 if(g.phase!=='play'){tick(g,g.until);continue}
 const l=legal(g),seq=g.seq,i=g.turn
 a.ok(!act(g,(i+1)%n,seq,'fold',0,1))
 const r=Math.random()
 a.ok(r<.25&&l.raise?play(g,'raise',r<.13?l.max:l.min):play(g,r>.85?'fold':l.call?'call':'check'))
 a.ok(!act(g,i,seq,'fold',0,1))
 }
 a.equal(g.phase,'end');a.equal(g.ps.find(p=>p.place===1).stack,n*10000)
 a.equal(new Set(g.ps.map(p=>p.place)).size,n)
 }
})
test('blindes différées, expiration et check automatique',()=>{
 const g=make(2)
 a.equal(act(g,g.turn,g.seq,'call',0,g.until),false)
 tick(g,g.until)
 a.equal(g.phase,'pause')
 tick(g,420000)
 a.equal(g.bb,40)
 play(g,'call')
 tick(g,g.until)
 a.equal(g.board.length,3)
 a.equal(g.turn,g.bbSeat)
})
test('classement des éliminations simultanées par tapis initial',()=>{
 const g=make(3)
 g.board=['2d','4c','6s','8d','Ts']
 g.ps.forEach((p,i)=>{
 p.stack=0;p.initial=p.total=[8000,16000,6000][i]
 p.cards=[['Ks','Kd'],['As','Ad'],['Qs','Qd']][i]
 })
 settle(g,500)
 a.deepEqual(g.ps.map(p=>p.place),[2,1,3])
 a.equal(g.ps[1].stack,30000)
})
test('bouton heads-up après élimination et grosse blinde incomplète',()=>{
 const g=make(3)
 g.ps[0].stack=0;g.ps[1].stack=29985;g.ps[2].stack=15
 g.bbSeat=1;deal(g,50)
 a.equal(g.bbSeat,2);a.equal(g.d,1)
 a.equal(legal(g).call,5);a.equal(legal(g).raise,false)
 play(g,'call')
 while(g.phase==="runout")tick(g,g.until)
 a.equal(g.ps.reduce((s,p)=>s+p.stack,0),30000)
})
test('équité, scores et combinaison en cours',()=>{
 const {strength,id,equity}=require('./equity')
 const A=s=>s.split(' ')
 a.equal(best(A('As Ad 3h 4c 5d')).name,'Paire')
 a.equal(best(A('As Ad 3h 4c 5d 2s')).name,'Quinte')
 const h=[{i:0,cards:A('As Ks')},{i:2,cards:A('9c 9d')}]
 a.equal(equity(h,A('Qs Js Ts 2h'))[0],100)
 for(let j=0;j<5000;j++){
  const d=deck(),x=d.slice(0,7),y=d.slice(2,9)
  a.equal(Math.sign(strength(x.map(id))-strength(y.map(id))),Math.sign(best(x).score-best(y).score))
 }
})
test('pause, reprise, capital choisi, tapis progressif et historique',()=>{
 const {pause}=require('./engine')
 const g=game([{name:'A'},{name:'B'}],0,{buy:5000,first:3})
 a.equal(g.bb,100)
 a.ok(pause(g,1200));a.ok(!tick(g,500000));a.ok(!play(g,'call'))
 a.ok(pause(g,501200));a.equal(g.until,530000)
 play(g,'raise',5000);play(g,'call')
 for(const size of [0,3,4]){
  a.equal(g.phase,'runout');a.equal(g.board.length,size)
  if(size) a.ok(Math.abs(Object.values(g.equity).reduce((s,n)=>s+n,0)-100)<.2)
  tick(g,g.until)
 }
 a.equal(g.board.length,5);a.equal(g.history[0].hand,1)
 a.equal(g.ps[0].stack+g.ps[1].stack,10000)
})

test('quatre heures simulées à dix sièges avec délais, pauses et restauration',()=>{
 const {pause}=require('./engine')
 let now=0,g=make(10),iteration=0,restores=0
 while(now<14400000){
  if(g.phase==='end')g=game(g.ps,now,{buy:10000})
  const total=g.ps.reduce((sum,p)=>sum+p.stack+p.total,0)
  a.equal(total,100000)
  if(++iteration%19===0){
   const deadline=g.until,started=g.start
   a.ok(pause(g,now+1))
   g=JSON.parse(JSON.stringify(g));restores++
   a.equal(tick(g,now+9001),false)
   a.ok(pause(g,now+9001))
   a.equal(g.start-started,9000);a.equal(g.until-deadline,9000)
  }
  if(iteration%9===0||g.phase!=='play'){
   now=g.until
   a.ok(tick(g,now))
  }else{
   now=g.until-12000
   const l=legal(g)
   a.ok(act(g,g.turn,g.seq,l.call?'call':'check',0,now))
  }
 }
 a.ok(restores>20)
})
test('pas de pause automatique après 30 minutes, action et blindes inchangées',()=>{
 const g=make(3),due=1800000
 g.until=due+17000
 const seq=g.seq,turn=g.turn
 a.equal(tick(g,due),false)
 a.equal(g.paused,undefined);a.equal(g.breakUntil,undefined)
 a.equal(g.seq,seq);a.equal(g.turn,turn)
 a.ok(act(g,turn,seq,'fold',0,due+100))
 a.equal(g.start,0)
 deal(g,2100000)
 a.equal(g.level,8);a.equal(g.bb,600)
})
test('ancienne pause automatique sauvegardée : reprise immédiate avec temps restant',()=>{
 const {clearLegacyBreak}=require('./engine')
 for(const phase of ['pause','runout','play']){
  const g=make(2)
  g.phase=phase;g.until=1801550;g.paused=1800000;g.breakUntil=2040000;g.breakTaken=true
  const original=structuredClone(g.ps)
  a.ok(clearLegacyBreak(g,1860000))
  a.equal(g.phase,phase);a.equal(g.until,1861550)
  a.equal(g.start,60000);a.equal(g.paused,undefined)
  a.deepEqual(g.ps,original)
  a.ok(!clearLegacyBreak(g,2100010))
 }
 const manual=make(2);manual.paused=15000
 a.ok(!clearLegacyBreak(manual,1800000));a.equal(manual.paused,15000)
})
test('nouveaux paramètres et reprise des anciens niveaux',()=>{
 const g=game([{},{}],0)
 a.equal(g.ps[0].initial,20000)
 deal(g,239999);a.equal(g.level,0)
 deal(g,240000);a.equal(g.level,1)
 delete g.levelMs
 deal(g,240000);a.equal(g.level,1)
 g.levelMs=420000
 deal(g,240000);a.equal(g.level,0)
 deal(g,420000);a.equal(g.level,1)
})
test('réserve manuelle, reliquat et expiration sans pause',()=>{
 const g=game([{},{}],0,{turnMs:15000})
 const i=g.turn,seq=g.seq
 a.ok(act(g,i,seq,'bank',0,5000))
 a.equal(g.until,45000)
 a.ok(!act(g,i,g.seq,'bank',0,6000))
 a.ok(!act(g,i,seq,'call',0,7000))
 a.ok(act(g,i,g.seq,'call',0,25000))
 a.equal(g.ps[i].bank,20000)
 a.equal(g.until,40000)
 a.ok(act(g,g.turn,g.seq,'bank',0,39000))
 tick(g,70000)
 a.equal(g.board.length,3)
 a.equal(g.ps[g.bbSeat].bank,0)
})
test('énumération complète des tableaux publics',()=>{
 const {odds}=require('./equity')
 const ps=[{i:0,cards:['As','Ah']},{i:2,cards:['Ac','Ad']}]
 const o=odds(ps,[])
 a.equal(o.cases,1712304)
 a.equal(o.win[0],o.win[2])
 a.equal(o.tie[0],o.tie[2])
 a.ok(o.tie[0]>90)
})
test('historique sans cartes couchées et fréquences préflop',()=>{
 const g=make(3),first=g.turn
 play(g,'raise',60)
 const second=g.turn
 play(g,'raise',120)
 play(g,'fold');play(g,'fold')
 const h=g.history[0]
 a.equal(h.revealed.flat().length,0)
 a.equal(h.actions.length,6)
 a.equal(g.ps[first].vpip,1)
 a.equal(g.ps[second].three,1)
 a.equal(g.ps[second].chances,1)
 a.equal(g.ps[second].pfr,1)
 a.equal(h.awards.reduce((sum,p)=>sum+p.size,0),200)
})
test('projection publique sans cartes de poche, même à tapis',()=>{
 const {publicTable}=require('./public')
 const g=make(2)
 play(g,'raise',10000);play(g,'call')
 const v=publicTable(g)
 a.equal(v.pot,20000)
 a.equal(v.deck,undefined)
 for(const p of v.players)a.deepEqual(Object.keys(p),['name','stack','bet','status','fold'])
})
