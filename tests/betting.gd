# Local regression: run a test server at 127.0.0.1:8080 with OWNER_KEY set.
# godot --headless --path client --script ../tests/betting.gd
extends SceneTree
var guest=WebSocketPeer.new()
var joined=false
var room_state={}
func wait_for(check:Callable,timeout_ms:int=10000)->bool:
 var start=Time.get_ticks_msec()
 while not check.call():
  guest.poll()
  while guest.get_available_packet_count():
   var m=JSON.parse_string(guest.get_packet().get_string_from_utf8())
   if m is Dictionary and m.has("users"): room_state=m
  if Time.get_ticks_msec()-start>timeout_ms: return false
  await process_frame
 return true
func _initialize():
 call_deferred("run")
func run():
 root.size=Vector2i(844,390) if OS.get_environment("BET_TEST_COMPACT")=="1" else Vector2i(1600,900)
 if OS.get_environment("BET_PORTRAIT")=="1": root.size=Vector2i(390,844)
 var app=load("res://main.tscn").instantiate()
 root.add_child(app)
 var test_cache=OS.get_environment("BET_CACHE")=="1"
 if test_cache:
  app.cache_table=true
  app.studio=false
 app.sound=false
 app.music.stop()
 app.endpoint="ws://127.0.0.1:"+OS.get_environment("PORT") if OS.has_environment("PORT") else "ws://127.0.0.1:8080"
 app.nick="HoteMises"
 var test_key=OS.get_environment("OWNER_KEY")
 if test_key.length()!=8: printerr("Set the local test OWNER_KEY");quit(12);return
 app.connect_room("create",test_key)
 if not await wait_for(func():return not app.state.is_empty() and not app.authenticating and app.token!=""):
  printerr("creation timeout");quit(1);return
 guest.connect_to_url(app.endpoint)
 if not await wait_for(func():return guest.get_ready_state()==WebSocketPeer.STATE_OPEN):
  printerr("guest socket timeout");quit(2);return
 guest.send_text(JSON.stringify({"a":"join","code":app.code,"name":"InviteMises","skin":3}))
 if not await wait_for(func():return app.state.users.size()==2 and not room_state.is_empty()):
  printerr("guest join timeout");quit(3);return
 var variant=OS.get_environment("BET_VARIANT")
 if variant:
  app.change_rule("variant",variant)
  if not await wait_for(func():return app.state.rules.variant==variant and room_state.rules.variant==variant):
   printerr("variant not applied");quit(20);return
 app.send({"a":"ready"});guest.send_text(JSON.stringify({"a":"ready"}))
 if not await wait_for(func():return app.state.users.all(func(u):return u.ready)):
  printerr("ready timeout");quit(4);return
 app.send({"a":"start"})
 if not await wait_for(func():return app.state.has("g") and room_state.has("g")):
  printerr("start timeout");quit(5);return
 if app.state.g.turn==1:
  var g=room_state.g
  if g.legal.get("shoveOnly",false):
   guest.send_text(JSON.stringify({"a":"raise","n":g.legal.max,"id":g.id,"seq":g.seq}))
  else:
   guest.send_text(JSON.stringify({"a":"call" if g.legal.call else "check","id":g.id,"seq":g.seq}))
 if not await wait_for(func():return app.state.g.turn==0 and app.state.g.legal!=null and app.bet_controls.size()>2):
  printerr("host turn timeout");quit(6);return
 if app.compact!=(OS.get_environment("BET_TEST_COMPACT")=="1"):
  printerr("wrong test layout");quit(13);return
 if test_cache:
  var surfaces=app.ui.find_children("*","SubViewport",true,false)
  if surfaces.size()!=1 or app.timer_ring.get_viewport()!=root or app.action_time.get_viewport()!=root:
   printerr("clock isolated from interactive viewport");quit(26);return
  var left=app.timer_fill.scale.x
  await create_timer(.2).timeout
  if app.timer_fill.scale.x>=left:printerr("frozen timer");quit(27);return
 var before=app.state.g.duplicate(true)
 if variant=="Tapis ou Fold":
  var shove:Button
  for c in app.bet_controls:
   if c is HSlider or c is Button and c.text.begins_with("Suivre"):
    printerr("invalid action exposed");quit(21);return
   if c is Button and c.text.begins_with("Tapis"):shove=c
  if not shove:printerr("missing all-in");quit(22);return
  shove.pressed.emit()
  if not await wait_for(func():return app.state.g.seq>before.seq and app.state.g.ps[0].stack==0):
   printerr("all-in missing");quit(23);return
  print("Tapis ou Fold OK")
  guest.close();app.ws.close();app.queue_free();await process_frame;quit(0);return
 if variant=="Pot Limit":
  if before.legal.max!=60 or app.bet_controls.any(func(c):return c is Button and c.text=="Tapis"):
   printerr("invalid pot limit controls");quit(24);return
 if variant=="Bomb Pot" and (before.board.size()!=3 or before.legal.call!=0):
  printerr("incorrect ante");quit(25);return
 var min_raise=int(before.legal.min)
 var confirm:Button
 for control in app.bet_controls:
  if control is Button and (control.text.begins_with("Relancer") or control.text.begins_with("Miser")):confirm=control
 if not is_instance_valid(confirm):printerr("confirm button absent");quit(7);return
 app.wager=min_raise
 confirm.pressed.emit()
 confirm.pressed.emit()
 if app.pending_bet.is_empty():printerr("no pending bet");quit(8);return
 if not await wait_for(func():return app.state.g.seq>before.seq and app.pending_bet.is_empty() and room_state.g.seq>before.seq):
  printerr("bet ack timeout");quit(9);return
 if app.state.g.ps[0].stack!=before.ps[0].stack-(min_raise-before.ps[0].bet) or app.state.g.turn==0:
  printerr("bet debit / turn wrong");quit(10);return
 print("Godot ","compact" if app.compact else "desktop"," confirmation button: debit once, active turn advanced, ack cleared")
 # Simulate a missing acknowledgement on a live connection: state request
 # unlocks the client without issuing another wager.
 app.pending_bet={"id":app.state.g.id,"seq":app.state.g.seq}
 app.bet_sync_at=Time.get_ticks_msec()-1
 if not await wait_for(func():return app.pending_bet.is_empty()):
  printerr("resync timeout");quit(11);return
 print("Godot resync: lost acknowledgement recovered without a second bet")
 # Clear the guest's turn so the host once again has live controls.
 var current=room_state.g
 if current.turn==1:
  guest.send_text(JSON.stringify({"a":"call" if current.legal.call else "check","id":current.id,"seq":current.seq}))
 if not await wait_for(func():return app.state.g.turn==0 and app.bet_controls.size()>0,1000):
  if app.state.g.turn==1:
   current=room_state.g
   guest.send_text(JSON.stringify({"a":"check","id":current.id,"seq":current.seq}))
 if not await wait_for(func():return app.state.g.turn==0 and app.bet_controls.size()>0):
  printerr("host controls absent");quit(14);return
 var button=app.bet_controls[0]
 var state_time=app.state.now
 app.send({"a":"state"})
 if not await wait_for(func():return app.state.get("stateReply",false) and app.state.now>state_time):
  printerr("state reply absent");quit(15);return
 if not is_instance_valid(button) or app.bet_controls[0]!=button:
  printerr("unchanged snapshot rebuilt controls");quit(16);return
 var saved=app.state.g.duplicate(true)
 var old_socket=app.ws
 var old_token=app.token
 app.ws.close()
 if not await wait_for(func():return app.ws!=old_socket and not app.authenticating and app.ws.get_ready_state()==WebSocketPeer.STATE_OPEN and app.state.users[0].on,16000):
  printerr("reconnect failed");quit(17);return
 if app.token!=old_token or app.state.g.id!=saved.id or app.state.g.ps[0].cards!=saved.ps[0].cards or app.state.g.ps[0].stack!=saved.ps[0].stack or app.state.g.seq!=saved.seq:
  printerr("reconnect did not restore seat/hand/stack/turn");quit(18);return
 if app.bet_controls.is_empty() or app.bet_controls.any(func(control):return control.disabled if control is BaseButton else not control.editable):
  printerr("betting controls stayed disabled after reconnect");quit(19);return
 print("Godot reconnect: same room, same cards, same stack, same turn; controls restored")
 guest.close();app.ws.close();app.queue_free();await process_frame;quit(0)
