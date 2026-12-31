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
 root.size=Vector2i(844,390)
 app=load("res://main.tscn").instantiate()
 root.add_child(app)
 app.sound=false
 app.music.stop()
 app.endpoint="ws://127.0.0.1:18088"
 app.nick="Options"
 app.connect_room("create",OS.get_environment("OWNER_KEY"))
 await wait_for(func():return app.state.has("users"))
 await click_button("Profil")
 await click_button("Fermer")
 await click_button("Gérer")
 await click_button("Format")
 for mode in ["Turbo","Hyper Turbo","Deep Stack","Heads-up","Bounty","Freezeout","Sit & Go","Classique"]:
  await click_button(mode)
  await wait_for(func():return app.state.rules.mode==mode)
  print(mode," ",app.state.buy," ",app.state.rules.levelMs)
 await click_button("Variante")
 for variant in ["Pot Limit","Tapis ou Fold","Bomb Pot","Mix","No Limit"]:
  await click_button(variant)
  await wait_for(func():return app.state.rules.variant==variant)
  print("Variante ",variant)
 await click_button("Retour")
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
 app.ws.close()
 app.queue_free()
 await process_frame
 quit(0)
