extends SceneTree
var app
func _initialize():
 call_deferred("run")
func wait_for(check:Callable):
 var start=Time.get_ticks_msec()
 while not check.call():
  if Time.get_ticks_msec()-start>5000:
   printerr("Délai dépassé ",app.drawer)
   quit(2)
   return
  await process_frame
func click_button(prefix):
 for child in app.ui.get_children():
  if child is Button and child.text.begins_with(prefix) and not child.disabled:
   child.pressed.emit()
   await process_frame
   await process_frame
   return
 printerr("Bouton absent ",prefix)
 quit(3)
func run():
 root.size=Vector2i(1600,900) if OS.get_environment("OPTIONS_DESKTOP")=="1" else Vector2i(844,390)
 if OS.get_environment("OPTIONS_PORTRAIT")=="1":root.size=Vector2i(390,844)
 app=load("res://main.tscn").instantiate()
 root.add_child(app)
 app.sound=false
 app.music.stop()
 app.endpoint="ws://127.0.0.1:"+OS.get_environment("PORT") if OS.has_environment("PORT") else "ws://127.0.0.1:18088"
 app.nick="Options"
 app.connect_room("create",OS.get_environment("OWNER_KEY"))
 await wait_for(func():return app.state.has("users"))
 if app.drawer!="modes" or app.state.me!=app.state.host:
  printerr("Choix initial absent");quit(4);return
 # A second Godot client with an independent test profile joins during selection.
 var guest=load("res://main.tscn").instantiate()
 root.add_child(guest)
 guest.sound=false
 guest.music.stop()
 guest.endpoint=app.endpoint
 guest.nick="InviteOptions"
 guest.code=app.code
 guest.connect_room("join")
 guest.pending.profile=Crypto.new().generate_random_bytes(32).hex_encode()
 await click_button("Turbo")
 await wait_for(func():return guest.state.has("users") and app.state.users.size()==2)
 guest.open_mode_choice()
 if guest.drawer!="" or guest.state.me==guest.state.host or app.mode_pick.mode!="Turbo":
  printerr("Permissions ou sélection incorrectes");quit(8);return
 guest.toggle_drawer("formats")
 guest.toggle_drawer("variants")
 await click_button("Bomb Pot")
 if app.state.rules.mode!="Classique" or app.state.rules.variant!="No Limit":
  printerr("Choix appliqué avant validation");quit(5);return
 await click_button("Valider le mode")
 await wait_for(func():return app.drawer=="" and app.state.rules.mode=="Turbo" and app.state.rules.variant=="Bomb Pot")
 await wait_for(func():return guest.state.rules.mode=="Turbo" and guest.state.rules.variant=="Bomb Pot")
 if guest.drawer!="variants" or guest.ui.get_children().any(func(n):return n is Button and n.text=="Valider le mode"):
  printerr("L’invité doit rester en consultation");quit(9);return
 guest.toggle_drawer("variants")
 await click_button("Mode de jeu")
 await click_button("Classique")
 await click_button("Annuler")
 if app.drawer!="" or app.state.rules.mode!="Turbo":printerr("Annulation incorrecte");quit(6);return
 await click_button("Profil")
 await click_button("Fermer")
 for mode in ["Hyper Turbo","Deep Stack","Heads-up","Bounty","Freezeout","Sit & Go","Classique"]:
  await click_button("Mode de jeu")
  await click_button(mode)
  await click_button("Valider le mode")
  await wait_for(func():return app.drawer=="" and app.state.rules.mode==mode)
  print(mode," ",app.state.buy," ",app.state.rules.levelMs)
 await click_button("Gérer")
 await click_button("Format")
 await click_button("Capital")
 await wait_for(func():return app.state.buy==50000)
 for variant in ["Pot Limit","Tapis ou Fold","Bomb Pot","Mix","No Limit"]:
  await click_button("Mode de jeu")
  await click_button(variant)
  await click_button("Valider le mode")
  await wait_for(func():return app.drawer=="" and app.state.rules.variant==variant)
  if app.state.buy!=50000:printerr("Capital modifié");quit(7);return
  print("Variante ",variant)
 await click_button("Gérer")
 await click_button("Format")
 await click_button("Retard")
 await wait_for(func():return app.state.rules.late==5)
 await click_button("Recaves")
 await wait_for(func():return app.state.rules.rebuys==1)
 await click_button("Add-on")
 await wait_for(func():return app.state.rules.addon)
 await click_button("Feutre")
 await wait_for(func():return app.state.rules.theme==0)
 await click_button("Retour")
 await click_button("Fermer")
 print("Options OK")
 guest.ws.close()
 guest.queue_free()
 app.ws.close()
 app.queue_free()
 await process_frame
 quit(0)
