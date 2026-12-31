const fs=require('node:fs'),crypto=require('node:crypto'),http=require('node:http')
const {observe,stream}=require('./public')
const {WebSocketServer}=require('ws')
const {MAX_SEATS,tableSeats,options,capacity,validate}=require("./options")
const {extras,lateOpen,start,step,locate,ranking,toggle,play}=require('./tournament')
const {legal,pots,blind,best,clearLegacyBreak}=require('./engine')
const dir=process.env.DATA_DIR||'./data'
fs.mkdirSync(dir,{recursive:true})
if(process.getuid?.()===0&&dir==="/data"){fs.chownSync(dir,1000,1000);process.setgroups([]);process.setgid(1000);process.setuid(1000)}
const {capture,createProfiles}=require('./profiles')
const profiles=createProfiles(dir)
const ownerKey=process.env.OWNER_KEY||''
const enabled=/^\d{8}$/.test(ownerKey)
const signature=r=>crypto.createHmac('sha256',ownerKey).update(r.code+':'+r.users[0].key).digest('hex')
const owned=r=>enabled&&r.host===0&&r.ownerProof===signature(r)
const rooms=new Map(),peers=new Map(),rates=new Map()
const LOBBY_RECONNECT_MS=10*60*1000
const unavailable=new Set()
const unreadableCodes=new Set()
function verifySavedGame(r){
 const t=r.g
 if(!t)return
 const ids=new Set()
 let sum=0
 if(t.tables&&t.phase==='end'){
  if(t.out.length!==r.users.length-1||!Number.isInteger(t.champion))throw Error('Classement incohérent')
  return
 }
 for(const g of t.tables||[t]){
  if(!['play','pause','runout','end'].includes(g.phase)||!Array.isArray(g.deck)||!Array.isArray(g.board)||
     !Number.isSafeInteger(g.seq)||!Number.isFinite(g.until)||!Array.isArray(g.ps)||g.ps.length<2||g.ps.length>MAX_SEATS||
     g.phase==='play'&&!g.ps[g.turn])throw Error('Table incohérente')
  let pool=0
  const cards=[...g.deck,...g.board]
  for(const [i,p] of g.ps.entries()){
   const uid=t.tables?p.uid:i
   if(!Number.isInteger(uid)||!r.users[uid]||ids.has(uid)||p.i!==i||!Array.isArray(p.cards))throw Error('Siège incohérent')
   ids.add(uid)
   cards.push(...p.cards)
   if(![p.bet,p.total,p.stack].every(n=>Number.isSafeInteger(n)&&n>=0)||p.bet>p.total)throw Error('Mise incohérente')
   pool+=p.total+p.stack
  }
  if(cards.length!==new Set(cards).size||cards.some(c=>!/^[2-9TJQKA][shdc]$/.test(c)))throw Error('Cartes incohérentes')
  if(pool!==(g.pool??g.ps.length*(g.buy||10000)))throw Error('Capital incohérent')
  sum+=pool
 }
 if(t.tables){
  for(const p of t.out.concat(t.waiting||[])){
   if(!r.users[p.uid]||ids.has(p.uid))throw Error('Classement incohérent')
   ids.add(p.uid)
  }
  if(sum!==t.pool)throw Error('Capital tournoi incohérent')
 }
 if(ids.size!==r.users.length)throw Error('Effectif incohérent')
}
const roomFiles=fs.readdirSync(dir).filter(x=>/^(?:\d{4}|[A-Z2-9]{6})\.json$/.test(x))
// The previous production build stored all rooms in root-level JSON files.
// Complete the private local backup before any room can be saved or archived.
const backup=dir+'/avant-saphir-v1'
if(!fs.existsSync(backup)){
 const tmp=fs.mkdtempSync(backup+'.tmp-')
 for(const file of roomFiles){
  const bytes=fs.readFileSync(dir+'/'+file)
  fs.writeFileSync(tmp+'/'+file,bytes,{mode:0o600,flag:'wx',flush:true})
  if(!bytes.equals(fs.readFileSync(tmp+'/'+file)))throw Error('Copie de sauvegarde incomplète')
 }
 fs.renameSync(tmp,backup)
 console.warn(JSON.stringify({event:'backup_complete',rooms:roomFiles.length}))
}
for(const file of roomFiles){
 let r
 try{
  r=JSON.parse(fs.readFileSync(dir+'/'+file))
  if(!r||!Array.isArray(r.users)||!r.users.length||!r.users.every(u=>u&&typeof u.key==='string')||!Array.isArray(r.chat)||r.code+'.json'!==file)throw Error('Invalid room')
  verifySavedGame(r)
 }catch(e){unreadableCodes.add(file.slice(0,-5));console.warn('Salon illisible, conservé sur disque:',file,e.message);continue}
 // Old rooms may finish their current tournament but cannot start another.
 if(!owned(r)&&!r.g){unavailable.add(r.code);continue}
 // The previously deployed server used four-minute levels without persisting levelMs.
 if(r.g&&!r.g.tables){
  r.g.levelMs??=options(r).levelMs
  for(const p of r.g.ps)p.bank??=r.bankMs??30000
  clearLegacyBreak(r.g,Date.now())
  delete r.g.disconnectPauseUntil
 }
 if(r.g?.paused&&!r.g.breakUntil)toggle(r.g,Date.now())
 for(const u of r.users){u.ready=false;u.off=Date.now();u.seat??=crypto.randomUUID()}
 delete r.launchAt
 profiles.finish(r)
 rooms.set(r.code,r)
}
const hash=s=>crypto.createHash('sha256').update(s).digest('hex')
const online=u=>peers.get(u.key)?.readyState===1
const actionId=g=>g.id+":"+g.seq
function snapshot(r,i){
 const uid=i,[g,seat]=locate(r.g,i),now=Date.now()
 const s={now,launchAt:r.launchAt,profile:profiles.view(r.users[i]),rules:options(r),capacity:capacity(r),delay:r.delay??-1,cap:tableSeats(r.cap),turnMs:r.turnMs??30000,bankMs:r.bankMs??30000,locked:!!r.locked,buy:r.buy||20000,first:r.first||0,code:r.code,host:owned(r)?0:-1,me:i,chat:r.chat,users:r.users.map(({name,skin,ready},j)=>({name,skin,ready,on:online(r.users[j]),seat:r.users[j].seat}))}
 if(i===0&&owned(r)&&r.g){
  s.monitor=(r.g.tables||[r.g]).map((g,j)=>({
   table:j+1,phase:g.phase,until:g.until,actor:g.ps[g.turn]?.name||'—',
   offline:g.ps.filter(p=>!online(r.users[p.uid??p.i])).map(p=>p.name),
   names:g.ps.map(p=>p.name),hand:g.hand
  }))
 }
 if(r.g?.tables){
  const t=r.g
  s.ranks=ranking(t)
  s.uid=uid
  s.control={id:t.id,seq:t.seq}
  if(!g){
   s.g={id:t.id,seq:t.seq,phase:'ranking',waiting:!!t.waiting?.some(p=>p.uid===uid),ended:t.phase==='end',paused:t.paused,levelNow:-1}
   return s
  }
  s.table=t.tables.indexOf(g)+1
  const ids=g.ps.map(p=>p.uid)
  s.users=ids.map(k=>s.users[k])
  s.chat=r.chat.map(m=>m.i<0?m:{i:-1,text:r.users[m.i].name+' · '+m.text})
  s.me=i=seat
  s.host=owned(r)?ids.indexOf(0):-1
 }
 if(!g)return s
 const {deck,ps,actions,...state}=g
 const reveal=g.phase!=='play'&&ps.filter(p=>!p.fold).length>1
 const level=(g.first||0)+Math.floor(((g.paused||now)-g.start)/(g.levelMs||240000))
 const mine=ps[i]
 s.ack=r.users[uid].ack
 const current=mine&&!mine.fold&&g.board.length>=3?best([...mine.cards,...g.board]):null
 s.g={...state,current,ps:ps.map(p=>({...p,cards:p.i===i||g.shown===p.i+1||reveal&&!p.fold?p.cards:[]})),
  next:blind(level+1),levelNow:level,change:g.start+(level-(g.first||0)+1)*(g.levelMs||240000),
  pending:blind(level),pots:pots(ps).map(p=>p.size),legal:!g.paused&&i===g.turn?{...legal(g),actionId:actionId(g)}:null}
 if(r.g.tables&&g.phase==='end')s.g.phase='pause'
 return s
}
// Exact preflop enumeration never holds up a hand. Drop obsolete jobs.
const calculating=new WeakSet()
let workers=0
function requestOdds(r,g){
 if(g?.phase!=='runout'||g.board.length||g.win||workers>=2||calculating.has(g))return
 const {Worker}=require('node:worker_threads')
 const worker=new Worker(require.resolve('./equity'))
 workers++;calculating.add(g)
 const hand=g.hand
 worker.once('exit',()=>{workers--;calculating.delete(g)})
 worker.once('error',()=>console.warn('Calcul interrompu'))
 worker.once('message',result=>{
  worker.terminate()
  if(g.phase==='runout'&&g.hand===hand&&!g.board.length&&rooms.get(r.code)===r){
   Object.assign(g,result)
   broadcast(r)
  }
 })
 worker.postMessage(g.ps.filter(p=>!p.fold).map(({i,cards})=>({i,cards})))
}
const queued=new WeakSet()
function storeHand(r,g){
 if(!g?.id||!['pause','end'].includes(g.phase)||g.archived===g.hand)return
 const hand=g.history?.[0]
 if(!hand||hand.hand!==g.hand||!/^[a-f0-9-]{36}$/.test(g.id))return
 const folder=dir+'/history/'+g.id
 fs.mkdirSync(folder,{recursive:true,mode:0o700})
 const file=folder+'/'+g.hand+'.json'
 fs.writeFileSync(file+'.tmp',JSON.stringify(hand),{mode:0o600})
 fs.renameSync(file+'.tmp',file)
 capture(r,g)
 g.archived=g.hand
}
function sync(r,table){
 for(const g of r.g?.tables||[r.g])storeHand(r,g)
 r.saved=Date.now()
 const f=dir+'/'+r.code+'.json'
 fs.writeFileSync(f+'.tmp',JSON.stringify(r),{mode:0o600,flush:true})
 fs.renameSync(f+'.tmp',f)
 profiles.finish(r)
 for(const g of r.g?.tables||[r.g])requestOdds(r,g)
 if(!r.g&&r.users.length>10){
  if(!queued.has(r)){
   queued.add(r)
   setTimeout(()=>{
    queued.delete(r)
    if(rooms.get(r.code)===r&&!r.g)broadcast(r)
   },75)
  }
  return
 }
 broadcast(r,table)
}
function broadcast(r,table){
 r.users.forEach((u,i)=>{
  if(table&&i!==0&&!table.ps.some(p=>p.uid===i))return
  const w=peers.get(u.key)
  if(w?.readyState===1){
   if(w.bufferedAmount>524288)return w.terminate()
   const state=snapshot(r,i)
   // History is immutable during betting. Always send a full first state per hand,
   // table or connection, and full reveals, results and explicit repairs.
   const g=state.g
   if(w.reuseHistory&&g?.phase==='play'&&g.history?.length){
    if(w.historyTable===g.id&&w.historyHand===g.hand){
     delete g.history
     state.reuseHistory=true
    }
    w.historyTable=g.id
    w.historyHand=g.hand
   }else w.historyTable=null
   w.send(JSON.stringify(state))
  }
 })
}

function archive(r){
 const path=dir+"/"+r.code+".json"
 fs.renameSync(path,path+"."+crypto.randomUUID()+".archive")
}
function code(){
 let c
 do c=String(crypto.randomInt(10000)).padStart(4,'0')
 while(unavailable.has(c)||rooms.has(c)||unreadableCodes.has(c))
 return c
}
const httpd=http.createServer((req,res)=>{
 const path=req.url.split('?')[0]
 if(path==='/ready'){
  const ready=!unreadableCodes.size
  res.writeHead(ready?200:503,{'Content-Type':'application/json'})
  return res.end(JSON.stringify({ready}))
 }
 if(path==='/health')return res.end('Royale OK')
 const file=path==='/'?'index.html':path.slice(1)
 if(!/^index[.][a-zA-Z0-9.]+$/.test(file)||!fs.existsSync('web/'+file)){res.writeHead(404);return res.end()}
 res.setHeader('content-type',({webmanifest:'application/manifest+json',svg:'image/svg+xml',html:'text/html',js:'application/javascript',wasm:'application/wasm',png:'image/png'})[file.split('.').pop()]||'application/octet-stream')
 res.setHeader('Cache-Control','no-cache')
 const zipped=/\bgzip\b/.test(req.headers['accept-encoding']||'')&&fs.existsSync('web/'+file+'.gz')
 res.setHeader('Vary','Accept-Encoding')
 if(zipped)res.setHeader('Content-Encoding','gzip')
 fs.createReadStream('web/'+file+(zipped?'.gz':'')).on('error',()=>res.destroy()).pipe(res)
})
const wss=new WebSocketServer({server:httpd,maxPayload:2048})
function limit(key,max,period=10000){
 const now=Date.now()
 let x=rates.get(key)
 if(!x||x.end<now){x={n:0,end:now+period};rates.set(key,x)}
 return ++x.n>max
}
function begin(r){
 if(r.intro)r.launchAt=Date.now()+3000
 else launch(r)
}
function launch(r){
 delete r.launchAt
 for(const u of r.users){delete u.stats;delete u.finalist}
 r.g=start(r.users,Date.now(),{...options(r),cap:r.cap,buy:r.buy||20000,first:r.first,turnMs:r.turnMs,bankMs:r.bankMs})
 r.g.tracked=true
 note(r,'Tournoi lancé • '+options(r).mode)
}
function note(r,text,i=-1){r.chat.push({text,i});r.chat=r.chat.slice(-30)}
wss.on('connection',(w,req)=>{
 const ip=process.env.RAILWAY_ENVIRONMENT_ID && req.headers['x-real-ip'] || req.socket.remoteAddress
 if(wss.clients.size>500||limit(ip,100)||process.env.ORIGIN&&req.headers.origin&&req.headers.origin!==process.env.ORIGIN)return w.close()
 let r,u,watching=false
 const authTimer=setTimeout(()=>{if(!u)w.terminate()},15000)
 w.once('close',()=>{clearTimeout(authTimer);rates.delete(w)})
 const error=message=>{console.warn(JSON.stringify({event:'rejected',message}));w.send(JSON.stringify({error:message}))}
 w.lastSeen=Date.now();w.on('pong',()=>w.lastSeen=Date.now());w.on('error',e=>console.error(e.message))
 w.on('message',raw=>{
  w.lastSeen=Date.now()
  if(limit(w,60))return w.close()
  let m
  try{m=JSON.parse(raw)}catch{return w.close()}
  if(!m||typeof m.a!=='string')return
  const {a}=m
  if(watching)return
  if(!u){
   if(limit(ip+'join',80))return w.close()
   let room=rooms.get(m.code)
   if(a==='watch'){
    if(limit(ip+'invitation',24,60000)||!observe(w,room))return error('Diffusion indisponible')
    watching=true;clearTimeout(authTimer);return
   }
   w.reuseHistory=m.reuseHistory===true
   let token
   if(a==='resume'){
    if(typeof m.token!=='string'||!room)return error('Session expirée')
    u=room.users.find(x=>!x.left&&x.key===hash(m.token))
    if(!u)return error('Session expirée')
    peers.get(u.key)?.close(4002,'Replaced')
   }else{
    if(!['create','join'].includes(a)||typeof m.name!=='string'||!m.name.trim()||m.name.length>14||/[\x00-\x1f]/.test(m.name)||!Number.isInteger(m.skin)||m.skin<0||m.skin>11)return error('Profil invalide')
    if(a==='join'&&limit(ip+'invitation',24,60000))return error('Trop de tentatives, attends une minute')
    if(a==='create'){
     if(!enabled)return error('Création désactivée • configurer OWNER_KEY')
     if(limit(ip+'owner',6,60000)||limit('owner-global',40,60000))return error('Trop de tentatives, attends une minute')
     if(typeof m.ownerKey!=='string'||!crypto.timingSafeEqual(Buffer.from(hash(m.ownerKey)),Buffer.from(hash(ownerKey))))return error('Code privé refusé')
     if(rooms.size>=500)return error('Serveur complet')
     room={intro:m.intro===true,buy:20000,code:code(),users:[],host:0,chat:[]};rooms.set(room.code,room)
    }
    if(!room||room.launchAt||room.g&&!lateOpen(room.g,Date.now())||room.users.length>=capacity(room)||a==='join'&&(room.locked||!owned(room)||!room.g&&!online(room.users[0])))return error('Salon fermé ou introuvable')
    if(room.users.some(x=>x.name===m.name.trim()))return error('Pseudo déjà pris')
    const profile=typeof m.profile==='string'&&/^[a-f0-9]{64}$/.test(m.profile)?hash('profile:'+m.profile):null
    if(profile&&room.users.some(x=>x.profile===profile))return error('Profil déjà inscrit')
    token=crypto.randomBytes(32).toString('hex')
    u={profile,seat:crypto.randomUUID(),name:m.name.trim(),skin:m.skin,key:hash(token),ready:false}
    if(room.g)room.g.waiting.push({uid:room.users.length,name:u.name,skin:u.skin})
    room.users.push(u)
    if(a==='create')room.ownerProof=signature(room)
    w.send(JSON.stringify({token,code:room.code}))
   }
   clearTimeout(authTimer);r=room;if(r.g)clearLegacyBreak(r.g,Date.now());peers.set(u.key,w);note(r,u.name+' rejoint la table');sync(r);return
  }
  if(peers.get(u.key)!==w)return
  if(r.g&&clearLegacyBreak(r.g,Date.now()))sync(r)
  const i=r.users.indexOf(u)
  if(w.bufferedAmount>524288)return w.terminate()
  if(a==='state')return w.send(JSON.stringify({...snapshot(r,i),stateReply:true}))
  if(a==='ping'){
   // Always acknowledge the heartbeat, including when a blind update is due.
   const pong={pong:Date.now()}
   if(Number.isSafeInteger(m.echo))pong.echo=m.echo
   w.send(JSON.stringify(pong))
   if(r.g&&!r.g.tables&&!r.g.paused&&m.level!==undefined&&m.level!==(r.g.first||0)+Math.floor((Date.now()-r.g.start)/(r.g.levelMs||240000)))w.send(JSON.stringify(snapshot(r,i)))
   return
  }
  if(r.launchAt&&a!=='leave')return error('Départ imminent')
  if(a==='reaction'&&['♥','☺','★'].includes(m.symbol)&&!limit('reaction'+u.key,5)){
   const [g,seat]=locate(r.g,i)
   if(r.g&&!g)return error('Table terminée')
   const targets=g?g.ps.map(p=>r.users[p.uid??p.i]):r.users
   for(const x of targets)if(online(x))peers.get(x.key).send(JSON.stringify({reaction:m.symbol,sender:seat}))
   return
  }
  if(i===0&&owned(r)&&a==='broadcast'&&r.g&&typeof m.text==='string'&&m.text.trim()&&!limit(u.key,5)){
   const text=m.text.replace(/[\x00-\x1f]/g,' ').slice(0,120)
   note(r,'Annonce • '+text)
   for(const x of r.users)if(online(x))peers.get(x.key).send(JSON.stringify({announcement:text}))
  }else if(i===0&&owned(r)&&a==='refresh'&&r.g&&!limit('refresh'+u.key,3)){
   broadcast(r)
   console.info(JSON.stringify({event:'admin',a,id:r.g.id}))
   return
  }else if(a==='chat'&&typeof m.text==='string'&&m.text.trim()&&!limit(u.key,8))note(r,m.text.replace(/[\x00-\x1f]/g,' ').slice(0,160),i)
  else if(a==='pause'&&r.g&&owned(r)&&i===0&&m.id===r.g.id&&m.seq===r.g.seq&&toggle(r.g,Date.now())){
   note(r,r.g.paused?'Pause demandée par l’hôte':'Le tournoi reprend')
  }else if(!r.g&&owned(r)&&i===0&&a==='settings'){
   const rules=validate(r,m)
   if(!rules)return error('Format incompatible avec les places ou les options')
   if(![5000,10000,20000,50000].includes(m.buy)||![0,1,3].includes(m.first)||typeof m.locked!=='boolean')return error('Réglages refusés')
   const priorDelay=r.delay
   if(m.delay!==undefined){
    if(![-1,0,15,30].includes(m.delay))return error('Délai invalide')

   }
   const cap=m.cap??tableSeats(r.cap)
   const turnMs=m.turnMs??r.turnMs??30000,bankMs=m.bankMs??r.bankMs??30000
   if(![15000,30000,45000,60000].includes(turnMs)||![0,15000,30000,60000].includes(bankMs))return error('Durées invalides')
   if(m.delay!==undefined)r.delay=m.delay<0?null:m.delay
   if(JSON.stringify(rules)!==JSON.stringify(options(r))||priorDelay!==r.delay||cap!==tableSeats(r.cap)||turnMs!==(r.turnMs??30000)||bankMs!==(r.bankMs??30000)||m.buy!==(r.buy||20000)||m.first!==(r.first||0)){
    r.users.forEach(x=>x.ready=false)
    r.rules=rules;r.cap=cap;r.turnMs=turnMs;r.bankMs=bankMs;r.buy=m.buy;r.first=m.first
    note(r,'Nouveaux réglages • confirmez à nouveau')
   }
   r.locked=m.locked
  }else if(!r.g&&owned(r)&&i===0&&a==='remove'){
   const index=r.users.findIndex(x=>x.seat===m.seat)
   if(index<=0)return error('Siège inconnu')
   if(r.users[index].ready)return error('Expulsion refusée • ce joueur est déjà prêt')
   const [guest]=r.users.splice(index,1)
   const peer=peers.get(guest.key)
   peers.delete(guest.key)
   if(peer){peer.send(JSON.stringify({error:'Accès retiré'}));peer.close()}
   // Keep the host's admissions setting and disassociate messages from the old seat.
   for(const m of r.chat){
    if(m.i===index){m.i=-1;m.text=guest.name+' · '+m.text}
    else if(m.i>index)m.i--
   }
   note(r,guest.name+' retiré du salon')
  }else if(a==='ready'&&!r.g){
   u.ready=!u.ready
   if(options(r).mode==='Sit & Go'&&r.users.length===capacity(r)&&owned(r)&&r.users.every(x=>online(x)&&x.ready))begin(r)
  }else if(a==='start'&&!r.g&&owned(r)&&i===0&&options(r).mode!=='Sit & Go'&&r.users.length>=2&&r.users.every(x=>online(x)&&x.ready)){
   begin(r)
  }else if(a==='again'&&owned(r)&&i===0&&r.g?.phase==='end'){
   delete r.g;r.users=r.users.filter(x=>!x.left);r.chat=[];r.users.forEach(x=>x.ready=false);note(r,'Nouveau tournoi')
  }else if(a==='leave'&&(!r.g||r.g.phase==='end')){
   delete r.launchAt
   if(i===0){
    rooms.delete(r.code)
    archive(r)
    for(const user of r.users){
     const peer=peers.get(user.key)
     peers.delete(user.key)
     if(peer&&peer!==w){peer.send(JSON.stringify({error:'Table fermée'}));peer.close()}
    }
   }else if(r.g){
    // Retain the completed ranking for the other players.
    u.left=true
   }else{
    peers.delete(u.key);r.users.splice(i,1)
    r.chat=[];sync(r)
   }
   return w.close()
  }else if(r.g&&['addon','rebuy','show','rabbit'].includes(a)&&extras(r.g,i,m)){
   note(r,u.name+' • '+({addon:'Add-on demandé',rebuy:'Recave demandée',show:'Cartes montrées',rabbit:'Rabbit Hunt'})[a])
  }else if(!r.g||!play(r.g,i,m)){
   // A delayed or invalid bet must not leave the client on a stale turn.
   // State and deadline are authoritative; never execute the same sequence twice.
   if(r.g&&step(r.g,Date.now()))sync(r)
   w.send(JSON.stringify({...snapshot(r,i),stateReply:true}))
   return error('Action refusée • table resynchronisée')
  }else{
   u.ack=m.id+':'+m.seq
   if(r.g.tables){
    const [table]=locate(r.g,i)
    if(table.phase==='play')return sync(r,table)
   }
  }
  if(['settings','pause','remove','broadcast','start','again'].includes(a)){
   const event={at:Date.now(),a,id:r.g?.id,seat:u.seat}
   r.audit=[...(r.audit||[]),event].slice(-200)
   console.info(JSON.stringify({event:'admin',...event}))
  }
  sync(r)
 })
 w.on('close',()=>{
  if(!u||peers.get(u.key)!==w)return
  if(u===r.users[0]&&r.g?.paused&&!r.g.breakUntil){toggle(r.g,Date.now());note(r,'Reprise après déconnexion de l’hôte')}
  delete r.launchAt
  peers.delete(u.key);u.ready=false;u.off=Date.now();note(r,u.name+' hors ligne');sync(r)
 })
})
setInterval(()=>{
 const now=Date.now()
 for(const r of rooms.values()){
  if(r.launchAt&&now>=r.launchAt){
   if(owned(r)&&r.users.length>=2&&r.users.every(x=>online(x)&&x.ready))launch(r)
   else delete r.launchAt
   sync(r)
   continue
  }
  if(!r.g&&!r.users.some(online)){
   if(now-r.saved>86400000){rooms.delete(r.code);archive(r)}
   continue
  }
  if(r.g&&step(r.g,now))sync(r)
  else if(!r.g&&r.users.some((x,i)=>i>0&&!online(x)&&now-(x.off||r.saved)>LOBBY_RECONNECT_MS)){
   r.users=r.users.filter((x,i)=>i===0||online(x)||now-(x.off||r.saved)<=LOBBY_RECONNECT_MS)
   r.chat=[];sync(r)
  }
 }
},100)
setInterval(()=>{
 for(const [k,v] of rates)if(v.end<Date.now())rates.delete(k)
 const now=Date.now()
 // A single missed transport pong is common on congested/mobile connections;
 // accept either protocol traffic or a pong as proof of liveness.
 for(const w of wss.clients){if(now-w.lastSeen>45000)w.terminate();else if(w.readyState===1)w.ping()}
},15000)
setInterval(()=>stream(rooms,Date.now()),1000)
httpd.listen(process.env.PORT||8080,()=>console.log('Royale ready'))
