extends RefCounted
# Keep timestamps across UI rebuilds. Only public state and our own seat are available.
const THROW = .31
const TURN = .19
const PUSH = .29
const SWEEP = .37
const PAY = .55
var now = 0.0
var busy_until = 0.0
var pockets = {}
var board = {}
var flights = []
var cues = []
var opened = {}
var collecting_until = -1.0

func advance(delta):
 now += delta
 for j in range(flights.size()-1,-1,-1):
  if flights[j].end <= now: flights.remove_at(j)

func play_cues(effect):
 # One transient per frame at most, even just after a slow frame.
 var cue=null
 for j in range(cues.size()-1,-1,-1):
  if cues[j][0]<=now:
   if now-cues[j][0]<.13:cue=cues[j]
   cues.remove_at(j)
 if cue:effect.call(cue[1],cue[2],cue[3])

func clear():
 busy_until=now
 pockets.clear()
 board.clear()
 opened.clear()
 flights.clear()
 cues.clear()
 collecting_until = -1.0

func deal(g):
 var order = []
 for j in range(1,g.ps.size()+1):
  var i = (int(g.d)+j)%g.ps.size()
  if g.ps[i].initial: order.append(i)
 var gap = minf(.12,.54/maxi(1,order.size()))
 for j in order.size():
  pockets[order[j]] = [now+j*gap, now+(j+order.size())*gap]
  for start in pockets[order[j]]:
   cues.append([start,0,.96+.03*(j%4),-12])

func flight(kind,i,amount,start,duration,base=0):
 flights.append({"kind":kind,"i":i,"amount":int(amount),"base":int(base),"start":start,"end":start+duration})

func observe(g,prev,old_board,fresh,restoring,quality):
 if fresh or restoring or not quality:clear()
 if restoring or not quality:return
 if fresh:
  # Entering a running game must not repeat a deal or a payout.
  var bomb=g.get("rule")=="Bomb Pot" and g.board.size()==3
  if g.phase=="play" and (not g.board or bomb) and g.ps.all(func(p):return p.get("last")==null):
   deal(g)
   for p in g.ps:
    if p.bet:flight("push",int(p.i),p.bet,now,PUSH)
    if bomb and p.total:flight("sweep",int(p.i),p.total,now,SWEEP)
   if bomb:
    for j in 3:
     board[j]=now+.65+j*.107
     cues.append([board[j],0,1.03,-7])
  return
 if prev.size()!=g.ps.size():return
 var paid = not g.result.is_empty() and prev.any(func(p):return p.total>0)
 var swept = false
 var pushed = false
 for p in g.ps:
  var i=int(p.i)
  var before=prev[i]
  if p.fold and not before.fold:
   flight("fold",i,0,now,.32)
  if p.cards and not before.cards:opened[i]=now
  if p.bet>before.bet:
   flight("push",i,p.bet-before.bet,now,PUSH,before.bet)
   pushed=true
  elif not p.bet and (g.board.size()>old_board or paid or g.phase=="runout"):
   # A final call and the next street can arrive in one snapshot.
   var added=maxi(0,int(p.total-before.total))
   if paid and g.get("history",[]):
    var actions=g.history[0].get("actions",[])
    if actions and actions[-1].i==i and actions[-1].a=="call" and actions[-1].street==old_board:
     added=maxi(0,int(actions[-1].total-before.bet))
   if added>0:flight("push",i,added,now,.21,before.bet)
   if before.bet+added>0:
    var start=now+(.21 if added>0 else 0.0)
    flight("sweep",i,before.bet+added,start,SWEEP)
    collecting_until=maxf(collecting_until,start+SWEEP)
    swept=true
 if swept:cues.append([now+.19,1,1.08,-3])
 elif pushed:cues.append([now+.08,1,.97,-4])
 for j in range(old_board,g.board.size()):
  board[j]=now+(.21 if swept else .03)+(j-old_board)*.107
  cues.append([board[j],0,1.03,-7])
 if paid:
  var after=maxf(collecting_until,now+.20)
  cues.append([after+.19,1,.87,-2])
  for j in g.result.size():
   var award=g.result[j]
   flight("pay",int(award.i),award.amount,after+minf(.30,j*.09),PAY)

# The timeline drives only visual nodes. Input and network processing never wait on it.
func play(node,start,duration,apply):
 var elapsed=now-start
 if elapsed>=duration:
  apply.call(1.0)
  return
 busy_until=maxf(busy_until,start+duration)
 var progress=clampf(elapsed/duration,0,1)
 apply.call(progress)
 var tw=node.create_tween()
 tw.tween_method(apply,progress,1.0,duration*(1.0-progress)).set_delay(maxf(-elapsed,0.0))

func animate_card(app,face,code,source,source_width,start,flip_only=false):
 if start==null or not app.quality:return
 var travel=0.0 if flip_only else THROW
 var duration=travel+(TURN if code else 0.0)
 if now>=start+duration:return
 var target=face.position
 var angle=face.rotation
 var scale=face.scale
 var half=face.size*.5
 var back=face if not code else app.card("",target.x,target.y,face.size.x,false)
 var ratio=source_width/face.size.x
 var direction=signf((target+half-source).x)
 var high=app.quality==2
 var from=source-half
 var arc=clampf(from.distance_to(target)*.13,18,70)
 face.visible=false
 back.z_index=2
 play(back,start,duration,func(u):
  var time=u*duration
  var t=minf(1,time/travel) if travel>0 else 1.0
  var spin=clampf((time-travel)/TURN,0,1)
  var lift=4*t*(1-t)
  var slide=1.0-pow(1-t,2.1)
  var pos=from.lerp(target,slide)
  if high:pos.y-=arc*lift
  var width=cos(PI*spin)
  var flipping=code and width<0
  back.visible=not flipping and (t>0 or flip_only)
  back.position=pos
  back.rotation=angle+(1-slide)*.16+direction*lift*.30
  back.scale=(Vector2.ONE*ratio).lerp(scale,slide)
  back.scale.x*=maxf(.015,width)
  if code:
   face.visible=flipping
   face.scale=Vector2(scale.x*maxf(.015,-width),scale.y)
   if high:
    var curl=sin(PI*spin)
    back.position.y-=half.y*.13*curl
    face.position.y=target.y-half.y*.13*curl
   if u>=1.0:
    face.position=target
    face.scale=scale
    back.queue_free()
  elif u>=1.0:
   face.visible=true
   face.z_index=0
 )

func pocket(app,face,code,source,width,seat,j):
 # JSON seat numbers are floats. Dictionary keys must match the integer deal order.
 seat=int(seat)
 if code and opened.has(seat):
  animate_card(app,face,code,source,width,opened[seat]+.06*j,true)
 elif pockets.has(seat):
  animate_card(app,face,code,source,width,pockets[seat][j])

func draw_deck(app,center,w):
 var half=Vector2(w*.5,w*.705)
 for k in range(4,0,-1):
  var xy=center-half+Vector2(-k*.6,k*1.22)
  var edge=app.panel(xy.x,xy.y,w,w*1.41,Color("d1c5ae"),Color("796853"),4)
  edge.pivot_offset=half
  edge.rotation=.16
 var top=app.card("",center.x-half.x,center.y-half.y,w,false)
 top.rotation=.16

func slide_chips(app,event,source,target,initial,final):
 var paying=event.kind=="pay"
 var pushing=event.kind=="push"
 var pile=app.chip(0,0,event.amount,3 if paying else 1)
 pile.z_index=3
 var high=app.quality==2
 var lift=clampf(source.distance_to(target)*.055,5,21)
 play(pile,event.start,event.end-event.start,func(t):
  var slide=1-pow(1-t,2.4) if pushing else smoothstep(0.0,1.0,t)
  var bounce=sin(PI*t)
  pile.visible=t>0 or (event.kind=="sweep" and event.start<=app.motion.now)
  pile.position=source.lerp(target,slide)-pile.pivot_offset
  if high:
   pile.position.y-=lift*bounce
   pile.position.x+=sin(TAU*t)*3.0
  pile.scale=Vector2.ONE*lerpf(initial,final,slide)*(1+.09*bounce)
  pile.modulate.a=1.0-smoothstep(.82 if pushing else .78,1.0,t)
  if t>=1.0:pile.queue_free()
 )
