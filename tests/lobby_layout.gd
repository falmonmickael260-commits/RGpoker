# Run from the repository root with godot --headless --path client --script ../tests/lobby_layout.gd
# Layout-only fixtures. tests/options.gd covers actual server transitions.
extends SceneTree
var app
var failed=false
var screens=0

func _initialize():
 call_deferred("run")

func check_controls():
 screens+=1
 var buttons=[]
 var bounds=Rect2(Vector2(-1,-1),app.logical+Vector2(2,2))
 for n in app.ui.get_children():
  if not (n is Button or n is Label):continue
  if not bounds.encloses(n.get_rect()):
   printerr(root.size," ",app.drawer," outside: ",n.text," ",n.get_rect())
   failed=true
  if not n is Button:continue
  for other in buttons:
   if other.get_rect().intersects(n.get_rect()):
    printerr(root.size," ",app.drawer," overlap: ",other.text," / ",n.text)
    failed=true
  buttons.append(n)
 if buttons.is_empty():
  printerr("Missing controls ",app.drawer)
  failed=true

func run():
 app=load("res://main.tscn").instantiate()
 root.add_child(app)
 app.set_process(false)
 app.music.stop()
 app.code="1234"
 app.state={"users":[{"name":"Hôte","skin":0,"ready":false,"on":true,"seat":"0"}],"me":0,"host":0,"rules":{"mode":"Hyper Turbo","variant":"Tapis ou Fold","theme":-1,"levelMs":60000,"rebuys":0,"addon":false,"late":0},"buy":20000,"capacity":100,"cap":10,"first":0,"locked":false,"chat":[],"profile":{"mine":null,"top":[]},"turnMs":30000,"bankMs":30000,"delay":-1}
 for resolution in [Vector2i(320,568),Vector2i(390,844),Vector2i(844,390),Vector2i(1024,768),Vector2i(1600,900)]:
  root.size=resolution
  await process_frame
  app.quality=0 if resolution.x==320 else 2
  app.state.users=[]
  app.drawer=""
  for count in [1,2,5,6,10,11,100]:
   while app.state.users.size()<count:
    var j=app.state.users.size()
    app.state.users.append({"name":"WWWWWWWWWWWWWW","skin":j%12,"ready":j%3!=0,"on":j%5!=1,"seat":str(j)})
   app.page_index=int((count-1)/10)
   app.lobby()
   check_controls()
   if app.page_index!=int((count-1)/10):failed=true
   await process_frame
  app.init_mode_choice()
  app.lobby()
  check_controls()
  if resolution.y>resolution.x:
   app.state.profile.mine={"played":116,"won":18,"rank":2,"score":172,"best":1,"events":12,"wins":1,"finals":3,"big":14000,"comb":"Couleur","vpip":14,"pfr":8,"three":1,"chances":5,"allInWins":3,"kos":2,"points":10,"results":[{"score":172}],"badges":["Première main","Champion","Royale","Roi du bluff","100 mains","10 titres"]}
   if not app.upright or app.ui.rotation!=0:failed=true
   for page in ["manage","formats","career","chat","chat_filters","variants"]:
    app.drawer=page
    app.lobby()
    check_controls()
  app.drawer=""
 app.queue_free()
 await process_frame
 if not failed:print("Lobby layouts OK: ",screens," screens")
 quit(1 if failed else 0)
