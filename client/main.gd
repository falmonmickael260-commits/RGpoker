extends Control

const GOLD = Color("efcc86")
const IVORY = Color("fff7e6")
const INK = Color("091419")
const DIM = Color("adc0bd")
const MINT = Color("7fe8bd")
const SERIF = preload("res://art/DejaVuSerif.ttf")
const SANS = preload("res://art/DejaVuSans.ttf")
const CAST = preload("res://art/players.png")
const TABLE = preload("res://art/table.png")
const HALL = preload("res://art/lounge.png")
const SOUNDS = [preload("res://art/deal.wav"),preload("res://art/chip.wav"),preload("res://art/win.wav"),preload("res://art/room.wav")]
var compact=false
var drawer=""
var logical=Vector2(1600,900)
var ui = Control.new()
var cfg = ConfigFile.new()
var ws = WebSocketPeer.new()
var endpoint = "ws://127.0.0.1:8080"
var nick = "Alex"
var skin = 2
var quality = 2
var sound = true
var token = ""
var code = ""
var pending = {}
var state = {}
var last_packet = 0
var last_ping = 0
var attempts = 0
var retry = 0
var sync_time = 0
var clock_label
var action_time
var chat_entry
var draft = ""
var muted = []
var notice
var music = AudioStreamPlayer.new()
var current_seq = -1
var wager = 0
var view = "home"
var selected = 0
var last_chat = ""
var old_hand = -1
var old_board = 0
var old_result = false
var previous = []
var fresh = false
var old_id = ""

func _ready():
 add_child(ui)
 resized.connect(reflow)
 measure()
 if OS.has_feature("web"):
  endpoint = str(JavaScriptBridge.eval("location.origin.replace(/^http/, 'ws')"))
 cfg.load("user://royale.cfg")
 nick = cfg.get_value("p","nick",nick)
 skin = cfg.get_value("p","skin",skin)
 quality = cfg.get_value("p","quality",2)
 endpoint = cfg.get_value("p","url",endpoint)
 sound = cfg.get_value("p","sound",true)
 code = cfg.get_value("p","code","")
 var saved_token = cfg.get_value("p","token","")
 add_child(music)
 music.stream = SOUNDS[3]
 music.finished.connect(func(): music.play())
 if sound: music.play()
 menu()
 Engine.max_fps = 30 if quality == 0 else 60
 if saved_token:
  menu("join")
  toast("Ressaisis le code du salon pour reprendre ta place")

func save():
 for pair in [["nick",nick],["skin",skin],["quality",quality],["url",endpoint],["sound",sound]]:
  cfg.set_value("p",pair[0],pair[1])
 cfg.save("user://royale.cfg")
 Engine.max_fps = 30 if quality == 0 else 60

func fx(k):
 if not sound: return
 var player = AudioStreamPlayer.new()
 add_child(player)
 player.stream = SOUNDS[k]
 player.finished.connect(player.queue_free)
 player.play()

func put(node,x,y,w,h,parent=ui):
 parent.add_child(node)
 node.position = Vector2(x,y)
 node.size = Vector2(w,h)
 if not node is BaseButton and not node is LineEdit and not node is Range and not node is ScrollContainer:
  node.mouse_filter = Control.MOUSE_FILTER_IGNORE
 return node

func box(bg,border=Color.TRANSPARENT,r=10):
 var style = StyleBoxFlat.new()
 style.bg_color = bg
 style.border_color = border
 style.set_border_width_all(1)
 style.set_corner_radius_all(r)
 return style

func panel(x,y,w,h,bg=Color("091419ed"),border=Color("584c38"),r=12):
 var p = put(Panel.new(),x,y,w,h)
 p.add_theme_stylebox_override("panel",box(bg,border,r))
 return p

func txt(s,x,y,w,h,sz=20,col=IVORY,serif=false,parent=ui):
 var l = put(Label.new(),x,y,w,h,parent)
 l.clip_text = true
 l.text = str(s)
 l.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
 l.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
 l.add_theme_font_override("font",SERIF if serif else SANS)
 l.add_theme_font_size_override("font_size",sz)
 l.add_theme_color_override("font_color",col)
 return l

func btn(s,x,y,w,h,fn,primary=false,sz=20):
 var b = put(Button.new(),x,y,w,h)
 b.text = s
 b.add_theme_font_override("font",SANS)
 b.add_theme_font_size_override("font_size",sz)
 b.add_theme_stylebox_override("normal",box(GOLD if primary else Color("102328f5"),GOLD if primary else Color("7d6948")))
 b.add_theme_stylebox_override("hover",box(IVORY if primary else Color("21423e"),GOLD))
 b.add_theme_stylebox_override("pressed",box(Color("b59052"),GOLD))
 for k in ["font_color","font_hover_color","font_pressed_color"]:
  b.add_theme_color_override(k,INK if primary else IVORY)
 b.pressed.connect(fn)
 b.mouse_default_cursor_shape = CURSOR_POINTING_HAND
 return b

func input(s,x,y,w,h,limit):
 var l = put(LineEdit.new(),x,y,w,h)
 l.max_length = limit
 l.text = s
 l.alignment = HORIZONTAL_ALIGNMENT_CENTER
 l.add_theme_font_size_override("font_size",21)
 l.add_theme_stylebox_override("normal",box(Color("15292b"),Color("856e49")))
 return l

func pic(t,x,y,w,h):
 var p = put(TextureRect.new(),x,y,w,h)
 p.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
 p.texture = t
 return p

func actor(k,x,y,w):
 var a = AtlasTexture.new()
 a.atlas = CAST
 var row = int(k)/4
 var ry = [25,423,833][row]
 a.region = Rect2(int(k)%4*313.5+3,ry,307,[382,397,407][row])
 a.filter_clip = true
 var p = pic(a,x-w/2.0,y,w,w*1.25)
 if quality>0:
  var tw = p.create_tween().set_loops()
  tw.tween_property(p,"position:y",y-3.0,1.6+k*.05).set_trans(Tween.TRANS_SINE)
  tw.tween_property(p,"position:y",float(y),1.6+k*.05).set_trans(Tween.TRANS_SINE)
 return p

func measure():
 var available=size
 var portrait=size.y>size.x
 if portrait: available=Vector2(size.y,size.x)
 var css=available
 if OS.has_feature("web"):
  var ratio=float(JavaScriptBridge.eval("window.devicePixelRatio || 1"))
  css/=maxf(ratio,1.0)
 compact=css.x<1150 or css.y<615 or portrait or OS.has_feature("mobile") or available.aspect()<1.55
 ui.rotation=PI/2 if portrait else 0
 ui.position=Vector2(size.x,0) if portrait else Vector2.ZERO
 var small=compact and view in ["home","table","lobby","join","owner"]
 logical=Vector2(1200,660) if small else Vector2(1600,900)
 var fit=Vector2(available.x/logical.x,available.y/logical.y)
 # Limit distortion on ultrawide devices and square tablets.
 fit.x=minf(fit.x,fit.y*1.24)
 fit.y=minf(fit.y,fit.x*1.18)
 var offset=(available-logical*fit)/2
 ui.position+=offset.rotated(ui.rotation)
 ui.size=logical
 ui.scale=fit

func reflow():
 if not is_node_ready(): return
 if is_instance_valid(chat_entry): draft=chat_entry.text
 if state:
  if view=="final": final_view()
  else: redraw()
 else: menu(view)

func reset():
 measure()
 for n in ui.get_children():
  ui.remove_child(n)
  n.queue_free()
 clock_label = null
 action_time = null
 chat_entry = null
 pic(HALL,-200,-320,logical.x+400,logical.y+640)
 panel(-200,-320,logical.x+400,logical.y+640,Color("02090e66"),Color.TRANSPARENT,0)

func toast(s):
 if is_instance_valid(notice): notice.queue_free()
 notice = txt(s,logical.x/2-400,4,800,48,23,GOLD)
 notice.add_theme_stylebox_override("normal",box(INK,GOLD))
 var tw = notice.create_tween()
 tw.tween_interval(3)
 tw.tween_callback(notice.queue_free)

func menu(page="home"):
 view = page
 reset()
 if page=="owner":
  var cx=logical.x/2
  var cy=logical.y/2
  panel(cx-406,cy-293,812,586)
  txt("Ouvrir une table",cx-380,cy-254,760,68,41,GOLD,true)
  txt("Accès réservé au propriétaire",cx-380,cy-183,760,53,25,DIM)
  var key_field=input("",cx-339,cy-100,678,87,8)
  key_field.secret=true
  key_field.virtual_keyboard_type=LineEdit.KEYBOARD_TYPE_NUMBER
  key_field.placeholder_text="Code privé à 8 chiffres"
  key_field.text_submitted.connect(create_private.bind(key_field))
  btn("Créer la table",cx-339,cy+19,678,86,func(): create_private(key_field.text,key_field),true,29)
  btn("Retour",cx-339,cy+138,678,82,menu.bind("home"),false,25)
  return
 if page=="join" and compact:
  panel(232,36,736,588)
  btn("‹ Retour",255,58,172,78,menu.bind("home"),false,25)
  txt("Rejoindre un salon",292,144,616,78,43,GOLD,true)
  var entry=input("",322,244,556,86,4)
  entry.virtual_keyboard_type=LineEdit.KEYBOARD_TYPE_NUMBER
  entry.placeholder_text="Code à 4 chiffres"
  entry.add_theme_font_size_override("font_size",34)
  entry.text_submitted.connect(join_room)
  btn("Rejoindre",322,358,556,91,func(): join_room(entry.text),true,30)
  btn(nick+"   ·   Modifier le profil",322,483,556,80,menu.bind("profile"),false,25)
  return
 if page=="home" and compact:
  compact_home()
  return
 if page=="home":
  pic(TABLE,-248,276,1290,645)
  txt("♦",0,46,810,68,58,GOLD)
  txt("R O Y A L E",0,112,810,104,86,GOLD,true)
  txt("T E X A S   H O L D ’ E M     /     N O   L I M I T",0,223,810,40,20)
  panel(980,80,518,740)
  txt("SALON PRIVÉ",1000,117,478,54,31,GOLD,true)
  actor(skin,1160,190,126)
  txt(nick,1170,223,275,44,28)
  txt("10 000 jetons",1170,271,275,32,18,DIM)
  btn("Créer un salon",1030,374,418,70,menu.bind("owner"),true,24)
  for j in range(4):
   btn(["Rejoindre un salon","Personnaliser mon personnage","Paramètres","Règles du poker"][j],1030,462+73*j,418,58,menu.bind(["join","profile","settings","rules"][j]))
  txt("2 – 10 JOUEURS      •      JETONS FICTIFS",1030,758,418,32,16,DIM)
  return
 panel(190,55,1220,790)
 btn("‹   Retour",225,86,145,52,menu.bind("home"))
 txt({"profile":"Votre personnage","settings":"Paramètres","join":"Rejoindre un salon","rules":"Texas Hold’em"}[page],390,80,820,70,40,GOLD,true)
 if page=="profile":
  actor(skin,495,200,302)
  var name_field = input(nick,315,615,360,60,14)
  name_field.text_changed.connect(func(v): nick=v)
  for j in 12:
   var x = 732+j%4*155
   var y = 185+int(j/4)*176
   btn("",x,y,142,165,choose.bind(j),j==skin)
   actor(j,x+71,y+4,124)
  btn("Valider",580,744,440,64,validate_profile,true)
 elif page=="join":
  txt("Code à 4 chiffres",400,251,800,45,24,DIM)
  var field = input("",555,321,490,80,4)
  field.virtual_keyboard_type=LineEdit.KEYBOARD_TYPE_NUMBER
  field.grab_focus()
  btn("Rejoindre",555,430,490,68,func(): join_room(field.text),true)
  field.text_submitted.connect(join_room)
  btn(nick+"   ·   Modifier le profil",555,524,490,60,menu.bind("profile"))
 elif page=="settings":
  txt("Adresse du serveur",380,208,840,50)
  var url = input(endpoint,380,270,840,64,240)
  btn("Sons   ·   "+("Oui" if sound else "Non"),380,412,396,65,func(): toggle_sound(url.text))
  btn("Graphismes   ·   "+["Faibles","Moyens","Élevés"][quality],824,412,396,65,func(): cycle_quality(url.text))
  btn("Enregistrer",570,620,460,68,func(): set_url(url.text),true)
 else:
  var lines = ["Chaque joueur commence avec 10 000 jetons. Aucun rachat.","Les blindes commencent à 10 / 20 et augmentent toutes les 7 minutes.","Deux cartes privées, puis cinq communes en trois étapes (3, 1, 1).","À chaque tour, suivez, relancez ou couchez-vous. Sans mise, passez la parole.","Après 30 secondes, parole automatique si possible, sinon abandon de la main.","Une relance doit au moins égaler la dernière hausse complète, sauf tapis.","À tapis, vous ne pouvez gagner que les parts couvertes par votre mise.","La meilleure main de cinq cartes gagne. Les égalités partagent le pot.","De la plus forte à la plus faible","Quinte flush royale • Quinte flush • Carré • Full • Couleur","Quinte • Brelan • Double paire • Paire • Carte haute","Le dernier joueur en possession de jetons remporte le tournoi."]
  for j in lines.size(): txt(lines[j],215,178+51*j,1170,48,23,GOLD if j in [8,11] else IVORY)

func choose(j):
 skin=j
 menu("profile")

func validate_profile():
 nick=nick.strip_edges()
 if not nick: nick="Alex"
 save()
 menu()

func set_url(url):
 if not(url.begins_with("wss://") or url.begins_with("ws://")):
  toast("Adresse WebSocket invalide")
  return
 endpoint=url
 save()
 menu()

func cycle_quality(url):
 endpoint=url
 quality=(quality+1)%3
 menu("settings")

func toggle_sound(url):
 endpoint=url
 sound=not sound
 if sound: music.play()
 else: music.stop()
 menu("settings")

func join_room(s):
 code=s.strip_edges()
 if code.length()!=4 or not code.is_valid_int():
  toast("Entre les quatre chiffres du salon")
  return
 if code==cfg.get_value("p","code",""):
  token=cfg.get_value("p","token","")
 connect_room("resume" if token else "join")

func create_private(secret,field):
 if secret.length()!=8:
  toast("Saisis ton code privé à 8 chiffres")
  return
 if not endpoint.begins_with("wss://") and endpoint not in ["ws://localhost:8080","ws://127.0.0.1:8080"]:
  toast("Connexion sécurisée WSS requise")
  return
 field.clear()
 connect_room("create",secret)

func connect_room(a,secret=""):
 if ws.get_ready_state()!=WebSocketPeer.STATE_CLOSED: ws.close()
 ws=WebSocketPeer.new()
 pending={"a":a,"name":nick,"code":code,"skin":skin,"token":token}
 if a=="create": pending["ownerKey"]=secret
 last_packet=Time.get_ticks_msec()
 retry=last_packet+min(10000,1000*(1<<mini(4,attempts)))+randi_range(0,350)
 attempts+=1
 if ws.connect_to_url(endpoint)!=OK: toast("Connexion impossible")

func send(m):
 if ws.get_ready_state()==WebSocketPeer.STATE_OPEN: ws.send_text(JSON.stringify(m))

func home():
 drawer=""
 send({"a":"leave"})
 ws.close()
 ws=WebSocketPeer.new()
 token=""
 code=""
 cfg.set_value("p","token","")
 cfg.set_value("p","code","")
 pending={}
 state={}
 muted=[]
 save()
 menu()

func duration(ms):
 var sec=maxi(0,ceili(ms/1000.0))
 return "%02d:%02d" %[sec/60,sec%60]

func _process(_delta):
 ws.poll()
 var now=Time.get_ticks_msec()
 if (token or pending) and ws.get_ready_state()!=WebSocketPeer.STATE_CLOSED and now-last_packet>16000:
  ws.close()
  ws=WebSocketPeer.new()
  retry=now
 if token and now-last_ping>5000 and not pending:
  last_ping=now
  send({"a":"ping","level":state.g.levelNow if state.has("g") else -1})
 if ws.get_ready_state()==WebSocketPeer.STATE_OPEN:
  if pending:
   send(pending)
   pending={}
  while ws.get_available_packet_count():
   var msg=JSON.parse_string(ws.get_packet().get_string_from_utf8())
   if not msg is Dictionary: continue
   last_packet=now
   attempts=0
   if msg.has("pong"):
    if state:
     sync_time=now
     state.now=msg.pong
    continue
   if msg.has("error"):
    toast(msg.error)
    if msg.error in ["Session expirée","Table fermée"]: home();toast(msg.error)
    continue
   if msg.has("token"):
    token=msg.token
    code=msg.code
    cfg.set_value("p","token",token)
    cfg.set_value("p","code",code)
    save()
    continue
   var focused=is_instance_valid(chat_entry) and chat_entry.has_focus()
   if is_instance_valid(chat_entry): draft=chat_entry.text
   state=msg
   sync_time=now
   if state.has("g"): table_view()
   else: lobby()
   if focused and is_instance_valid(chat_entry):
    chat_entry.grab_focus()
    chat_entry.caret_column=draft.length()
 elif ws.get_ready_state()==WebSocketPeer.STATE_CLOSED and now>=retry:
  if token and ws.get_close_code()==4002:
   home()
   toast("Session ouverte ailleurs")
   return
  if token:
   toast("Reconnexion…")
   connect_room("resume")
  elif pending:
   toast("Serveur indisponible")
   pending={}
 if is_instance_valid(clock_label) and state.has("g"):
  var g=state.g
  var t=state.now+now-sync_time
  var wait_ms=g.change-t
  clock_label.text="Niv. %d    %d / %d    →    %d / %d    %s" %[g.level+1,g.bb/2,g.bb,g.pending if g.levelNow>g.level else g.next,2*(g.pending if g.levelNow>g.level else g.next),duration(wait_ms) if g.levelNow==g.level else "main suivante"]
  if is_instance_valid(action_time):
   action_time.text=duration(g.until-t)

func lobby():
 view="lobby"
 reset()
 if compact:
  compact_lobby()
  return
 txt("R O Y A L E",30,20,300,65,35,GOLD,true)
 btn("Quitter",1380,28,170,54,home)
 panel(50,108,1130,734)
 txt("VOTRE CODE",100,128,250,42,18,DIM)
 txt(code,100,175,250,54,39,GOLD,true)
 btn("Copier",370,158,150,58,copy_code)
 txt("%d / 10 participants"%state.users.size(),681,157,414,60,28)
 var ready=state.users.size()>=2
 for i in state.users.size():
  var u=state.users[i]
  var x=180+i%5*216
  var y=255+int(i/5)*218
  actor(u.skin,x,y,114)
  txt(("♦ " if i==state.host else "")+u.name,x-102,y+143,204,32,20)
  txt(("Prêt" if u.ready else "En attente") if u.on else "Hors ligne",x-96,y+174,192,32,17,MINT if u.ready else DIM)
  ready=ready and u.ready and u.on
 btn("Annuler mon accord" if state.users[state.me].ready else "Je suis prêt",145,733,415,71,send.bind({"a":"ready"}),true,23)
 if state.host==state.me:
  var b=btn("Lancer le tournoi",647,733,415,71,send.bind({"a":"start"}),ready,23)
  b.disabled=not ready
 else: txt("L’hôte lance le tournoi",640,733,420,71)
 chat(110)

func copy_code():
 if OS.has_feature("web"):
  JavaScriptBridge.eval("navigator.clipboard.writeText('"+code+"')")
 else: DisplayServer.clipboard_set(code)
 toast("Code du salon   "+code)

func chat(y):
 panel(1200,y,374,840-y)
 txt("Conversation",1215,y+9,344,43,23,GOLD,true)
 var scroll=put(ScrollContainer.new(),1214,y+59,344,593-y)
 var list=VBoxContainer.new()
 scroll.add_child(list)
 for m in state.chat:
  if m.i>=0 and int(m.i) in muted: continue
  var line=Label.new()
  line.custom_minimum_size.x=316
  line.autowrap_mode=TextServer.AUTOWRAP_WORD_SMART
  line.add_theme_font_size_override("font_size",18)
  line.add_theme_color_override("font_color",DIM if m.i<0 else IVORY)
  line.text=("" if m.i<0 else state.users[m.i].name+"  ·  ")+m.text
  list.add_child(line)
 scroll.set_deferred("scroll_vertical",100000)
 chat_entry=input(draft,1215,663,253,48,160)
 chat_entry.placeholder_text="Message"
 chat_entry.text_submitted.connect(post)
 btn("→",1478,663,80,48,submit_chat,true)
 for j in 3:
  var emoji=["♥","☺","★"][j]
  btn(emoji,1215+j*63,720,55,47,post.bind(emoji),false,24)
 btn("Masquer…",1406,720,151,47,filters,false,17)
 txt("Salon   "+code,1210,778,350,48,18,DIM)
 if state.chat:
  var last=state.chat.back()
  var key=str(state.chat.size())+str(last)
  if key!=last_chat and last.i>=0 and not int(last.i) in muted and last.text in ["♥","☺","★"]:
   var l=txt(last.text,1000,400,130,110,78,GOLD)
   var tw=l.create_tween().set_parallel()
   tw.tween_property(l,"position:y",140,1.8)
   tw.tween_property(l,"modulate:a",0,1.8)
  last_chat=key

func submit_chat():
 post(chat_entry.text)

func post(s):
 if not s.strip_edges(): return
 draft=""
 chat_entry.text=""
 send({"a":"chat","text":s})

func filters():
 panel(1200,145,374,690,INK,GOLD)
 for j in state.users.size():
  btn(("Afficher " if j in muted else "Masquer ")+state.users[j].name,1220,165+j*58,330,50,toggle_mute.bind(j))
 btn("Fermer",1220,761,330,54,redraw,true)

func toggle_mute(i):
 if i in muted: muted.erase(i)
 else: muted.append(i)
 redraw()

func redraw():
 if state.has("g"): table_view()
 else: lobby()

func fly(p,origin,delay=0.0):
 if quality==0: return
 var target=p.position
 p.position=origin
 p.modulate.a=0
 var tw=p.create_tween()
 tw.tween_interval(delay)
 tw.tween_property(p,"modulate:a",1,.05)
 tw.tween_property(p,"position",target,.29).set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_OUT)

func card(c,x,y,w,lit,delay=-1.0):
 var h=w*1.41
 var p=panel(x,y,w,h,Color("fffaf0") if c else Color("662132"),GOLD if lit or not c else IVORY,6)
 if lit:
  var s=p.get_theme_stylebox("panel").duplicate()
  s.shadow_color=GOLD
  s.shadow_size=9
  p.add_theme_stylebox_override("panel",s)
 if c:
  var suit={"s":"♠","c":"♣","h":"♥","d":"♦"}[c[1]]
  var col=Color("c12440") if c[1] in ["h","d"] else INK
  txt("10" if c[0]=="T" else c[0],0,0,w,h*.49,int(w*.54),col,true,p)
  txt(suit,0,h*.4,w,h*.57,int(w*.68),col,false,p)
 else: txt("♦",0,0,w,h,int(.7*w),GOLD,false,p)
 if delay>=0: fly(p,Vector2(571,207),delay)
 return p

func chip(x,y):
 var p=panel(x,y,25,25,Color("ad2430"),IVORY,13)
 txt("◉",0,-1,25,26,19,IVORY,false,p)
 return p

func table_view():
 var g=state.g
 if g.phase=="end" and old_result:
  final_view()
  return
 view="table"
 reset()
 fresh=old_hand!=g.hand or old_id!=g.id
 var changed=current_seq!=g.seq or fresh
 var reveal=g.phase!="play" and not old_result
 if fresh:
  old_board=0
  previous=[]
 current_seq=g.seq
 old_id=g.id
 old_hand=g.hand
 old_result=g.phase!="play"
 if reveal: fx(2)
 elif fresh or old_board<g.board.size(): fx(0)
 elif changed: fx(1)
 if compact:
  compact_table(g,changed,reveal)
  return
 panel(15,9,1560,64)
 txt("R O Y A L E",25,12,225,56,26,GOLD,true)
 txt("Main %d   •   %d en jeu"%[g.hand,g.ps.filter(func(p):return p.stack+p.total>0).size()],243,14,285,53,19)
 clock_label=txt("",545,14,625,52,21,GOLD)
 txt(("Spectateur  ·  %de"%g.ps[state.me].place) if g.ps[state.me].place else "Tournoi privé",1190,15,374,51,21,MINT)
 var tbl=pic(TABLE,37,84,1120,629)
 if fresh and quality==2:
  var t=tbl.create_tween()
  t.tween_property(tbl,"position:y",80,.35)
  t.tween_property(tbl,"position:y",84,.35)
 panel(1200,89,374,267)
 txt("Historique",1214,97,346,45,22,GOLD,true)
 var lines=g.log.slice(maxi(0,g.log.size()-6))
 for j in lines.size(): txt(lines[j],1210,145+j*32,355,31,17,IVORY if j==lines.size()-1 else DIM)
 chat(366)
 var total=0
 for p in g.ps: total+=p.total
 var lit=[]
 for res in g.result: lit.append_array(res.cards)
 if not g.result:
  txt("POT   %d"%total,402,360,394,43,26,GOLD,true)
  if g.pots.size()>1 and g.ps.any(func(q):return not q.stack and q.total):
   txt(" + ".join(g.pots.map(func(v):return str(int(v)))),335,393,530,27,16)
 else:
  var r=g.result[0]
  txt(g.ps[r.i].name+"   +%d   ·   "%r.amount+r.name,347,357,500,54,20,GOLD)
 for j in 5:
  var x=413+j*75
  if j<g.board.size(): card(g.board[j],x,425,65,g.board[j] in lit,(j-old_board)*.13 if j>=old_board else -1)
  else: panel(x,425,65,92,Color("00181548"),Color("c6bea866"))
 old_board=g.board.size()
 var slots=[[600,554],[345,541],[133,443],[124,237],[314,88],[862,88],[1065,237],[1060,443],[853,541],[600,88]]
 var layouts=[[],[],[0,4],[0,4,5],[0,2,5,7],[0,2,4,5,7],[0,2,3,5,6,7],[0,2,3,4,5,6,7],[0,1,2,3,5,6,7,8],[0,1,2,3,4,5,6,7,8],[0,1,2,3,4,9,5,6,7,8]]
 for j in g.ps.size():
  var i=(int(state.me)+j)%g.ps.size()
  var p=g.ps[i]
  var slot=layouts[g.ps.size()][j]
  var xy=slots[slot]
  if g.ps.size()==10:
   xy=[[600,554],[345,541],[133,443],[124,251],[123,75],[353,75],[837,75],[1067,75],[1060,335],[853,541]][j]
  seat(g,p,xy[0],xy[1],j==0,changed,reveal,lit)
 previous=g.ps.duplicate(true)
 controls(g,total,changed)
 if g.phase=="end":
  var tw=ui.get_child(0).create_tween()
  tw.tween_interval(3)
  tw.tween_callback(final_view)

func seat(g,p,x,y,mine,changed,reveal,lit):
 var active=g.turn==p.i
 var winner=g.result.any(func(r): return r.i==p.i)
 var on=state.users[p.i].on
 var w=115 if mine else 101
 var portrait=actor(p.skin,x-31,y,w)
 if p.fold: portrait.modulate=Color("85878c")
 if active or winner:
  portrait.modulate=Color(1.22,1.18,1.09)
 if changed and not fresh and previous and quality:
  if previous[p.i].bet!=p.bet or winner or p.place!=previous[p.i].place:
   var tw=portrait.create_tween()
   tw.tween_property(portrait,"rotation",-.09 if winner else .06,.18)
   tw.tween_property(portrait,"rotation",0,.23)
  if previous[p.i].bet>p.bet:
   var moving=chip(586,376)
   fly(moving,Vector2(x,y+100))
   var fade=moving.create_tween()
   fade.tween_interval(.36)
   fade.tween_property(moving,"modulate:a",0,.12)
  if previous[p.i].status!=p.status and p.status=="Tapis": toast(p.name+"   ♦   TAPIS")
  if not previous[p.i].place and p.place>1: toast(p.name+" termine en position "+str(int(p.place)))
 if winner and reveal:
  var payout=chip(x,y+100)
  fly(payout,Vector2(580,380),.4)
 var cw=51 if mine else 36
 if p.initial and (not p.fold or mine):
  for j in 2:
   var c=p.cards[j] if p.cards else ""
   var delay=(p.i+j*g.ps.size())*.045 if fresh else (p.i*.09 if reveal and c and not mine else -1)
   card(c,x+3+j*(cw+2),y+105-cw*1.35,cw,c in lit,delay)
 elif changed and previous and not previous[p.i].fold and quality:
  var back=card("",x+10,y+65,33,false)
  var tw=back.create_tween()
  tw.tween_property(back,"position",Vector2(583,240),.36)
  tw.tween_callback(back.queue_free)
 var bg=Color("184537f9") if active else Color("091419fa")
 panel(x-106,y+110,212,80,bg,GOLD if active or winner else Color("796343"))
 var role=("D " if g.d==p.i else "")+("PB" if g.sbSeat==p.i else ("GB" if g.bbSeat==p.i else ""))
 txt(p.name+" "+role,x-103,y+111,206,27,16,GOLD if active else IVORY)
 txt("%d   •   %d mis"%[p.stack,p.bet],x-103,y+137,206,25,16,MINT)
 var status=p.status if on else "Hors ligne"
 if p.place>1: status="%de · Éliminé"%p.place
 if active:
  action_time=txt("",x-101,y+160,78,27,17,GOLD)
  status="À jouer" if on else "Hors ligne"
 txt(status,x-27 if active else x-103,y+160,132 if active else 206,27,16,GOLD if active or winner or status=="Tapis" else DIM)
 if p.bet:
  var ch=chip(x-105,y+86)
  if changed: fly(ch,Vector2(x-40,y+58))

func move(a,n=0):
 var g=state.g
 send({"a":a,"n":n,"seq":g.seq,"id":g.id})

func controls(g,total,changed):
 panel(22,753,1155,129)
 if not g.legal:
  var s="Prochaine main…" if g.turn<0 else "À "+g.ps[g.turn].name+" de jouer"
  if g.result:
   var results=[]
   for r in g.result: results.append(g.ps[r.i].name+" +%d · "%r.amount+r.name)
   s="     /     ".join(results)
  txt(s,38,765,1120,95,21,GOLD,true)
  return
 var l=g.legal
 btn("Se coucher",39,778,180,79,move.bind("fold"))
 btn("Suivre %d"%l.call if l.call else "Parole",231,778,205,79,move.bind("call" if l.call else "check"),true)
 if not l.raise: return
 if changed: wager=l.min
 var slider=put(HSlider.new(),467,829,424,32)
 slider.min_value=l.min
 slider.max_value=l.max
 slider.step=1
 slider.value=wager
 var label="Relancer à " if g.price else "Miser "
 var confirm=btn(label+str(int(wager)),916,777,242,80,confirm_raise,true)
 slider.value_changed.connect(func(v): wager=v;confirm.text=label+str(int(v)))
 for j in 4:
  var v=[l.min,g.price+floor((total+l.call)*.5),g.price+total+l.call,l.max][j]
  btn(["Min","½ pot","Pot","Tapis"][j],461+j*110,766,101,46,slider.set_value.bind(clamp(v,l.min,l.max)),false,18)

func confirm_raise():
 move("raise",int(wager))

func final_view():
 if not state.has("g") or state.g.phase!="end": return
 view="final"
 reset()
 var ranking=state.g.ps.duplicate()
 ranking.sort_custom(func(a,b): return a.place<b.place)
 var win=ranking[0]
 txt("♛",60,95,463,140,110,GOLD)
 var champ=actor(win.skin,290,244,336)
 fly(champ,Vector2(120,890))
 txt(win.name,22,678,550,72,48,GOLD,true)
 txt("VAINQUEUR DU TOURNOI",20,758,550,48,22)
 panel(574,75,980,733)
 txt("Classement final",600,96,937,77,43,GOLD,true)
 var rows=[["Rang","Pseudo","Gagnées","Jouées","Pot max.","Meilleure main","Durée"]]
 for p in ranking: rows.append([int(p.place),p.name,int(p.won),int(p.played),int(p.big),p.comb,duration(p.seconds*1000)])
 for j in rows.size():
  for k in 7: txt(rows[j][k],[586,654,836,940,1026,1132,1396][k],185+j*45,[66,181,100,84,105,260,134][k],43,17,GOLD if j<=1 else IVORY)
 btn("Menu principal",634,704,385,68,home)
 if state.host==state.me: btn("Rejouer",1078,704,404,68,send.bind({"a":"again"}),true)

func compact_home():
 pic(TABLE,-198,167,988,494)
 txt("R O Y A L E",0,17,605,91,67,GOLD,true)
 txt("TEXAS HOLD’EM    •    NO LIMIT",0,107,605,48,24)
 panel(640,19,532,621)
 actor(skin,743,30,112)
 txt(nick,816,53,332,58,32)
 txt("2 – 10 joueurs",816,110,332,40,23,DIM)
 btn("Créer un salon",668,185,476,82,menu.bind("owner"),true,29)
 for j in 4:
  btn(["Rejoindre un salon","Personnage","Paramètres","Règles du poker"][j],668,281+87*j,476,75,menu.bind(["join","profile","settings","rules"][j]),false,27)

func toggle_drawer(which):
 drawer="" if drawer==which else which
 redraw()

func compact_table(g,changed,reveal):
 if changed and g.turn==state.me: drawer=""
 pic(TABLE,55,43,1090,522)
 panel(6,2,1188,60)
 txt("Main %d  ·  %d en jeu"%[g.hand,g.ps.filter(func(p):return p.stack+p.total>0).size()],10,4,270,55,23)
 clock_label=txt("",278,4,617,55,23,GOLD)
 btn("Journal",905,3,155,57,toggle_drawer.bind("log"),drawer=="log",23)
 btn("Chat",1066,3,126,57,toggle_drawer.bind("chat"),drawer=="chat",23)
 var total=0
 var lit=[]
 for p in g.ps: total+=p.total
 for res in g.result: lit.append_array(res.cards)
 panel(403,218,394,47,Color("07171bf5"),Color("aa8951"),20)
 txt("Pot   %d"%total if not g.result else g.result[0].name,330,218,540,47,30,GOLD,true)
 for j in 5:
  var x=386+j*88
  if j<g.board.size(): card(g.board[j],x,270,78,g.board[j] in lit,(j-old_board)*.13 if j>=old_board else -1)
  else: panel(x,270,78,110,Color("00181548"),Color("c6bea866"))
 if g.pots.size()>1 and g.ps.any(func(q):return not q.stack and q.total):
  txt(" + ".join(g.pots.map(func(v):return str(int(v)))),298,380,602,34,21)
 old_board=g.board.size()
 var slots=[[600,417],[248,417],[137,292],[137,178],[137,67],[404,67],[796,67],[1063,67],[1063,234],[952,417]]
 var layouts=[[],[],[0,5],[0,5,6],[0,2,6,8],[0,2,5,6,8],[0,1,3,6,8,9],[0,1,3,5,6,8,9],[0,1,3,4,6,7,8,9],[0,1,3,4,5,6,7,8,9],[0,1,2,3,4,5,6,7,8,9]]
 for j in g.ps.size():
  var i=(int(state.me)+j)%g.ps.size()
  var xy=slots[layouts[g.ps.size()][j]]
  compact_seat(g,g.ps[i],xy[0],xy[1],j==0,reveal,lit)
 previous=g.ps.duplicate(true)
 compact_controls(g,total,changed)
 if drawer=="log":
  panel(274,71,652,460,INK,GOLD)
  var lines=g.log.slice(-10)
  for j in lines.size(): txt(lines[j],280,84+j*43,640,42,24)
 elif drawer=="chat":
  compact_chat()
 if g.phase=="end":
  var tw=ui.get_child(0).create_tween()
  tw.tween_interval(3)
  tw.tween_callback(final_view)

func compact_seat(g,p,x,y,mine,reveal,lit):
 var active=g.turn==p.i
 var winner=g.result.any(func(r):return r.i==p.i)
 var on=state.users[p.i].on
 var w=338 if mine else 260
 var left=x-w/2
 panel(left,y,w,106,Color("164a3e") if active else Color("08171cf5"),GOLD if active or winner else Color("736044"))
 var face=actor(p.skin,left+42,y+1,80)
 if p.fold: face.modulate=Color("85878c")
 var role=("D " if g.d==p.i else "")+("PB" if g.sbSeat==p.i else ("GB" if g.bbSeat==p.i else ""))
 var tx=left+82
 var tw=157 if mine else 174
 txt(p.name,tx,y+1,tw,27,21,GOLD if active else IVORY)
 txt("%d  ·  %d"%[p.stack,p.bet],tx,y+27,tw,26,20,MINT)
 var status=p.status if on else "Absent"
 if p.place>1: status="%de"%p.place
 txt(role,tx,y+54,tw,23,18,GOLD)
 if active: action_time=txt("",tx,y+76,tw,28,23,GOLD)
 else: txt(status,tx,y+76,tw,28,20,GOLD if winner or status=="Tapis" else DIM)
 if p.initial and (not p.fold or mine):
  var cw=47 if mine else (35 if p.cards else 20)
  for j in 2:
   var c=p.cards[j] if p.cards else ""
   var delay=(p.i+j*g.ps.size())*.04 if fresh else (p.i*.08 if reveal and c and not mine else -1)
   card(c,(left+236 if mine else left+4)+j*(cw+2),y+102-cw*1.41,cw,c in lit,delay)
 if winner and reveal: fly(chip(left+60,y+70),Vector2(586,245))
 if p.bet and not fresh and previous and previous[p.i].bet!=p.bet:
  var moving=chip(583,218)
  fly(moving,Vector2(x,y+40))
  moving.create_tween().tween_property(moving,"modulate:a",0,.25).set_delay(.35)

func compact_controls(g,total,changed):
 var l=g.legal
 panel(5,530,1190,127)
 if not g.legal:
  var s="Prochaine main…" if g.turn<0 else "À "+g.ps[g.turn].name+" de jouer"
  if g.ps[state.me].place>1: s="Spectateur   •   "+s
  if g.result:
   s="   /   ".join(g.result.map(func(r):return g.ps[r.i].name+" +%d"%r.amount))
  txt(s,14,542,1170,100,29,GOLD,true)
  return
 btn("Se coucher",13,545,182,98,move.bind("fold"),false,25)
 btn("Suivre %d"%l.call if l.call else "Parole",202,545,223,98,move.bind("call" if l.call else "check"),true,25)
 if not l.raise: return
 if changed: wager=l.min
 var slider=put(HSlider.new(),447,604,475,48)
 var rail=box(Color("415657"),Color.TRANSPARENT,6)
 rail.content_margin_top=6
 rail.content_margin_bottom=6
 slider.add_theme_stylebox_override("slider",rail)
 var handle=Image.create(36,36,false,Image.FORMAT_RGBA8)
 for x in 36:
  for y in 36:
   if Vector2(x,y).distance_to(Vector2(17.5,17.5))<17: handle.set_pixel(x,y,GOLD)
 var icon=ImageTexture.create_from_image(handle)
 slider.add_theme_icon_override("grabber",icon)
 slider.add_theme_icon_override("grabber_highlight",icon)
 slider.min_value=l.min
 slider.max_value=l.max
 slider.step=1
 slider.value=wager
 var label="Relancer à" if g.price else "Miser"
 var confirm=btn(label+"\n"+str(int(wager)),946,545,239,98,confirm_raise,true,26)
 slider.value_changed.connect(func(v): wager=v;confirm.text=label+"\n"+str(int(v)))
 for j in 4:
  var v=[l.min,g.price+floor((total+l.call)*.5),g.price+total+l.call,l.max][j]
  btn(["Min","½ pot","Pot","Tapis"][j],436+j*126,535,119,65,slider.set_value.bind(clamp(v,l.min,l.max)),false,24)

func compact_chat():
 panel(287,68,626,456,INK,GOLD)
 var rows=state.chat.filter(func(m):return not int(m.i) in muted).slice(-6)
 for j in rows.size():
  var m=rows[j]
  var who="" if m.i<0 else state.users[m.i].name+"   "
  txt(who+m.text,299,79+43*j,600,42,22)
 chat_entry=input(draft,298,343,456,76,160)
 chat_entry.placeholder_text="Message"
 chat_entry.text_submitted.connect(post)
 btn("Envoyer",762,343,140,76,submit_chat,true,23)
 for j in 3:
  var emoji=["♥","☺","★"][j]
  btn(emoji,300+j*115,434,105,73,post.bind(emoji),false,30)
 btn("Masquer…",650,434,250,73,compact_mute,false,24)

func compact_mute():
 panel(287,68,626,456,INK,GOLD)
 for j in state.users.size():
  btn(("Afficher " if j in muted else "Masquer ")+state.users[j].name,294+308*(j%2),81+int(j/2)*87,302,78,toggle_mute.bind(j),false,20)

func compact_lobby():
 panel(8,6,1184,648)
 txt(code,24,21,250,76,45,GOLD,true)
 btn("Copier",283,19,170,77,copy_code,false,26)
 txt("%d / 10 joueurs"%state.users.size(),466,20,325,76,28)
 btn("Chat",804,19,172,77,toggle_drawer.bind("chat"),drawer=="chat",26)
 btn("Quitter",992,19,172,77,home,false,26)
 var ready=state.users.size()>=2
 for j in state.users.size():
  var u=state.users[j]
  var x=136+232*(j%5)
  var y=103+int(j/5)*211
  actor(u.skin,x,y,113)
  txt(("♦ " if j==state.host else "")+u.name,x-112,y+138,224,34,24)
  txt(("Prêt" if u.ready else "En attente") if u.on else "Hors ligne",x-114,y+170,228,34,22,MINT if u.ready else DIM)
  ready=ready and u.ready and u.on
 btn("Annuler mon accord" if state.users[state.me].ready else "Je suis prêt",38,540,540,92,send.bind({"a":"ready"}),true,29)
 if state.host==state.me:
  var b=btn("Lancer le tournoi",622,540,540,92,send.bind({"a":"start"}),ready,29)
  b.disabled=not ready
 else: txt("L’hôte lance le tournoi",622,540,540,92,25)
 if drawer=="chat": compact_chat()
