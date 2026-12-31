# Run with Godot 4.4.1 --headless --fixed-fps 30 --path client --script ../tests/table_motion.gd
extends SceneTree
const Motion=preload("res://table_motion.gd")
const Chips=preload("res://chips.gd")
var failures=0

func check(ok,message):
 if not ok:
  failures+=1
  printerr(message)

func _initialize():
 call_deferred("run")

func player(index,stack,bet=0):
 return {"i":index,"initial":stack,"last":null,"cards":[],"bet":bet,"total":bet,"fold":not stack}

func run():
 var m=Motion.new()
 var g={"d":2,"phase":"play","ps":[player(0,20000),player(1,0),player(2,20000),player(3,20000)],"board":[],"result":[]}
 # Same JSON representation as live WebSocket packets, including floating point seat IDs.
 g=JSON.parse_string(JSON.stringify(g))
 m.observe(g,[],0,true,false,2)
 check(m.pockets.keys()==[3,0,2],"Begin left of the button, skip bust seats")
 check(m.pockets[2][0]<m.pockets[3][1],"Finish first orbit before the second")
 var start=m.pockets.duplicate(true)
 m.advance(.05)
 m.observe(g,g.ps.duplicate(true),0,false,false,2)
 check(start==m.pockets,"Redraw must not restart the deal")
 var app=load("res://main.tscn").instantiate()
 root.add_child(app)
 app.set_process(false)
 app.music.stop()
 app.sound=false
 app.quality=2
 var face=app.card("As",200,80,73,false)
 var back=app.card("",700,140,22,false)
 var source=Vector2(400,190)
 m.pocket(app,face,"As",source,32,g.ps[0].i,0)
 m.pocket(app,back,"",source,32,g.ps[3].i,0)
 check(not face.visible and back.visible,"Deal hidden, including when seats are JSON floats")
 check(back.position!=Vector2(700,140),"Opponent card must travel from pack")
 check(back.mouse_filter==Control.MOUSE_FILTER_IGNORE,"Moving cards must not consume input")
 for frame in 26:await process_frame
 check(face.visible and face.scale==Vector2.ONE and face.position==Vector2(200,80),"Face up after landing")
 check(back.visible and back.position==Vector2(700,140),"Opponent receives a back")
 m.observe(g,[],0,true,true,2)
 check(m.pockets.is_empty() and m.flights.is_empty() and m.cues.is_empty(),"Reconnect must restore immediately")
 g.ps=[player(0,20000,10),player(1,20000,20)]
 g.d=0
 m.observe(g,[],0,true,false,1)
 check(m.pockets.keys()==[1,0],"Heads up follows server order")
 m.advance(2)
 var prev=g.ps.duplicate(true)
 g.ps[0].bet=0
 g.ps[0].total=20
 g.ps[1].bet=0
 g.board=["As","2d","3h"]
 m.observe(g,prev,0,false,false,2)
 check(m.board[0]<m.board[1] and m.board[1]<m.board[2],"Flop must be staggered")
 check(m.flights.filter(func(f):return f.kind=="push" and f.amount==10).size()==1,"Last call must reflect the difference")
 check(m.flights.filter(func(f):return f.kind=="sweep" and f.amount==20).size()==2,"Collect each stake once")
 m.advance(2)
 prev=g.ps.duplicate(true)
 g.ps[0].total=0
 g.ps[1].total=0
 g.result=[{"i":0,"amount":20},{"i":1,"amount":20}]
 g.phase="pause"
 g.history=[{"actions":[{"street":0,"a":"call","i":0,"amount":10,"total":20}]}]
 m.observe(g,prev,3,false,false,2)
 m.observe(g,g.ps.duplicate(true),3,false,false,2)
 check(m.flights.size()==2 and m.flights[0].i!=m.flights[1].i,"Split pot once per winner, no stale call")
 check(m.flights.all(func(f):return f.kind=="pay" and f.amount==20),"Payout amounts must match the server")
 m.advance(2)
 check(m.flights.is_empty(),"Clear transient events")
 m.observe(g,prev,3,false,false,0)
 check(m.flights.is_empty() and m.pockets.is_empty() and m.board.is_empty(),"Low graphics uses instant updates")
 var bomb={"rule":"Bomb Pot","d":0,"phase":"play","ps":[player(0,20000),player(1,20000)],"board":["Ah","Ks","7c"],"result":[]}
 for p in bomb.ps:p.total=20
 m.observe(bomb,[],0,true,false,2)
 check(m.pockets.size()==2 and m.board.size()==3,"Bomb Pot must deal pockets and flop")
 check(m.flights.size()==2 and m.flights.all(func(f):return f.kind=="sweep" and f.amount==20),"Collect both antes")
 m.observe(bomb,[],0,true,true,2)
 check(m.flights.is_empty() and m.board.is_empty(),"Reconnection cannot pay the ante twice")
 for amount in [0,1,5,10,20,30,250,675,10950,20000,200000,1234567]:
  var sum=0
  for group in Chips.groups(amount):sum+=group[1]*Chips.VALUES[group[0]]
  check(sum==amount,"Wrong denomination breakdown for "+str(amount))
 app.queue_free()
 await process_frame
 if not failures:print("OK: deal, flip, input, redraw, reconnect, stakes, split pots, low graphics")
 quit(1 if failures else 0)
