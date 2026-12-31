# Local 10-player integration through actual Godot UI and WebSockets.
extends SceneTree
var guests=[]
var snapshots={}
var app
func _initialize():
 call_deferred("run")
func pump():
 for i in guests.size():
  var peer=guests[i]
  peer.poll()
  while peer.get_available_packet_count():
   var msg=JSON.parse_string(peer.get_packet().get_string_from_utf8())
   if msg is Dictionary and msg.has("users"): snapshots[i+1]=msg
func wait_for(check:Callable,timeout=10000):
 var start=Time.get_ticks_msec()
 while not check.call():
  pump()
  if Time.get_ticks_msec()-start>timeout:return false
  await process_frame
 return true
func send_guest(i,m):
 guests[i-1].send_text(JSON.stringify(m))
func fail(message):
 printerr(message)
 quit(1)
func run():
 root.size=Vector2i(844,390)
 app=load("res://main.tscn").instantiate()
 root.add_child(app)
 app.sound=false
 app.music.stop()
 app.endpoint="ws://127.0.0.1:"+OS.get_environment("PORT") if OS.has_environment("PORT") else "ws://127.0.0.1:8080"
 app.nick="Host10"
 app.connect_room("create",OS.get_environment("OWNER_KEY"))
 if not await wait_for(func():return app.state.has("users")): fail("create failed");return
 if app.drawer!="modes":fail("host choice missing");return
 app.confirm_mode()
 if app.drawer!="" or app.state.rules.mode!="Classique" or app.state.rules.variant!="No Limit":fail("default mode not accepted");return
 for i in range(1,10):
  var peer=WebSocketPeer.new()
  guests.append(peer)
  peer.connect_to_url(app.endpoint)
  if not await wait_for(func():return peer.get_ready_state()==WebSocketPeer.STATE_OPEN):fail("connect failed");return
  send_guest(i,{"a":"join","code":app.code,"name":"Guest"+str(i),"skin":i})
  if not await wait_for(func():return app.state.users.size()==i+1 and snapshots.has(i)):fail("join failed");return
 app.send({"a":"ready"})
 for i in range(1,10):send_guest(i,{"a":"ready"})
 if not await wait_for(func():return app.state.users.all(func(u):return u.ready)):fail("ready failed");return
 app.send({"a":"start"})
 if not await wait_for(func():return app.state.has("g")):fail("start failed");return
 var streets={}
 for k in 300:
  var g=app.state.g
  if g.phase=="end":break
  if not is_instance_valid(app.clock_label):fail("table not drawn");return
  var seq=g.seq
  if g.phase=="play":
   streets[g.board.size()]=true
   var i=int(g.turn)
   if i!=0 and not await wait_for(func():return snapshots[i].has("g") and snapshots[i].g.seq==seq):fail("guest stale");return
   var live=g if i==0 else snapshots[i].g
   var l=live.legal
   var all_in=g.board.size()==5 or g.hand>1
   var action="raise" if all_in and l.raise else ("call" if l.call else "check")
   if i==0:
    if app.bet_controls.is_empty() or app.bet_controls.any(func(control):return control.disabled if control is BaseButton else not control.editable):fail("host controls absent");return
    app.bet_move(action,int(l.max),g.id,seq)
   else:send_guest(i,{"a":action,"id":g.id,"seq":seq,"n":int(l.max)})
  if not await wait_for(func():return app.state.g.seq!=seq or app.state.g.phase=="end",12000):fail("tournament stalled");return
 if app.state.g.phase!="end" or streets.size()!=4:fail("incomplete tournament");return
 if not await wait_for(func():return app.view=="final"):fail("final screen not shown");return
 var winners=app.state.g.ps.filter(func(p):return p.place==1 and p.stack==200000)
 if winners.size()!=1:fail("ranking wrong");return
 app.send({"a":"state"})
 await create_timer(.3).timeout
 if app.view!="final":fail("final screen lost");return
 app.send({"a":"again"})
 if not await wait_for(func():return app.view=="lobby" and not app.state.has("g")):fail("replay failed");return
 if app.drawer!="modes":fail("mode choice missing on replay");return
 print("Godot tournament: ten seats, four streets, all-in, final ranking, replay OK")
 for peer in guests:peer.close()
 app.ws.close()
 app.queue_free()
 await process_frame
 quit(0)
