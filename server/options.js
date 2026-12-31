const MAX_SEATS=10
const allowedSeats=[4,6,8,MAX_SEATS]
// Room capacity is distinct from the number of seats at one physical table.
const tableSeats=cap=>allowedSeats.includes(cap)?cap:MAX_SEATS
const modes=['Classique','Turbo','Hyper Turbo','Deep Stack','Heads-up','Bounty','Freezeout','Sit & Go']
const rotation=['No Limit','Pot Limit','Bomb Pot']
const variants=[...rotation,'Tapis ou Fold','Mix']
function handRule(variant,hand){
 return variant==='Mix'?rotation[(hand-1)%rotation.length]:variant||'No Limit'
}
const defaults={variant:'No Limit',mode:'Classique',levelMs:240000,rebuys:0,addon:false,late:0,theme:-1}
function options(r){return {...defaults,...r.rules}}
function capacity(r){
 const {mode}=options(r)
 return mode==='Heads-up'?2:mode==='Sit & Go'?tableSeats(r.cap):100
}
function validate(r,m){
 const o=options(r)
 for(const k of Object.keys(defaults))if(m[k]!==undefined)o[k]=m[k]
 const cap=m.cap??tableSeats(r.cap)
 if(!allowedSeats.includes(cap))return null
 if(!variants.includes(o.variant)||!modes.includes(o.mode)||![60000,120000,240000,360000,600000].includes(o.levelMs)||
 ![0,1,2,3,-1].includes(o.rebuys)||typeof o.addon!=='boolean'||![0,5,10,20].includes(o.late)||
 ![-1,0,1,2].includes(o.theme))return null
 if(o.mode==='Freezeout'&&(o.rebuys||o.addon)||['Heads-up','Sit & Go'].includes(o.mode)&&o.late)return null
 if(capacity({rules:o,cap})<r.users.length)return null
 return o
}
module.exports={handRule,MAX_SEATS,tableSeats,options,capacity,validate}
