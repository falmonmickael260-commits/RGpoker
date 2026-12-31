extends Control

const INDEX=preload("res://art/index.ttf")
const ARENA=preload("res://arena.tscn")
const STOCK=preload("res://stock.gdshader")
var studio=false
var four_suits=true
const CLUB=preload("res://art/club.png")
const ART=preload("res://club_art.gd")
const FOIL=preload("res://foil.gdshader")
const DISPLAY=preload("res://art/cinzel.ttf")
const BODY=preload("res://art/outfit.ttf")
const GOLD = Color("f6d594")
const IVORY = Color("fff7e6")
const INK = Color("071325")
const DIM = Color("adc0bd")
const MINT = Color("84dcff")
const SERIF = preload("res://art/DejaVuSerif.ttf")
const SANS = preload("res://art/DejaVuSans.ttf")
const CAST = preload("res://art/players.png")
const TABLE = preload("res://art/table.png")
const HALL = preload("res://art/lounge.png")
const SOUNDS = [preload("res://art/cards.ogg"),preload("res://art/chips.ogg"),preload("res://art/win.wav"),preload("res://art/lounge.ogg"),preload("res://art/bell.ogg")]
const CHIPS=preload("res://chips.gd")
var ping_ms=-1
var network_label
var theme_id=1
var backs=0
const FELT=preload("res://felt.gdshader")
const FABRICS=["Émeraude","Saphir","Bordeaux"]
const BACKS=["Rubis","Nuit","Jade"]
var haptics=true
var track=0
var ambient=0.25
const TRACKS=["Casino","Minuit jazz","Salle","Silence"]
const VARIANTS={
 "No Limit":"Mise libre jusqu’au tapis, dans les limites de relance.",
 "Pot Limit":"La relance maximale vaut le pot après avoir suivi.",
 "Tapis ou Fold":"Fais tapis ou couche-toi. Suivi possible si la relance est fermée.",
 "Bomb Pot":"Chacun paie 1 grosse blinde. On commence au flop.",
 "Mix":"Une main de No Limit, une de Pot Limit, puis une de Bomb Pot."
}
const MODES=["Classique","Turbo","Hyper Turbo","Deep Stack","Heads-up","Bounty","Freezeout","Sit & Go"]
var mode_pick={}
var mode_sending=false
var selected_guest=""
var warned=false
var knobs={}
var timer_ring
var timer_fill
var show_index=0
var final_at=0
var compact=false
var upright=false
var drawer=""
var logical=Vector2(1600,900)
var ui = Control.new()
var cfg = ConfigFile.new()
var ws = WebSocketPeer.new()
var endpoint = "ws://127.0.0.1:8080"
var nick = "Alex"
var skin = 2
var quality = 2
var slow_frames=0
var cache_table=false
var next_hud_tick=0
var sound = true
var effects_enabled=true
var alerts_enabled=true
var sound_icon
var audio_buttons={}
const TOURNAMENT_TABS=["stats","history","log","audio","admin"]
var token = ""
var code = ""
var pending = {}
var state = {}
var last_packet = 0
var last_ping = 0
var ping_pending = false
var last_poll = 0
var authenticating = false
var request_sent = false
const CONNECTION_TIMEOUT = 45000
const PING_INTERVAL = 5000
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
var page_index=0
var feed={}
var channel=0
var planned = {}
var pending_bet = {}
var bet_sync_at = 0
var bet_controls: Array[Control] = []
var refresh_table_after_input = false
var session_token = ""
var session_code = ""
var view = "home"
var join_draft = ""
var profile_return = "home"
var web_input
var web_field: LineEdit
var web_input_cb
var web_key_cb
var web_input_kind = ""
var owner_draft = ""

var last_chat = ""
var motion=preload("res://table_motion.gd").new()
var restoring=false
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
 skin = clampi(int(cfg.get_value("p","skin",skin)),0,11)
 if OS.has_feature("web"):
  var stored = JavaScriptBridge.eval("try { localStorage.getItem('rgpoker-profile') || '' } catch (_) { '' }")
  if stored is String and not stored.is_empty():
   var profile = JSON.parse_string(stored)
   if profile is Dictionary:
    nick = str(profile.get("nick",nick)).left(14)
    skin = clampi(int(profile.get("skin",skin)),0,11)
 quality = cfg.get_value("p","quality",2)
 endpoint = cfg.get_value("p","url",endpoint)
 code = cfg.get_value("p","code","")
 session_token = str(cfg.get_value("p","token",""))
 session_code = code
 if OS.has_feature("web"):
  # The tab record takes precedence over the last device session. IndexedDB
  # writes may not reach disk before a mobile browser reloads or suspends.
  var stored_session=JavaScriptBridge.eval("try { sessionStorage.getItem('rgpoker-session') || localStorage.getItem('rgpoker-session') || '' } catch (_) { '' }")
  if stored_session is String and not stored_session.is_empty():
   var saved_session=JSON.parse_string(stored_session)
   if saved_session is Dictionary:
    session_token=str(saved_session.get("token",""))
    session_code=str(saved_session.get("code",""))
 var saved_token = session_token
 add_child(music)
 studio=cfg.get_value("p","studio",false)
 four_suits=cfg.get_value("p","four_suits",true)
 # Earlier clients saved green even when nobody chose a fabric. Keep the legacy key intact.
 theme_id=cfg.get_value("p","club_felt",2 if cfg.get_value("p","felt",1)==2 else 1)
 backs=cfg.get_value("p","backs",0)
 load_audio()
 choose_track()
 music.finished.connect(play_music)
 play_music()
 menu()
 Engine.max_fps = 30 if quality == 0 else 60
 if saved_token:
  menu("join")
  toast("Ressaisis le code du salon pour reprendre ta place")

func save():
 for pair in [["nick",nick],["skin",skin],["quality",quality],["url",endpoint]]:
  cfg.set_value("p",pair[0],pair[1])
 cfg.set_value("p","studio",studio)
 cfg.set_value("p","four_suits",four_suits)
 cfg.set_value("p","club_felt",theme_id)
 cfg.set_value("p","backs",backs)
 cfg.save("user://royale.cfg")
 Engine.max_fps = 30 if quality == 0 else 60

func save_profile():
 cfg.set_value("p","nick",nick)
 cfg.set_value("p","skin",skin)
 cfg.save("user://royale.cfg")
 if OS.has_feature("web"):
  var value = JSON.stringify(JSON.stringify({"nick":nick,"skin":skin}))
  JavaScriptBridge.eval("try { localStorage.setItem('rgpoker-profile', "+value+") } catch (_) {}")

func nickname_changed(value:String):
 var next=value.left(14)
 if nick==next: return
 nick=next
 save_profile()

func fx(k,pitch=1.0,volume=null):
 if not sound or not (alerts_enabled if k==4 else effects_enabled): return
 var player = AudioStreamPlayer.new()
 add_child(player)
 player.set_meta("alert",k==4)
 player.pitch_scale=pitch
 player.volume_db=volume if volume!=null else (-9 if k==4 else -4)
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

func ornament(design,x,y,w,h,color=GOLD,parent=ui):
 var node=put(ART.new(),x,y,w,h,parent)
 node.ink=color
 node.design=design
 node.animate=quality>0 and design in ["stars","burst"]
 return node

func foil(node,w,h):
 var material=ShaderMaterial.new()
 material.shader=FOIL
 material.set_shader_parameter("bounds",Vector2(w,h))
 material.set_shader_parameter("shimmer",quality==2)
 node.material=material

func box(bg,border=Color.TRANSPARENT,r=10):
 var style = StyleBoxFlat.new()
 style.bg_color = bg
 style.border_color = border
 style.set_border_width_all(1)
 style.set_corner_radius_all(r)
 if cache_table:style.corner_detail=5
 return style

func panel(x,y,w,h,bg=Color("081423ed"),border=Color("584c38"),r=12):
 var p = put(Panel.new(),x,y,w,h)
 p.add_theme_stylebox_override("panel",box(bg,border,r))
 return p

func txt(s,x,y,w,h,sz=20,col=IVORY,serif=false,parent=ui):
 var l = put(Label.new(),x,y,w,h,parent)
 l.clip_text = true
 l.text = str(s)
 l.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
 l.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
 l.add_theme_font_override("font",SERIF if serif else BODY)
 l.add_theme_font_size_override("font_size",sz)
 if "♦" in str(s) or str(s) in ["♛","♥","☺","★"]: l.add_theme_font_override("font",SANS)
 l.add_theme_color_override("font_color",col)
 return l

func btn(s,x,y,w,h,fn,primary=false,sz=20,deferred=true):
 var b = put(Button.new(),x,y,w,h)
 b.text = s
 b.add_theme_font_override("font",SANS if s in ["♥","☺","★","⌫"] else BODY)
 b.add_theme_font_size_override("font_size",sz)
 b.add_theme_stylebox_override("normal",box(GOLD if primary else Color("11243bfa"),GOLD if primary else Color("405675")))
 b.add_theme_stylebox_override("hover",box(IVORY if primary else Color("19385b"),GOLD))
 b.add_theme_stylebox_override("pressed",box(Color("b59052"),GOLD))
 for k in ["font_color","font_hover_color","font_pressed_color"]:
  b.add_theme_color_override(k,INK if primary else IVORY)
 b.pressed.connect(fn,CONNECT_DEFERRED if deferred else 0)
 b.mouse_default_cursor_shape = CURSOR_POINTING_HAND
 return b

func input(s,x,y,w,h,limit):
 var l = put(LineEdit.new(),x,y,w,h)
 l.max_length = limit
 l.text = s
 l.alignment = HORIZONTAL_ALIGNMENT_CENTER
 l.add_theme_font_size_override("font_size",21)
 l.add_theme_stylebox_override("normal",box(Color("132439"),Color("856e49")))
 return l

func pic(t,x,y,w,h):
 var p = put(TextureRect.new(),x,y,w,h)
 p.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
 p.texture = t
 var felt=state.get("rules",{}).get("theme",-1)
 if felt<0: felt=theme_id
 if t==TABLE and (felt or quality):
  var fabric=ShaderMaterial.new()
  fabric.shader=FELT
  fabric.set_shader_parameter("dye",Color("195dc5") if felt==1 else (Color("91304a") if felt else Color("196b50")))
  fabric.set_shader_parameter("motion",quality==2)
  p.material=fabric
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

func finish(p,light,dark):
 if not quality:return
 var mat=ShaderMaterial.new()
 mat.shader=preload("res://finish.gdshader")
 mat.set_shader_parameter("bounds",p.size)
 mat.set_shader_parameter("top",Color(light))
 mat.set_shader_parameter("bottom",Color(dark))
 p.material=mat

func medallion(k,x,y,d,rim):
 var a=AtlasTexture.new()
 a.atlas=CAST
 var row=int(k)/4
 a.region=Rect2(int(k)%4*313.5+30,[25,423,833][row],253,253)
 a.filter_clip=true
 var portrait=pic(a,x-d/2,y-d/2,d,d)
 var mat=ShaderMaterial.new()
 mat.shader=preload("res://portrait.gdshader")
 mat.set_shader_parameter("diameter",float(d))
 mat.set_shader_parameter("rim",rim)
 portrait.material=mat
 return portrait

func enamel(b,tone):
 var colors={
  "gold":["ffdf90","cf8836","ffdc89","211605"],
  "azure":["2680da","123c83","69b6ff","ffffff"],
  "ruby":["58232e","311720","a4535b","ffe3dc"],
  "slate":["223451","0a1427","405572","f1f3ea"],
  "red":["44242a","221b21","94414a","ff9481"]
 }[tone]
 var w=b.size.x
 var h=b.size.y
 var r=clampi(int(h*.21),8,24)
 var layer=put(Panel.new(),0,0,w,h,b)
 layer.show_behind_parent=true
 layer.add_theme_stylebox_override("panel",box(Color(colors[0]),Color.TRANSPARENT,r))
 finish(layer,colors[0],colors[1])
 b.add_theme_stylebox_override("normal",box(Color.TRANSPARENT,Color(colors[2]),r))
 b.add_theme_stylebox_override("hover",box(Color("ffffff15"),Color(colors[2]).lightened(.35),r))
 b.add_theme_stylebox_override("pressed",box(Color("00000036"),Color(colors[2]),r))
 b.add_theme_stylebox_override("disabled",box(Color("0c1419ed"),Color("35403f"),r))
 for key in ["font_color","font_hover_color","font_pressed_color"]: b.add_theme_color_override(key,Color(colors[3]))
 return b

func betting_slider(slider):
 var w=86 if upright else 36
 var rail=box(Color("324147"),Color("18282d"),w/6)
 rail.content_margin_top=w*.15
 rail.content_margin_bottom=w*.15
 slider.add_theme_stylebox_override("slider",rail)
 slider.add_theme_stylebox_override("grabber_area",box(Color("d4a65c"),Color.TRANSPARENT,w/6))
 slider.add_theme_stylebox_override("grabber_area_highlight",box(GOLD,Color.TRANSPARENT,w/6))
 var icon=knobs.get(w)
 if not icon:
  var handle=Image.create(w,w,false,Image.FORMAT_RGBA8)
  for x in w:
   for y in w:
    var radius=Vector2(x+.5,y+.5).distance_to(Vector2.ONE*w*.5)*2/w
    if radius>=1:continue
    var col=Color("fff0b8").lerp(Color("c88330"),float(y)/w)
    if radius>.88:col=Color("ffe5a0")
    elif radius<.62:col=Color("694019") if radius>.53 else Color("ffdb83")
    handle.set_pixel(x,y,Color(col,clampf((1.-radius)*w*.5,0,1)))
  icon=ImageTexture.create_from_image(handle)
  knobs[w]=icon
 slider.add_theme_icon_override("grabber",icon)
 slider.add_theme_icon_override("grabber_highlight",icon)

func measure(keep_layout=false):
 var bounds=Rect2(Vector2.ZERO,size)
 if OS.has_feature("mobile") and not OS.has_feature("web"):
  var safe=Rect2(DisplayServer.get_display_safe_area()).intersection(bounds)
  if safe.has_area(): bounds=safe
 var available=bounds.size
 if not keep_layout:
  upright=available.y>available.x*1.35 and view=="table" and state.has("g") and state.g.phase!="ranking"
 var portrait=available.y>available.x and not upright
 if portrait: available=Vector2(available.y,available.x)
 var css=available
 if OS.has_feature("web"):
  var ratio=float(JavaScriptBridge.eval("window.devicePixelRatio || 1"))
  css/=maxf(ratio,1.0)
 if not keep_layout:
  compact=upright or css.x<1150 or css.y<615 or portrait or OS.has_feature("mobile") or available.aspect()<1.55
  var small=compact and view in ["home","table","lobby","join","owner","profile"]
  logical=Vector2(1200,660) if small else Vector2(1600,900)
  if upright: logical=Vector2(1200,2280)
 ui.rotation=PI/2 if portrait else 0
 ui.position=bounds.position+(Vector2(bounds.size.x,0) if portrait else Vector2.ZERO)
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
 # A mobile keyboard may resize the canvas while a LineEdit owns focus.
 # Keep that field alive instead of destroying its active IME connection.
 if web_input and OS.has_feature("web"):
  var doc=JavaScriptBridge.get_interface("document")
  if doc.activeElement and str(doc.activeElement.id)=="rgpoker-entry-input":
   measure(true)
   position_web_input()
   return
 if not state and get_viewport().gui_get_focus_owner() is LineEdit:
  measure(true)
  return
 if is_instance_valid(chat_entry): draft=chat_entry.text
 if feed: spectator()
 elif state:
  if view=="final": final_view()
  else: redraw()
 else: menu(view)

func reset():
 clear_web_input()
 measure()
 for n in ui.get_children():
  ui.remove_child(n)
  n.queue_free()
 next_hud_tick=0
 network_label=null
 sound_icon=null
 audio_buttons.clear()
 timer_ring=null
 timer_fill=null
 bet_controls.clear()
 refresh_table_after_input=false
 clock_label = null
 action_time = null
 chat_entry = null
 if view=="home": return
 if view in ["owner","settings","rules","profile","join","final","lobby"]:
  pic(CLUB,0,0,logical.x,logical.y)
  panel(0,0,logical.x,logical.y,Color("03100faf"),Color.TRANSPARENT,0)
 else:
  if view=="table" and not studio:
   panel(-200,-320,logical.x+400,logical.y+640,Color("040b10"),Color.TRANSPARENT,0)
   return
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
  var key_field=input(owner_draft,cx-339,cy-100,678,87,8)
  key_field.secret=true
  key_field.virtual_keyboard_type=LineEdit.KEYBOARD_TYPE_NUMBER
  key_field.placeholder_text="Code privé à 8 chiffres"
  key_field.text_changed.connect(func(v): owner_draft=digits_only(v,8); key_field.text=owner_draft)
  key_field.text_submitted.connect(create_private.bind(key_field))
  native_web_input(key_field,"owner",29)
  btn("Créer la table",cx-339,cy+19,678,86,func(): create_private(key_field.text,key_field),true,29)
  btn("Retour",cx-339,cy+138,678,82,leave_owner,false,25)
  return
 if page=="join":
  join_menu()
  return
 if page=="profile" and compact:
  compact_profile()
  return

 if page=="home":
  club_home()
  return
 panel(190,55,1220,790)
 btn("‹   Retour",225,86,145,52,menu.bind(profile_return if page=="profile" else "home"))
 txt({"profile":"Votre personnage","settings":"Paramètres","join":"Rejoindre un salon","rules":"Texas Hold’em"}[page],390,80,820,70,40,GOLD,true)
 if page=="profile":
  actor(skin,495,200,302)
  txt("Ton pseudo",315,567,360,42,24,GOLD)
  var name_field = input(nick,315,615,360,60,14)
  name_field.placeholder_text="Ton pseudo"
  name_field.text_changed.connect(nickname_changed)
  native_web_input(name_field,"name",26)
  for j in 12:
   var x = 732+j%4*155
   var y = 185+int(j/4)*176
   btn("",x,y,142,165,choose.bind(j),j==skin)
   actor(j,x+71,y+4,124)
  btn("Valider",580,744,440,64,validate_profile,true)
 elif page=="settings":
  txt("Adresse du serveur",380,208,840,50)
  var url = input(endpoint,380,270,840,64,240)
  btn("Table   ·   "+("Croupière" if studio else "Club"),380,342,396,59,appearance.bind(true,url),false,21)
  btn("Cartes   ·   "+("4 couleurs" if four_suits else "2 couleurs"),824,342,396,59,appearance.bind(false,url),false,21)
  btn("Sons   ·   "+("Oui" if sound else "Non"),380,412,396,65,audio_setting.bind("sound",url))
  btn("Graphismes   ·   "+["Faibles","Moyens","Élevés"][quality],824,412,396,65,func(): cycle_quality(url.text))
  btn("Vibrer   ·   "+("Oui" if haptics else "Non"),380,511,396,70,audio_setting.bind("haptics",url))
  btn("Ambiance   ·   %d %%"%(ambient*100),824,511,396,70,audio_setting.bind("ambient",url))
  btn("Tapis   ·   "+FABRICS[theme_id],380,605,396,70,customize.bind(true,url),false,21)
  btn("Dos   ·   "+BACKS[backs],824,605,396,70,customize.bind(false,url),false,21)
  btn("Audio   ·   "+TRACKS[track],380,722,396,68,audio_setting.bind("track",url),false,22)
  btn("Enregistrer",824,722,396,68,func(): set_url(url.text),true)
 else:
  var lines = ["10 joueurs maximum par table. Capital de départ de 20 000 par défaut.","Blindes toutes les 4 min par défaut. Recaves selon le salon.","Deux cartes privées, puis cinq communes en trois étapes (3, 1, 1).","À chaque tour, suivez, relancez ou couchez-vous. Sans mise, passez la parole.","À expiration du délai, parole automatique si possible, sinon abandon de la main.","Une relance doit au moins égaler la dernière hausse complète, sauf tapis.","À tapis, vous ne pouvez gagner que les parts couvertes par votre mise.","La meilleure main de cinq cartes gagne. Les égalités partagent le pot.","De la plus forte à la plus faible","Quinte flush royale • Quinte flush • Carré • Full • Couleur","Quinte • Brelan • Double paire • Paire • Carte haute","Le dernier joueur en possession de jetons remporte le tournoi."]
  for j in lines.size(): txt(lines[j],215,178+51*j,1170,48,23,GOLD if j in [8,11] else IVORY)

# Use a real HTML input for entry and profile fields on Web. Unlike the
# experimental hidden Godot keyboard, an iOS tap targets the input itself.
func native_web_input(field:LineEdit,kind:String,font_size:int):
 if not OS.has_feature("web"): return
 var document=JavaScriptBridge.get_interface("document")
 if not document: return
 web_field=field
 web_input_kind=kind
 var is_code=kind!="name"
 web_input=document.createElement("input")
 web_input.id="rgpoker-entry-input"
 web_input.type="password" if kind=="owner" else "text"
 web_input.inputMode="numeric" if is_code else "text"
 web_input.autocomplete="off"
 web_input.setAttribute("enterkeyhint","done" if kind=="name" else "go")
 web_input.setAttribute("autocapitalize","off")
 web_input.setAttribute("spellcheck","false")
 web_input.setAttribute("aria-label","Code privé à 8 chiffres" if kind=="owner" else ("Code à 4 chiffres" if is_code else "Ton pseudo"))
 web_input.maxLength=field.max_length
 web_input.placeholder=field.placeholder_text
 web_input.value=field.text
 web_input.style.cssText="position:fixed;left:0;top:0;z-index:10;box-sizing:border-box;transform-origin:0 0;background:#132439;color:#f5e8ce;border:1px solid #856e49;border-radius:10px;text-align:center;padding:0 12px;font-family:Arial,sans-serif;font-size:%dpx;outline-offset:2px;pointer-events:auto;touch-action:manipulation;user-select:text;-webkit-user-select:text;"%font_size
 web_input_cb=JavaScriptBridge.create_callback(_web_text_changed)
 web_key_cb=JavaScriptBridge.create_callback(_web_key_down)
 web_input.addEventListener("input",web_input_cb)
 web_input.addEventListener("keydown",web_key_cb)
 document.body.appendChild(web_input)
 field.virtual_keyboard_enabled=false
 field.focus_mode=Control.FOCUS_NONE
 field.hide()
 position_web_input()

func position_web_input():
 if not web_input or not is_instance_valid(web_field): return
 var canvas=JavaScriptBridge.get_interface("document").getElementById("canvas")
 var r=canvas.getBoundingClientRect()
 var xf=web_field.get_global_transform_with_canvas()
 var sx=float(r.width)/maxf(size.x,1)
 var sy=float(r.height)/maxf(size.y,1)
 web_input.style.width="%fpx"%web_field.size.x
 web_input.style.height="%fpx"%web_field.size.y
 web_input.style.transform="matrix(%f,%f,%f,%f,%f,%f)"%[xf.x.x*sx,xf.x.y*sy,xf.y.x*sx,xf.y.y*sy,float(r.left)+xf.origin.x*sx,float(r.top)+xf.origin.y*sy]

func _web_text_changed(_args):
 if not web_input or not is_instance_valid(web_field): return
 var value=str(web_input.value)
 if web_input_kind=="join":
  join_edit(value,web_field)
  web_field.text=join_draft
  if value!=join_draft: web_input.value=join_draft
 elif web_input_kind=="owner":
  owner_draft=digits_only(value,8)
  web_field.text=owner_draft
  if value!=owner_draft: web_input.value=owner_draft
 else:
  nickname_changed(value)
  web_field.text=nick

func _web_key_down(args):
 if args.size()==0 or str(args[0].key)!="Enter": return
 args[0].preventDefault()
 _web_text_changed([])
 if web_input_kind=="join": join_room.call_deferred(join_draft)
 elif web_input_kind=="owner": create_private.call_deferred(owner_draft,web_field)
 else: validate_profile.call_deferred()

func clear_web_input():
 if web_input:
  _web_text_changed([])
  web_input.remove()
 web_input=null
 web_field=null
 web_input_cb=null
 web_key_cb=null

func open_profile(origin="home"):
 profile_return=origin
 menu("profile")

func digits_only(value:String,limit:int=4) -> String:
 var result=""
 for c in value:
  if c in "0123456789": result+=c
 return result.left(limit)

func join_edit(value:String,field:LineEdit):
 join_draft=digits_only(value)
 if field.text!=join_draft:
  field.text=join_draft
  field.caret_column=join_draft.length()

func code_key(field:LineEdit,key:String):
 var value=field.text
 if key=="⌫": value=value.left(maxi(0,value.length()-1))
 elif key=="Effacer": value=""
 elif value.length()<4: value+=key
 join_edit(value,field)
 field.text=join_draft
 field.caret_column=join_draft.length()
 if web_input and web_field==field: web_input.value=join_draft

func join_menu():
 var dx=(logical.x-1200)/2
 var dy=(logical.y-660)/2
 panel(dx+28,dy+24,1144,612)
 btn("‹ Retour",dx+48,dy+44,154,62,menu.bind("home"),false,25)
 txt("Rejoindre un salon",dx+226,dy+44,928,62,40,GOLD,true)
 actor(skin,dx+141,dy+140,150)
 txt(nick,dx+224,dy+142,340,50,32)
 btn("Pseudo / skin",dx+224,dy+200,340,68,open_profile.bind("join"),false,27)
 txt("Code à 4 chiffres",dx+60,dy+305,504,48,30,GOLD)
 var field=input(join_draft,dx+60,dy+363,504,84,4)
 field.virtual_keyboard_type=LineEdit.KEYBOARD_TYPE_NUMBER
 field.placeholder_text="0000"
 field.add_theme_font_size_override("font_size",42)
 field.text_changed.connect(join_edit.bind(field))
 field.text_submitted.connect(join_room)
 native_web_input(field,"join",42)
 btn("Rejoindre",dx+60,dy+480,251,90,func(): join_room(field.text),true,29)
 btn("Observer",dx+321,dy+480,243,90,watch_room,false,27)
 var keys=["1","2","3","4","5","6","7","8","9","Effacer","0","⌫"]
 for j in keys.size():
  var key=keys[j]
  btn(key,dx+618+(j%3)*169,dy+144+int(j/3)*109,153,95,code_key.bind(field,key),false,28 if key=="Effacer" else 40)

func watch_room():
 code=digits_only(join_draft)
 if code.length()!=4:
  toast("Entre les quatre chiffres du salon")
  return
 token=""
 channel=0
 connect_room("watch")

func change_channel(delta):
 channel+=delta
 spectator()

func stop_watching():
 feed={}
 ws.close()
 ws=WebSocketPeer.new()
 menu("home")

func spectator():
 view="spectator"
 reset()
 var x=(logical.x-1150)/2
 var y=(logical.y-632)/2
 panel(x,y,1150,632,INK,GOLD)
 sound_button(x+890,y+12,78,66)
 btn("Quitter",x+976,y+12,155,66,stop_watching)
 if feed.get("ended",false):
  txt("Vainqueur  ·  "+feed.get("winner",""),x,y+200,1150,128,40,GOLD,true)
  return
 if not feed.watch:
  txt("Diffusion dans %d secondes"%feed.delay,x,y+223,1150,112,32,GOLD)
  return
 channel=clampi(channel,0,feed.watch.size()-1)
 var t=feed.watch[channel]
 btn("‹",x+12,y+12,94,66,change_channel.bind(-1))
 btn("›",x+370,y+12,94,66,change_channel.bind(1))
 txt("Table %d / %d"%[channel+1,feed.watch.size()],x+106,y+12,264,66,27,GOLD)
 var stakes="Ante %d"%t.bb if t.get("rule")=="Bomb Pot" else "%d / %d"%[t.bb/2,t.bb]
 txt("N°%d  ·  %s  ·  %s  ·  %d s"%[t.hand,t.get("rule","No Limit"),stakes,feed.delay],x+466,y+12,420,66,19)
 for j in t.players.size():
  var p=t.players[j]
  txt("%s    %d    %s  %d"%[p.name,p.stack,p.status,p.bet],x+10,y+92+j*51,540,49,21,GOLD if j==t.turn else (DIM if p.fold else IVORY))
 txt("Pause" if t.paused else "Pot   %d"%t.pot,x+568,y+123,543,62,32,GOLD,true)
 for j in t.board.size(): card(t.board[j],x+603+96*j,y+210,84,false)
 for j in t.lines.size(): txt(t.lines[j],x+560,y+365+50*j,568,48,21)

func compact_profile():
 panel(20,18,1160,624)
 btn("‹ Retour",40,34,152,64,menu.bind(profile_return),false,25)
 txt("Votre personnage",212,32,948,65,41,GOLD,true)
 actor(skin,230,124,206)
 txt("Ton pseudo",44,385,372,45,29,GOLD)
 var name_field=input(nick,44,437,372,67,14)
 name_field.placeholder_text="Ton pseudo"
 name_field.add_theme_font_size_override("font_size",30)
 name_field.text_changed.connect(nickname_changed)
 native_web_input(name_field,"name",30)
 btn("Valider",44,529,372,80,validate_profile,true,30)
 for j in 12:
  var x=451+j%4*176
  var y=120+int(j/4)*166
  btn("",x,y,163,155,choose.bind(j),j==skin)
  actor(j,x+81,y+3,119)

func choose(j):
 if web_input: _web_text_changed([])
 skin=j
 save_profile()
 menu("profile")

func validate_profile():
 if web_input and web_input_kind=="name": _web_text_changed([])
 nick=nick.strip_edges()
 if not nick:
  toast("Entre ton pseudo")
  return
 if web_input and web_input_kind=="name": web_input.value=nick
 save_profile()
 var destination=profile_return
 profile_return="home"
 menu(destination)

func customize(felt,url):
 endpoint=url.text
 if felt: theme_id=(theme_id+1)%3
 else: backs=(backs+1)%3
 save()
 menu("settings")

func set_url(url):
 if not(url.begins_with("wss://") or url.begins_with("ws://")):
  toast("Adresse WebSocket invalide")
  return
 endpoint=url
 save()
 menu()

func appearance(table,url):
 endpoint=url.text
 if table:studio=not studio
 else:four_suits=not four_suits
 save()
 menu("settings")

func cycle_quality(url):
 endpoint=url
 quality=(quality+1)%3
 menu("settings")

func join_room(s):
 if authenticating: return
 if web_input and web_input_kind=="join":
  _web_text_changed([])
  s=join_draft
 code=digits_only(s)
 if code.length()!=4:
  toast("Entre les quatre chiffres du salon")
  return
 token=session_token if code==session_code else ""
 nick=nick.strip_edges()
 if not nick:
  open_profile("join")
  toast("Entre ton pseudo avant de rejoindre")
  return
 save()
 connect_room("resume" if token else "join")

func leave_owner():
 clear_web_input()
 owner_draft=""
 menu("home")

func create_private(secret,field):
 if authenticating: return
 if web_input and web_input_kind=="owner":
  _web_text_changed([])
  secret=owner_draft
 if secret.length()!=8:
  toast("Saisis ton code privé à 8 chiffres")
  return
 if not endpoint.begins_with("wss://") and endpoint not in ["ws://localhost:8080","ws://127.0.0.1:8080"]:
  toast("Connexion sécurisée WSS requise")
  return
 nick=nick.strip_edges()
 if not nick:
  open_profile("owner")
  toast("Entre ton pseudo avant de créer")
  return
 save_profile()
 owner_draft=""
 field.clear()
 if web_input: web_input.value=""
 connect_room("create",secret)

func connect_room(a,secret=""):
 if ws.get_ready_state()!=WebSocketPeer.STATE_CLOSED: ws.close()
 ws=WebSocketPeer.new()
 ws.inbound_buffer_size=2097152
 pending={"a":a,"name":nick,"code":code,"skin":skin,"token":token,"reuseHistory":true}
 if a in ["create","join"]:
  var scope=endpoint.sha256_text()
  var secret_id=cfg.get_value("profiles",scope,"")
  if not secret_id:
   secret_id=Crypto.new().generate_random_bytes(32).hex_encode()
   cfg.set_value("profiles",scope,secret_id)
   cfg.save("user://royale.cfg")
  pending["profile"]=secret_id
 if a=="create":
  pending["intro"]=true
  pending["ownerKey"]=secret
 authenticating=true
 request_sent=false
 ping_pending=false
 ping_ms=-1
 last_ping=0
 last_packet=Time.get_ticks_msec()
 retry=last_packet+min(10000,1000*(1<<mini(4,attempts)))+randi_range(0,350)
 attempts+=1
 if ws.connect_to_url(endpoint)!=OK: toast("Connexion impossible")

func send(m) -> bool:
 if ws.get_ready_state()==WebSocketPeer.STATE_OPEN: return ws.send_text(JSON.stringify(m))==OK
 return false

func save_session():
 session_token=token
 session_code=code if token else ""
 cfg.set_value("p","token",session_token)
 cfg.set_value("p","code",session_code)
 if OS.has_feature("web"):
  # Store an explicit empty record on leave, so a stale IndexedDB copy
  # cannot resurrect an intentionally closed session.
  var value=JSON.stringify(JSON.stringify({"token":session_token,"code":session_code}))
  JavaScriptBridge.eval("try { sessionStorage.setItem('rgpoker-session', "+value+"); localStorage.setItem('rgpoker-session', "+value+") } catch (_) {}")
 save()

func home():
 motion.clear()
 restoring=false
 drawer=""
 mode_pick={}
 mode_sending=false
 send({"a":"leave"})
 ws.close()
 ws=WebSocketPeer.new()
 token=""
 code=""
 save_session()
 pending={}
 authenticating=false
 request_sent=false
 ping_pending=false
 attempts=0
 ping_ms=-1
 state={}
 pending_bet={}
 bet_sync_at=0
 muted=[]
 menu()

func duration(ms):
 var sec=maxi(0,ceili(ms/1000.0))
 return "%02d:%02d" %[sec/60,sec%60]

func _process(delta):
 motion.advance(delta)
 if view=="table":motion.play_cues(fx)
 var now=Time.get_ticks_msec()
 var frame_ms=now-last_poll
 var wakeup=last_poll>0 and frame_ms>2000
 # Select the cheaper rendering path on sustained frame drops, independently of ping.
 if not cache_table and last_poll>0:
  slow_frames=slow_frames+1 if frame_ms>50 and not wakeup else 0
  if slow_frames>=4:
   cache_table=true
   if view=="table" and not studio:refresh_table_after_input=true
 last_poll=now
 ws.poll()
 # Drain queued traffic before deciding a connection is dead. Mobile browsers
 # suspend Godot's frame loop when the display locks or the app is backgrounded.
 if wakeup:
  motion.clear()
  planned={}
  last_packet=maxi(last_packet,now-CONNECTION_TIMEOUT+5000)
  ping_pending=false
  ping_ms=-1
  last_ping=0
 if ws.get_ready_state()==WebSocketPeer.STATE_OPEN:
  if authenticating and not request_sent:
   if ws.send_text(JSON.stringify(pending))==OK:
    request_sent=true
    last_packet=now
  var before=state
  var connecting=authenticating
  var render_needed=false
  var received_state=false
  var error_message=""
  while ws.get_available_packet_count():
   var msg=JSON.parse_string(ws.get_packet().get_string_from_utf8())
   if not msg is Dictionary: continue
   last_packet=now
   if msg.has("watch"):
    authenticating=false
    pending={}
    if feed!=msg:
     feed=msg
     spectator()
    continue
   if msg.has("reaction"):
    if not int(msg.sender) in muted:
     var icon=txt(msg.reaction,logical.x/2-90,logical.y*.45,180,118,92,GOLD)
     var tw=icon.create_tween().set_parallel()
     tw.tween_property(icon,"position:y",logical.y*.18,1.35)
     tw.tween_property(icon,"modulate:a",0,1.35)
     tw.chain().tween_callback(icon.queue_free)
    continue
   if msg.has("announcement"):
    toast("Annonce   ·   "+msg.announcement)
    continue
   if msg.has("pong"):
    if ping_pending and not wakeup and int(msg.get("echo",last_ping))==last_ping:
     ping_ms=maxi(0,now-last_ping)
     ping_pending=false
     if state:
      sync_time=now
      state.now=msg.pong+int(ping_ms/2)
    continue
   if msg.has("error"):
    error_message=msg.error
    if msg.error in ["Session expirée","Table fermée","Accès retiré"]:
     home()
     toast(msg.error)
     return
    if authenticating:
     authenticating=false
     request_sent=false
     pending={}
     ws.close()
     attempts=0
    continue
   if msg.has("token"):
    token=msg.token
    code=msg.code
    save_session()
    continue
   if not msg.has("users"): continue
   if msg.get("reuseHistory",false):
    # Never carry a replay across a seat transfer, a new hand or a reconnect.
    if authenticating or not state.has("g") or state.g.id!=msg.g.id or state.g.hand!=msg.g.hand or not state.g.get("history",[]):
     send({"a":"state"})
     continue
    msg.g.history=state.g.history
   if msg.has("g") and (authenticating or wakeup):restoring=true
   var was_authenticating=authenticating
   authenticating=false
   request_sent=false
   pending={}
   attempts=0
   received_state=true
   if pending_bet and (was_authenticating or (msg.has("ack") and msg.ack==pending_bet.get("actionId")) or msg.get("stateReply",false) or not msg.has("g") or msg.g.id!=pending_bet.id or msg.g.seq!=pending_bet.seq):
    pending_bet={}
    bet_sync_at=0
   # Only compare visible fields. Clock and acknowledgement packets alone
   # cannot change a seat, pot or turn and must not recreate the controls.
   if was_authenticating: planned={}
   if was_authenticating or state.get("launchAt")!=msg.get("launchAt") or state.get("rules")!=msg.get("rules") or state.get("profile")!=msg.get("profile") or state.get("delay")!=msg.get("delay") or state.get("cap")!=msg.get("cap") or state.get("ranks")!=msg.get("ranks") or state.get("turnMs")!=msg.get("turnMs") or state.get("bankMs")!=msg.get("bankMs") or not state or state.users!=msg.users or state.chat!=msg.chat or state.get("locked")!=msg.get("locked") or state.get("buy")!=msg.get("buy") or state.get("first")!=msg.get("first") or state.get("me")!=msg.get("me") or state.get("host")!=msg.get("host") or state.get("g")!=msg.get("g"):
    render_needed=true
   state=msg
   sync_time=now
  if mode_sending and error_message:
   mode_sending=false
   if drawer=="modes":lobby()
  if received_state:
   check_plan()
   if render_needed:
    var focused=is_instance_valid(chat_entry) and chat_entry.has_focus()
    if is_instance_valid(chat_entry): draft=chat_entry.text
    if before.has("g")!=state.has("g"): drawer=""
    if state.has("g") or state.has("launchAt") or state.me!=state.host:
     mode_sending=false
     mode_pick.clear()
     if drawer=="modes":drawer=""
    elif not before.has("users") or before.has("g"):
     # Only on entry to a new lobby, never on a chat or readiness update.
     init_mode_choice(true)
    elif mode_sending:
     if state.rules.mode==mode_pick.mode and state.rules.get("variant","No Limit")==mode_pick.variant:
      mode_sending=false
      drawer=""
     elif connecting:
      mode_sending=false
    var same_turn=before.has("g") and state.has("g") and before.g.id==state.g.id and before.g.seq==state.g.seq
    if state.has("g"):
     if same_turn and view=="table" and Input.is_mouse_button_pressed(MOUSE_BUTTON_LEFT):
      refresh_table_after_input=true
      update_bet_controls()
     elif view!="final" or state.g.phase!="end" or state.g.id!=old_id: table_view()
    else: lobby()
    if focused and is_instance_valid(chat_entry):
     chat_entry.grab_focus()
     chat_entry.caret_column=draft.length()
   else: update_bet_controls()
  if error_message: toast(error_message)
  # A tab can sleep while the server advances several hands. Explicitly
  # recover the current turn on wake rather than relying on a blind change.
  if wakeup and token and not authenticating: send({"a":"state"})
 if refresh_table_after_input and not Input.is_mouse_button_pressed(MOUSE_BUTTON_LEFT):
  refresh_table_after_input=false
  if state.has("g") and view=="table": table_view()
 # A state request is ordered after the bet on the same WebSocket. It repairs
 # an absent snapshot safely without ever repeating a financial/game action.
 if pending_bet and now>=bet_sync_at and not authenticating and ws.get_ready_state()==WebSocketPeer.STATE_OPEN:
  send({"a":"state"})
  bet_sync_at=now+3000
  if now-int(pending_bet.get("sent_at",now))>=12000:
   pending_bet={}
   update_bet_controls()
   toast("Réponse retardée • vérification de la mise")
 # An outstanding ping is never overwritten by another ping. A single slow
 # response must not be interpreted as a lost connection or a false RTT.
 if token and not authenticating and ws.get_ready_state()==WebSocketPeer.STATE_OPEN:
  if now-last_ping>=PING_INTERVAL and not ping_pending:
   # Layout and packet processing above happened before the request went out.
   last_ping=Time.get_ticks_msec()
   ping_pending=send({"a":"ping","level":state.g.levelNow if state.has("g") else -1,"echo":last_ping})
  elif ping_pending and now-last_ping>15000 and now-last_packet<15000:
   # State messages prove the connection is alive even if a pong was lost.
   ping_pending=false
   ping_ms=-1
 if (token or authenticating) and ws.get_ready_state()!=WebSocketPeer.STATE_CLOSED and now-last_packet>CONNECTION_TIMEOUT:
  ws.close()
  ws=WebSocketPeer.new()
  ping_pending=false
  ping_ms=-1
  retry=now+min(10000,1000*(1<<mini(4,attempts)))+randi_range(0,350)
 if feed and ws.get_ready_state()==WebSocketPeer.STATE_CLOSED:
  stop_watching()
  toast("Diffusion terminée")
  return
 if ws.get_ready_state()==WebSocketPeer.STATE_CLOSED and now>=retry:
  if token and ws.get_close_code()==4002:
   home()
   toast("Session ouverte ailleurs")
   return
  if token:
   toast("Reconnexion…")
   connect_room("resume")
  elif authenticating:
   # A create/join might already have succeeded on the server. Never replay it
   # automatically without a session token (it could create a second room).
   toast("Connexion interrompue, réessaie")
   pending={}
   authenticating=false
   request_sent=false
   attempts=0
 if authenticating or ws.get_ready_state()!=WebSocketPeer.STATE_OPEN: update_bet_controls()
 # Redraw the clock at 20 Hz. Input, socket polling and animations still run every frame.
 if now<next_hud_tick:return
 next_hud_tick=now+50
 if is_instance_valid(network_label):
  var stale=ws.get_ready_state()!=WebSocketPeer.STATE_OPEN or now-last_packet>15000
  network_label.text="Hors ligne" if stale else ("%d ms"%ping_ms if ping_ms>=0 else "En ligne")
  network_label.add_theme_color_override("font_color",Color("ff8977") if stale else (GOLD if ping_ms>300 else MINT))
 if is_instance_valid(clock_label) and state.has("g"):
  var g=state.g
  var t=g.get("paused",state.now+now-sync_time)
  var wait_ms=g.change-t
  clock_label.text="Niv. %d    %d / %d    →    %d / %d    %s" %[g.level+1,g.bb/2,g.bb,g.pending if g.levelNow>g.level else g.next,2*(g.pending if g.levelNow>g.level else g.next),duration(wait_ms) if g.levelNow==g.level else "main suivante"]
  if g.get("rule","No Limit")!="No Limit" or g.get("variant")=="Mix":
   var stakes="Ante %d"%g.bb if g.rule=="Bomb Pot" else "%d / %d"%[g.bb/2,g.bb]
   var next_level=2*(g.pending if g.levelNow>g.level else g.next)
   clock_label.text="%s   ·   %s   →   %d   ·   %s"%[g.rule,stakes,next_level,duration(wait_ms) if g.levelNow==g.level else "après"]
  if is_instance_valid(action_time):
   var remains=g.until-t
   action_time.text=duration(remains)
   if is_instance_valid(timer_fill):
    timer_fill.scale.x=clampf(float(remains)/(g.get("turnMs",30000)+g.get("extension",0)),0,1)
    if remains<5500: timer_fill.modulate=Color("ff6548")
    if is_instance_valid(timer_ring):
     timer_ring.progress=timer_fill.scale.x
     if remains<5500:timer_ring.ink=Color("ff6548")
     timer_ring.queue_redraw()
   if g.legal and remains<5100 and remains>0 and not warned:
    warned=true
    fx(4)
    buzz(160)

func ceremony():
 var cx=logical.x/2
 var cy=logical.y/2
 var mask=panel(0,0,logical.x,logical.y,Color("020e0cba"),Color.TRANSPARENT,0)
 mask.mouse_filter=Control.MOUSE_FILTER_STOP
 txt("R G   P O K E R",cx-320,cy-235,640,65,41,GOLD).add_theme_font_override("font",DISPLAY)
 ornament("motif",cx-220,cy-153,440,20)
 ornament("stars",cx-500,cy-290,1000,580)
 var label=txt("",cx-250,cy-140,500,280,210,GOLD)
 label.add_theme_font_override("font",DISPLAY)
 label.pivot_offset=Vector2(250,140)
 foil(label,500,280)
 txt(mode_caption()+"   •   %d joueurs"%state.users.size(),cx-410,cy+135,820,60,32,IVORY)
 txt("Blindes %d / %d    ·    %d jetons"%[[10,20,30,50][state.first],[20,40,60,100][state.first],state.buy],cx-410,cy+200,820,47,24,MINT)
 var remaining=clampf((state.launchAt-state.now)/1000.0,0,3)
 var tw=label.create_tween()
 for n in range(ceili(remaining),0,-1):
  var span=minf(remaining-n+1,1.0)
  tw.tween_callback(label.set_text.bind(str(n)))
  if quality:
   tw.tween_property(label,"scale",Vector2.ONE,.32*span).from(Vector2(1.34,1.34)).set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_OUT)
   tw.tween_interval(.68*span)
  else: tw.tween_interval(span)
 tw.tween_callback(label.set_text.bind("♠"))

func lobby_seats(first,center,start,step):
 var count=mini(10,state.users.size()-first)
 var columns=ceili(count/2.0) if count>5 else count
 var line_height=180 if compact and state.users.size()>10 else 205
 var diameter=110 if line_height==180 else 130
 if count<=5:
  start+=86
  var ready=state.users.filter(func(u):return u.ready and u.on).size()
  txt("Salon privé    ·    %d sur %d prêts"%[ready,state.users.size()],center-360,start-78,720,47,26,GOLD)
  ornament("motif",center-164,start-29,328,14,Color("c89d60"))
 for i in count:
  var u=state.users[first+i]
  var row=int(i/columns)
  var n=mini(columns,count-row*columns)
  var x=center+step*(i%columns-(n-1)*.5)
  var y=start+row*line_height
  var color=MINT if u.ready and u.on else (GOLD if u.on else Color("be7971"))
  panel(x-step*.46,y+diameter*.5,step*.92,diameter*.5+63,Color("091419e3"),Color("435149"),20)
  medallion(u.skin,x,y+diameter/2,diameter,color)
  if first+i==state.host:
   panel(x+20,y+diameter-40,41,41,INK,GOLD,21)
   txt("♛",x+20,y+diameter-40,41,41,25,GOLD)
  txt(u.name,x-step*.44,y+diameter-1,step*.88,33,23,IVORY)
  txt(("Prêt" if u.ready else "En attente") if u.on else "Hors ligne",x-step*.45,y+diameter+29,step*.9,29,19,color)

func lobby():
 view="lobby"
 reset()
 if state.has("launchAt"):
  drawer=""
  ceremony()
  return
 if drawer=="modes" and state.me==state.host:
  mode_panel()
  return
 if compact:
  compact_lobby()
  return
 fullscreen_button(1245,28)
 txt("RG POKER",30,20,300,65,35,GOLD).add_theme_font_override("font",DISPLAY)
 btn("Quitter",1380,28,170,54,home)
 panel(50,108,1130,734,Color("071613bf"))
 txt("VOTRE CODE",100,128,250,42,18,DIM)
 txt(code,100,175,250,54,39,GOLD,true)
 btn("Copier",370,158,150,58,copy_code)
 lobby_tools()
 var ready=state.users.size()>=2 and state.users.all(func(person):return person.ready and person.on)
 var first=page_start(state.users.size(),466,675)
 lobby_seats(first,615,250,215)
 enamel(btn("Annuler mon accord" if state.users[state.me].ready else "Je suis prêt",145,733,415,71,send.bind({"a":"ready"}),true,23),"azure")
 if state.rules.mode=="Sit & Go":
  txt("Départ à %d joueurs prêts"%state.capacity,610 if compact else 640,540 if compact else 733,540,80,24,GOLD)
 elif state.host==state.me:
  var b=btn("Lancer le tournoi",647,733,415,71,send.bind({"a":"start"}),ready,23)
  enamel(b,"gold")
  b.disabled=not ready
 else: txt("L’hôte lance le tournoi",640,733,420,71)
 chat(110)
 if drawer=="manage": manage()
 elif drawer in ["formats","variants"]: format_panel()
 elif drawer=="career": career_panel()

func copy_code():
 if OS.has_feature("web"):
  JavaScriptBridge.eval("navigator.clipboard.writeText('"+code+"')")
 else: DisplayServer.clipboard_set(code)
 toast("Code du salon   "+code)

func chat(y):
 finish(panel(1200,y,385,888-y),"112239","070e13")
 txt("C O N V E R S A T I O N",1215,y+9,344,43,17,GOLD)
 ornament("motif",1272,y+46,242,14,Color("977344"))
 var scroll=put(ScrollContainer.new(),1214,y+59,344,593-y)
 var list=VBoxContainer.new()
 scroll.add_child(list)
 for m in state.chat:
  if m.i>=0 and int(m.i) in muted: continue
  var line=Label.new()
  line.custom_minimum_size.x=316
  line.autowrap_mode=TextServer.AUTOWRAP_WORD_SMART
  line.add_theme_font_override("font",BODY)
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
  btn(emoji,1215+j*63,720,55,47,send.bind({"a":"reaction","symbol":emoji}),false,24)
 btn("Masquer…",1406,720,151,47,filters,false,17)
 txt("Salon   "+code,1210,796,350,48,18,DIM)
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
 if feed: spectator()
 elif state.has("g"): table_view()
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

func card(c,x,y,w,lit):
 var h=w*1.41
 var p=panel(x,y,w,h,Color("fffefb") if c else [Color("662132"),Color("142f60"),Color("14624d")][backs],GOLD if lit or not c else IVORY,6)
 p.pivot_offset=Vector2(w*.5,h*.5)
 if c and quality:
  var paper=ShaderMaterial.new()
  paper.shader=STOCK
  paper.set_shader_parameter("inset",lit)
  paper.set_shader_parameter("bounds",Vector2(w,h))
  p.material=paper
 if w>=35 and quality>0 and not lit:
  var shade=p.get_theme_stylebox("panel").duplicate()
  shade.shadow_color=Color("00000080")
  shade.shadow_offset=Vector2(1,3)
  shade.shadow_size=3
  p.add_theme_stylebox_override("panel",shade)
 if lit:
  var s=p.get_theme_stylebox("panel").duplicate()
  s.shadow_color=GOLD
  s.shadow_size=9
  p.add_theme_stylebox_override("panel",s)
 if c:
  var suit={"s":"♠","c":"♣","h":"♥","d":"♦"}[c[1]]
  var col=Color("d5173d") if c[1] in ["h","d"] else Color("101829")
  if four_suits:
   if c[1]=="d":col=Color("105bd9")
   if c[1]=="c":col=Color("008152")
  var rank="10" if c[0]=="T" else c[0]
  var large=w>=50
  var rank_font=int(w*(.49 if rank=="10" else .62)) if large else int(w*(.60 if rank=="10" else .7))
  var index_label=txt(rank,0,-h*.017,w*(.65 if large else 1.0),h*.49,rank_font,col,false,p)
  index_label.add_theme_font_override("font",INDEX)
  if large:
   txt(suit,w*.66,h*.04,w*.30,h*.23,int(w*.285),col,false,p).add_theme_font_override("font",SANS)
  var pip=txt(suit,0,h*.36,w,h*.62,int(w*.795),col,false,p)
  pip.add_theme_font_override("font",SANS)
  if large:
   pip.add_theme_color_override("font_shadow_color",Color(col,.16))
   pip.add_theme_constant_override("shadow_offset_y",2)
 else:
  if quality: ornament("backs",0,0,w,h,Color("ffe7b57b"),p)
  txt("♠",0,0,w,h,int(.52*w),GOLD,false,p).add_theme_font_override("font",SANS)
 return p

func chip(x,y,amount=10,columns=1):
 var p=put(CHIPS.new(),x,y,25,25)
 p.amount=amount
 p.columns=columns
 p.detail=quality>0
 p.pivot_offset=p.size*.5
 return p

func page_shift(delta):
 page_index+=delta
 redraw()

func page_start(count,x,y,per=10):
 page_index=clampi(page_index,0,int((count-1)/per))
 if count>per:
  btn("‹",x,y,70,53,page_shift.bind(-1),false,31)
  txt("%d / %d"%[page_index+1,ceili(float(count)/per)],x+70,y,102,53,20,GOLD)
  btn("›",x+172,y,70,53,page_shift.bind(1),false,31)
 return page_index*per

func standings(x,y):
 var rows=state.ranks
 var first=page_start(rows.size(),x+650,y,9)
 var live=rows.filter(func(p):return p.table>0)
 var rank=rows.find_custom(func(p):return p.uid==state.uid)+1
 txt("Rang %d   ·   %d en jeu   ·   %d éliminés"%[rank,live.size(),rows.size()-live.size()],x,y,628,52,21,GOLD)
 for j in mini(9,rows.size()-first):
  var row=rows[first+j]
  var seat="Table %d"%row.table if row.table else "Éliminé"
  if state.rules.mode=="Bounty": seat+=" · %d pts"%row.get("points",0)
  txt("%d.   %s      ·      %s      ·      %d"%[first+j+1,row.name,seat,row.stack],x,y+53+j*34,895,34,21,MINT if row.uid==state.uid else IVORY)

func table_view():
 var g=state.g
 if g.phase=="ranking":
  view="table"
  reset()
  var x=logical.x/2-460
  panel(x,38,920,579,INK,GOLD)
  sound_button(x+10,47,83,62)
  txt("Vainqueur   ·   "+state.ranks[0].name if g.ended else ("Inscrit · prochaine main" if g.waiting else "Classement général"),x+98,50,724,62,30,GOLD,true)
  standings(x+12,119)
  if state.me==state.host:
   if g.ended:
    btn("Rejouer",x+32,530,201,66,send.bind({"a":"again"}),true)
    btn("Exporter",x+242,530,200,66,export_results)
   else: btn("Reprise" if g.has("paused") else "Pause",x+32,530,394,66,request_pause,true)
  if g.ended: btn("Quitter",x+490,530,394,66,home)
  return
 if g.phase=="end" and g.id==old_id and old_result and Time.get_ticks_msec()>=final_at:
  final_view()
  return
 view="table"
 reset()
 fresh=old_hand!=g.hand or old_id!=g.id
 var changed=current_seq!=g.seq or fresh
 var reveal=not g.result.is_empty() and (not old_result or fresh)
 if reveal and g.phase=="end": final_at=Time.get_ticks_msec()+4650
 if changed: warned=false
 if changed and g.legal:
  drawer=""
  buzz(80)
  fx(4)
 motion.observe(g,previous,old_board,fresh,restoring,quality)
 var silent=restoring
 restoring=false
 if fresh: show_index=0
 if fresh:
  old_board=0
  previous=[]
 current_seq=g.seq
 old_id=g.id
 old_hand=g.hand
 old_result=not g.result.is_empty()
 if not silent:
  if reveal: fx(2)
  elif not quality and (fresh or old_board<g.board.size()):fx(0)
  elif not quality and changed:fx(1)
 if upright:
  portrait_table(g,changed,reveal)
  return
 if not studio:
  club_table(g,changed,reveal)
  return
 if compact:
  compact_table(g,changed,reveal)
  return
 panel(15,9,1560,64)
 txt("RG POKER",25,12,225,56,26,GOLD).add_theme_font_override("font",DISPLAY)
 txt("Main %d   •   %d en jeu"%[g.hand,g.ps.filter(func(p):return p.stack+p.total>0).size()],243,14,285,53,19)
 clock_label=txt("",530,14,574,52,21,GOLD)
 network_label=txt("",1106,14,115,52,18,MINT)
 sound_button(1228,14,65,52)
 btn("Tournoi",1302,14,164,52,toggle_drawer.bind("stats"),drawer in TOURNAMENT_TABS,20)
 fullscreen_button(1480,14)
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
  if j<g.board.size(): studio_board(g,j,x,425,65,lit)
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
 table_extras(g,total)
 if g.phase=="end":
  var tw=ui.get_child(0).create_tween()
  tw.tween_interval(maxf(.02,(final_at-Time.get_ticks_msec())/1000.0))
  tw.tween_callback(final_view)

func studio_deck():
 if upright:return Vector2(925,1223)
 return Vector2(824,236) if compact else Vector2(896,377)

func studio_pot():
 if upright:return Vector2(275,1225)
 return Vector2(356,238) if compact else Vector2(429,379)

func studio_board(g,j,x,y,w,lit):
 var face=card(g.board[j],x,y,w,g.board[j] in lit)
 motion.animate_card(self,face,g.board[j],studio_deck(),41 if upright else 32,motion.board.get(j))

func studio_chips(p,seat,bet):
 var pot=ui.get_transform().affine_inverse()*studio_pot() if upright else studio_pot()
 var arriving=null
 for event in motion.flights:
  if event.i!=p.i:continue
  match event.kind:
   "pay":motion.slide_chips(self,event,pot,seat,1.3,1.0)
   "sweep":motion.slide_chips(self,event,bet,pot,1.0,1.3)
   "push":
    arriving=event
    motion.slide_chips(self,event,seat,bet,1.0,1.0)
 if p.bet and not compact:
  var pile=chip(bet.x-12.5,bet.y-12.5,p.bet)
  if arriving:
   motion.play(pile,arriving.start,arriving.end-arriving.start,func(t):pile.modulate.a=smoothstep(.82,1.0,t))

func seat(g,p,x,y,mine,changed,reveal,lit):
 var active=g.turn==p.i and not g.has("paused")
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
  if previous[p.i].status!=p.status and p.status=="Tapis": toast(p.name+"   ♦   TAPIS")
  if not previous[p.i].place and p.place>1: toast(p.name+" termine en position "+str(int(p.place)))
 var cw=51 if mine else 36
 if p.initial and (not p.fold or mine):
  for j in 2:
   var c=p.cards[j] if p.cards else ""
   var face_card=card(c,x+3+j*(cw+2),y+105-cw*1.35,cw,c in lit)
   motion.pocket(self,face_card,c,studio_deck(),32,p.i,j)
 elif changed and previous and not previous[p.i].fold and quality:
  var back=card("",x+10,y+65,33,false)
  var tw=back.create_tween()
  tw.tween_property(back,"position",Vector2(583,240),.36)
  tw.tween_callback(back.queue_free)
 var bg=Color("184537f9") if active else Color("091419fa")
 panel(x-106,y+110,212,80,bg,GOLD if active or winner else Color("796343"))
 var role="D " if g.d==p.i else ""
 if g.get("rule")!="Bomb Pot": role+=("PB" if g.sbSeat==p.i else ("GB" if g.bbSeat==p.i else ""))
 txt(p.name+" "+role,x-103,y+111,206,27,16,GOLD if active else IVORY)
 txt("%d   •   %d mis"%[p.stack,p.bet],x-103,y+137,206,25,16,MINT)
 var status=p.status if on else "Hors ligne"
 if g.has("win") and not p.fold:
  status="%.1f / %.1f"%[g.win[str(int(p.i))],g.tie[str(int(p.i))]]
 if p.place>1: status="%de · Éliminé"%p.place
 if active:
  timer_fill=panel(x-100,y+187,200,4,IVORY,Color.TRANSPARENT,2)
  action_time=txt("",x-101,y+160,78,27,17,GOLD)
  status="À jouer" if on else "Hors ligne"
 txt(status,x-27 if active else x-103,y+160,132 if active else 206,27,16,GOLD if active or winner or status=="Tapis" else DIM)
 studio_chips(p,Vector2(x,y+100),Vector2(x-93,y+98))

func move(a,n=0):
 if not state.has("g"): return
 var g=state.g
 send({"a":a,"n":n,"seq":g.seq,"id":g.id})

func bet_move(a,n,game_id,seq):
 if authenticating or ws.get_ready_state()!=WebSocketPeer.STATE_OPEN: return
 if not state.has("g") or pending_bet or authenticating: return
 var g=state.g
 if g.id!=game_id or g.seq!=seq or not g.legal or g.phase!="play": return
 var l=g.legal
 if a=="raise" and (not l.raise or n<l.min or n>l.max): return
 if (a=="call" and (not l.call or l.get("shoveOnly",false))) or (a=="check" and l.call): return
 var action_id=g.legal.get("actionId",game_id+":"+str(int(seq)))
 if not send({"a":a,"actionId":action_id,"n":n,"seq":seq,"id":game_id}):
  toast("Connexion interrompue, réessaie")
  return
 pending_bet={"actionId":action_id,"id":game_id,"seq":seq,"sent_at":Time.get_ticks_msec()}
 bet_sync_at=Time.get_ticks_msec()+2500
 update_bet_controls()

func register_bet_control(control):
 bet_controls.append(control)
 if control is BaseButton: control.disabled=not pending_bet.is_empty() or authenticating or ws.get_ready_state()!=WebSocketPeer.STATE_OPEN
 elif control is HSlider: control.editable=pending_bet.is_empty() and not authenticating and ws.get_ready_state()==WebSocketPeer.STATE_OPEN
 return control

func update_bet_controls():
 for control in bet_controls:
  if not is_instance_valid(control): continue
  if control is BaseButton: control.disabled=not pending_bet.is_empty() or authenticating or ws.get_ready_state()!=WebSocketPeer.STATE_OPEN
  elif control is HSlider: control.editable=pending_bet.is_empty() and not authenticating and ws.get_ready_state()==WebSocketPeer.STATE_OPEN

func bet_button(label,x,y,w,h,fn,primary=false,sz=20):
 var b=btn(label,x,y,w,h,fn,primary,sz,false)
 if not studio:
  var tone="slate"
  if label.begins_with("Suivre") or label=="Parole":tone="azure"
  elif primary:tone="gold"
  elif label in ["Se coucher","Fold"]:tone="ruby"
  elif label=="Tapis":tone="red"
  enamel(b,tone)
  if primary:b.add_theme_font_override("font",INDEX)
 return register_bet_control(b)

func plan_action(key,cost):
 var g=state.g
 planned={} if planned.get("key")==key else {"key":key,"id":g.id,"hand":g.hand,"street":g.board.size(),"cost":cost}
 redraw()

func check_plan():
 if not planned: return
 var choice=planned
 planned={}
 if not state.has("g") or state.g.phase!="play": return
 var g=state.g
 var p=g.ps[state.me]
 if g.phase!="play": return
 if g.id!=choice.id or g.hand!=choice.hand or g.phase!="play" or g.has("paused") or p.fold or not p.stack or g.board.size()!=choice.street: return
 var due=min(p.stack,g.price-p.bet)
 if choice.key in ["check","call"] and due!=choice.cost: return
 if not g.legal:
  planned=choice
  return
 var action=choice.key
 if action=="auto": action="fold" if due else "check"
 bet_move(action,0,g.id,g.seq)

func prepare_controls(g,y):
 var p=g.ps[state.me]
 if g.phase!="play" or p.fold or not p.stack: return false
 var due=min(p.stack,g.price-p.bet)
 var keys=["fold","call" if due else "check","auto"]
 var titles=["Se coucher","Suivre %d"%due if due else "Parole","Parole ou fold"]
 txt("À "+g.ps[g.turn].name+" de jouer",25,y,303,85,21,GOLD)
 if g.get("rule")=="Tapis ou Fold" and due:
  keys.remove_at(1)
  titles.remove_at(1)
 for j in keys.size():
  btn(titles[j],338+j*280,y,268,85,plan_action.bind(keys[j],due),planned.get("key")==keys[j],22)
 return true

func push_controls(g):
 if g.get("rule")!="Tapis ou Fold":return false
 var l=g.legal
 var p=g.ps[state.me]
 var y=1950 if upright else (545 if compact else 778)
 var h=204 if upright else (98 if compact else 79)
 var size=42 if upright else 27
 var has_bank=p.get("bank",0)>0
 var label="Tapis   %d"%l.max
 var action="raise"
 if not l.raise:
  action="call" if l.call else "check"
  label=("Suivre   %d"%l.call if l.call<p.stack else "Tapis   %d"%l.call) if l.call else "Parole"
 if upright:
  txt("Tapis ou Fold   ·   Engagé %d   ·   À suivre %d"%[p.bet,l.call],20,1794,1160,105,38,GOLD)
 bet_button("Se coucher",28,y,340,h,bet_move.bind("fold",0,g.id,g.seq),false,size)
 bet_button(label,387,y,495 if has_bank else 783,h,bet_move.bind(action,int(l.max) if action=="raise" else 0,g.id,g.seq),true,size)
 if has_bank:
  bet_button("+ %d s"%ceili(p.bank/1000.0),901,y,269,h,bet_move.bind("bank",0,g.id,g.seq),false,size)
 return true

func bank_control(g,x,y,h):
 var bank=g.ps[state.me].get("bank",0)
 if not bank: return false
 bet_button("+ %d s"%ceili(bank/1000.0),x,y,180,h,bet_move.bind("bank",0,g.id,g.seq),false,20)
 return true

func after_hand(g):
 if g.phase not in ["pause","end"] or not g.result: return false
 var p=g.ps[state.me]
 var y=536 if compact else 759
 var actions=[]
 var rules=state.rules
 if p.initial and g.board.size()<5 and not g.has("rabbit"): actions.append(["Rabbit Hunt","rabbit"])
 if not p.fold and g.get("history",[]) and g.history[0].has("revealed") and not g.has("shown") and g.ps.filter(func(q):return not q.fold).size()==1: actions.append(["Montrer mes cartes","show"])
 if not p.stack and rules.rebuys and not p.get("returning",false) and (rules.rebuys<0 or p.get("rebuys",0)<rules.rebuys): actions.append(["Recave +%d"%state.buy,"rebuy"])
 if p.stack and rules.addon and not p.get("added",false) and not p.get("requested",false) and g.ps.filter(func(q):return q.stack>0).size()>1: actions.append(["Add-on +%d"%state.buy,"addon"])
 var results=g.result.map(func(r):return g.ps[r.i].name+" +%d"%r.amount)
 var status="   /   ".join(results)
 if p.get("returning",false): status+="   ·   Recave confirmée"
 if p.get("requested",false): status+="   ·   Add-on confirmé"
 if g.has("shown"): status+="   ·   Cartes montrées"
 if g.has("rabbit"):
  txt("Rabbit Hunt",36,y+45,230,63,24,GOLD)
  for j in 5: card(g.rabbit[j],272+j*52,y+44,44,false)
 if not actions and not g.has("rabbit") and not p.get("returning",false) and not p.get("requested",false) and not g.has("shown"): return false
 txt(status,34,y,1120,41,21,GOLD)
 var start=551 if g.has("rabbit") else 35
 for j in actions.size():
  var w=(1150-start)/actions.size()
  btn(actions[j][0],start+j*w,y+43,w-9,66,send.bind({"a":actions[j][1],"id":g.id,"hand":g.hand}),j==0,21)
 return true

func controls(g,total,changed):
 finish(panel(12,753,1176,136,INK,Color.TRANSPARENT,18),"111c32","05090f")
 if g.has("paused"):
  paused_controls(g)
  return
 if after_hand(g): return
 if not g.legal:
  if prepare_controls(g,548 if compact else 775): return
  var s="Prochaine main…" if g.turn<0 else "À "+g.ps[g.turn].name+" de jouer"
  if g.phase=="runout": s=equity_message(g)
  if g.result:
   var results=[]
   for r in g.result: results.append(g.ps[r.i].name+" +%d · "%r.amount+r.name)
   s="     /     ".join(results)
  txt(s,38,765,1120,95,21,GOLD,true)
  return
 var l=g.legal
 if push_controls(g):return
 var bank=bank_control(g,39,818,48)
 bet_button("Se coucher",39,765 if bank else 778,180,48 if bank else 79,bet_move.bind("fold",0,g.id,g.seq))
 bet_button("Suivre %d"%l.call if l.call else "Parole",231,778,205,79,bet_move.bind("call" if l.call else "check",0,g.id,g.seq),true)
 if not l.raise: return
 if changed: wager=l.min
 wager=clampi(int(wager),int(l.min),int(l.max))
 var slider=register_bet_control(put(HSlider.new(),467,829,424,32))
 betting_slider(slider)
 slider.min_value=l.min
 slider.max_value=l.max
 slider.step=1
 slider.value=wager
 var label="Relancer à " if g.price else "Miser "
 var confirm=bet_button(label+str(int(wager)),916,777,242,80,confirm_raise.bind(g.id,g.seq),true)
 slider.value_changed.connect(func(v): wager=v;confirm.text=label+str(int(v)))
 shortcuts(g,total,slider,452,766,77,46,18)

func confirm_raise(game_id,seq):
 bet_move("raise",int(wager),game_id,seq)

func final_view():
 if not state.has("g") or state.g.phase!="end": return
 drawer=""
 view="final"
 reset()
 var ranking=state.g.ps.duplicate()
 ranking.sort_custom(func(a,b): return a.place<b.place)
 var win=ranking[0]
 panel(36,78,515,777,Color("021815ec"),GOLD,27)
 ornament("corner",36,78,515,777)
 ornament("motif",103,208,375,18)
 if quality:ornament("burst",25,25,550,450)
 var crown=txt("♛",60,76,463,140,110,GOLD)
 foil(crown,463,140)
 var champ=actor(win.skin,290,244,336)
 if quality: celebration()
 fly(champ,Vector2(120,890))
 txt(win.name,22,678,550,72,48,GOLD,true)
 txt("VAINQUEUR DU TOURNOI",20,758,550,48,22)
 panel(574,75,980,733)
 txt("Classement final",600,96,937,77,43,GOLD,true)
 sound_button(1450,96,80,65)
 var rows=[["Rang","Pseudo","Gagnées","Jouées","Pot max.","Meilleure main","Durée"]]
 for p in ranking: rows.append([int(p.place),p.name,int(p.won),int(p.played),int(p.big),p.comb,duration(p.seconds*1000)])
 for j in rows.size():
  for k in 7: txt(rows[j][k],[586,654,836,940,1026,1132,1396][k],185+j*45,[66,181,100,84,105,260,134][k],43,17,GOLD if j<=1 else IVORY)
 btn("Menu principal",634,704,385,68,home)
 if state.rules.mode=="Bounty": txt("Primes du vainqueur   ·   %d points"%win.get("points",0),20,806,550,48,22,GOLD)
 if state.host==state.me: btn("Exporter",1078,785,404,58,export_results)
 if state.host==state.me: btn("Rejouer",1078,704,404,68,send.bind({"a":"again"}),true)

func club_home():
 var outer=ui
 var canvas=put(Control.new(),0,0,1200,660)
 canvas.scale=logical/Vector2(1200,660)
 ui=canvas
 pic(CLUB,0,0,1200,660)
 if quality==2: ornament("stars",0,0,683,630)
 var mark=txt("RG",38,54,170,114,92,GOLD)
 mark.add_theme_font_override("font",DISPLAY)
 foil(mark,170,114)
 var title=txt("POKER",197,54,345,114,92,IVORY)
 title.add_theme_font_override("font",DISPLAY)
 title.add_theme_color_override("font_shadow_color",Color("010806"))
 title.add_theme_constant_override("shadow_offset_y",3)
 ornament("motif",56,42,468,14,Color("dcb672"))
 txt("T E X A S   H O L D ’ E M     •     N O   L I M I T",41,162,502,39,19,GOLD)
 var frame=panel(694,29,468,602,Color("081528f5"),Color("c49c59"),22)
 var trim=frame.get_theme_stylebox("panel")
 trim.shadow_size=20
 trim.shadow_color=Color("01080597")
 ornament("corner",694,29,468,602,Color("b59353"))
 panel(736,64,100,100,Color("133831"),GOLD,50)
 var face=actor(skin,786,54,86)
 txt("VOTRE PROFIL",854,63,254,26,16,GOLD).horizontal_alignment=HORIZONTAL_ALIGNMENT_LEFT
 txt(nick,853,87,264,48,31,IVORY).horizontal_alignment=HORIZONTAL_ALIGNMENT_LEFT
 txt("Personnaliser   ›",854,134,264,26,19,MINT).horizontal_alignment=HORIZONTAL_ALIGNMENT_LEFT
 var edit=btn("",728,55,390,112,open_profile.bind("home"))
 for key in ["normal","hover","pressed","focus"]: edit.add_theme_stylebox_override(key,StyleBoxEmpty.new())
 edit.tooltip_text="Modifier le pseudo et le personnage"
 var play=btn("Créer un salon",730,190,396,80,menu.bind("owner"),true,28)
 var metal=put(Panel.new(),0,0,396,80,play)
 metal.show_behind_parent=true
 metal.add_theme_stylebox_override("panel",box(IVORY,GOLD,14))
 foil(metal,396,80)
 play.add_theme_stylebox_override("normal",StyleBoxEmpty.new())
 ornament("plus",23,23,34,34,INK,play)
 var join=btn("Rejoindre un salon",730,285,396,80,menu.bind("join"),false,27)
 join.add_theme_stylebox_override("normal",box(Color("103669"),Color("558aca"),14))
 ornament("exit",19,25,30,30,GOLD,join)
 ornament("motif",742,388,372,16,Color("846e44"))
 for j in 3:
  var y=417+j*53
  var b=btn("",729,y,398,50,[menu.bind("settings"),menu.bind("rules"),fullscreen][j])
  b.add_theme_stylebox_override("normal",StyleBoxEmpty.new())
  ornament(["sliders","book","expand"][j],13,12,26,26,GOLD,b)
  txt(["Paramètres","Règles du poker","Plein écran"][j],59,0,285,50,23,IVORY,false,b).horizontal_alignment=HORIZONTAL_ALIGNMENT_LEFT
  txt("›",350,0,38,47,32,GOLD,false,b)
 txt("10 max. par table    •    Jetons fictifs",731,579,394,29,18,DIM)
 if quality:
  frame.modulate.a=.4
  frame.create_tween().tween_property(frame,"modulate:a",1,.32)
 ui=outer

func toggle_drawer(which):
 drawer="" if drawer==which else which
 redraw()

func portrait_table(g,changed,reveal):
 panel(10,10,1180,2260,Color("0a1429f8"),Color("96723f"),30)
 if studio:pic(TABLE,-440,320,2080,1350)
 finish(panel(0,0,1200,165,INK,Color.TRANSPARENT,0),"13243b","060910")
 txt("RG",25,12,147,71,57,GOLD).add_theme_font_override("font",DISPLAY)
 txt("Main %d"%g.hand,166,19,182,63,36,IVORY)
 network_label=txt("",370,19,174,63,31,MINT)
 clock_label=txt("",23,110,1154,54,34,IVORY)
 sound_button(562,3,135,106)
 enamel(btn("Tournoi",708,3,239,106,toggle_drawer.bind("stats"),false,35),"slate")
 enamel(btn("Chat",958,3,213,106,toggle_drawer.bind("chat"),false,35),"slate")
 var total=0
 var root_ui=ui
 if not studio:
  total=render_arena(g,reveal,165,1590)
  previous=g.ps.duplicate(true)
 else:
  var lit=[]
  for res in g.result: lit.append_array(res.cards)
  for p in g.ps: total+=p.total
  var count=g.ps.size()-1
  var rows=ceili(count/2.0)
  for j in g.ps.size():
   var i=(int(state.me)+j)%g.ps.size()
   var row=int((j-1)/2.0)
   var x=600 if j==0 or (j==count and count%2) else (310 if j%2 else 890)
   var y=1517 if j==0 else 178+row*201+(5-rows)*99
   var factor=2.1 if j==0 else 1.83
   var group=put(Control.new(),x,y,1,1)
   group.scale=Vector2.ONE*factor
   ui=group
   compact_seat(g,g.ps[i],0,0,j==0,reveal,lit)
   ui=root_ui
  previous=g.ps.duplicate(true)
  panel(22,1190,1156,316,Color("07241fee"),GOLD,20)
  motion.draw_deck(self,studio_deck(),41)
  if total:chip(studio_pot().x-12,studio_pot().y-12,total,3).scale=Vector2.ONE*1.65
  txt("Pot   %d"%total if not g.result else g.result[0].name,28,1192,1144,66,42,GOLD,true)
  for j in 5:
   if j<g.board.size(): studio_board(g,j,141+j*187,1264,162,lit)
   else: panel(141+j*187,1264,162,228,Color("0c3b32"),Color("a58a55"))
  old_board=g.board.size()
 finish(panel(0,1758,1200,522,INK,Color.TRANSPARENT,0),"111c32","05090f")
 if g.legal and push_controls(g):
  pass
 elif g.legal:
  var l=g.legal
  var p=g.ps[state.me]
  txt("Engagé %d   ·   À suivre %d   ·   Minimum %s"%[p.bet,l.call,str(int(l.min)) if l.raise else "—"],30,1763,1140,68,34,MINT)
  if l.raise:
   if changed: wager=l.min
   wager=clampi(int(wager),int(l.min),int(l.max))
   var slider=register_bet_control(put(HSlider.new(),58,1960,1084,106))
   betting_slider(slider)
   slider.min_value=l.min
   slider.max_value=l.max
   slider.step=1
   slider.value=wager
   var caption="Relancer à" if g.price else "Miser"
   var confirm=bet_button(caption+"\n%d"%wager,864,2080,303,145,confirm_raise.bind(g.id,g.seq),true,38)
   slider.value_changed.connect(func(v):wager=v;confirm.text=caption+"\n%d"%v)
   shortcuts(g,total,slider,32,1838,190,115,34)
  bet_button("Fold",32,2080,211,145,bet_move.bind("fold",0,g.id,g.seq),false,39)
  bet_button("Suivre %d"%l.call if l.call else "Parole",254,2080,332 if p.get("bank",0)>0 else 597,145,bet_move.bind("call" if l.call else "check",0,g.id,g.seq),true,39)
  if p.get("bank",0)>0: bet_button("+ %d s"%ceili(p.bank/1000.0),597,2080,255,145,bet_move.bind("bank",0,g.id,g.seq),false,38)
 else:
  var controls_layer=put(Control.new(),0,1010,1200,660)
  controls_layer.scale.y=1.6
  ui=controls_layer
  compact_controls(g,total,changed)
  ui=root_ui
 if drawer=="chat": compact_chat()
 elif drawer in TOURNAMENT_TABS: tournament_panel(g)
 if g.phase=="end":
  var tw=ui.get_child(0).create_tween()
  tw.tween_interval(maxf(.02,(final_at-Time.get_ticks_msec())/1000.0))
  tw.tween_callback(final_view)

func shortcuts(g,total,slider,x,y,spacing,h,font):
 var l=g.legal
 var amounts=[l.min,2*g.bb,3*g.bb,g.price+floor((total+l.call)*.5),g.price+total+l.call,l.max]
 var labels=["Min","2 BB","3 BB","½ pot","Pot","Tapis"]
 var p=g.ps[state.me]
 if l.max<p.stack+p.bet:
  labels[4]="¾ pot"
  amounts[4]=g.price+floor((total+l.call)*.75)
  labels[5]="Pot"
 for j in 6:
  bet_button(labels[j],x+j*spacing,y,spacing-5,h,slider.set_value.bind(clamp(amounts[j],l.min,l.max)),false,font)

# Only cache the non-interactive playing surface. The action clock, bet buttons,
# network indicators, chat and overlays remain live on the main viewport.
func render_arena(g,reveal,y,h):
 var outer=ui
 var surface
 var mount=ui
 var cached=(cache_table or quality==0) and g.phase=="play"
 if cached:
  var frame=put(TextureRect.new(),0,y,1200,h)
  frame.expand_mode=TextureRect.EXPAND_IGNORE_SIZE
  surface=SubViewport.new()
  surface.disable_3d=true
  surface.transparent_bg=true
  surface.gui_disable_input=true
  var pixels=frame.size*outer.scale
  var factor=minf(1.0,sqrt(1800000.0/maxf(1.0,pixels.x*pixels.y)))
  surface.size=Vector2i((pixels*factor).ceil().max(Vector2(2,2)))
  surface.render_target_update_mode=SubViewport.UPDATE_ALWAYS
  frame.add_child(surface)
  frame.texture=surface.get_texture()
  mount=put(Control.new(),0,0,1200,h,surface)
  mount.scale=Vector2(surface.size)/frame.size
 var arena=put(ARENA.instantiate(),0,0 if cached else y,1200,h,mount)
 ui=arena
 var total=arena.render(self,g,reveal)
 ui=outer
 if cached:
  if is_instance_valid(timer_ring):
   var layer=put(Control.new(),0,y,1200,h)
   var seat=timer_ring.get_parent()
   if seat!=arena:
    layer.position+=seat.position
    layer.scale=seat.scale
   for node in [timer_ring,timer_fill,action_time]:node.reparent(layer,false)
  var remaining=motion.busy_until-motion.now
  if remaining>0:
   var tw=arena.create_tween()
   tw.tween_interval(remaining+.06)
   tw.tween_callback(func():surface.render_target_update_mode=SubViewport.UPDATE_ONCE)
  else:surface.render_target_update_mode=SubViewport.UPDATE_ONCE
 return total

func club_table(g,changed,reveal):
 var total=render_arena(g,reveal,62 if compact else 79,468 if compact else 672)
 previous=g.ps.duplicate(true)
 if compact:
  finish(panel(0,0,1200,62,INK,Color.TRANSPARENT,0),"152943","080c12")
  txt("RG",10,2,63,56,35,GOLD).add_theme_font_override("font",DISPLAY)
  txt("N° %d"%g.hand,74,4,93,55,21,IVORY)
  network_label=txt("",171,4,120,55,19,MINT)
  clock_label=txt("",290,4,518,55,21,IVORY)
  sound_button(813,3,83,57)
  enamel(btn("Tournoi",905,3,155,57,toggle_drawer.bind("stats"),false,23),"slate")
  enamel(btn("Chat",1066,3,126,57,toggle_drawer.bind("chat"),false,23),"slate")
  compact_controls(g,total,changed)
  if drawer=="chat":compact_chat()
 else:
  finish(panel(0,0,1600,79,INK,Color.TRANSPARENT,0),"13243b","060910")
  txt("RG POKER",26,12,225,56,30,GOLD).add_theme_font_override("font",DISPLAY)
  txt("Main %d   ·   %d en jeu"%[g.hand,g.ps.filter(func(p):return p.stack+p.total>0).size()],248,14,285,53,21)
  clock_label=txt("",530,14,574,52,21,IVORY)
  network_label=txt("",1106,14,115,52,18,MINT)
  sound_button(1228,14,65,52)
  btn("Tournoi",1302,14,164,52,toggle_drawer.bind("stats"),drawer!="",20)
  fullscreen_button(1480,14)
  finish(panel(1200,89,385,267),"15263e","080f16")
  txt("A C T I O N S",1214,97,346,45,17,GOLD)
  ornament("motif",1272,134,242,14,Color("977344"))
  var lines=g.log.slice(-6)
  for j in lines.size():
   var line=lines[j].replace(" · Call "," · Suivi ").replace(" · Raise "," · Relance ")
   if " · Check " in line:line=line.get_slice(" · Check ",0)+" · Parole"
   if " · Fold " in line:line=line.get_slice(" · Fold ",0)+" · Couché"
   var recent=j==lines.size()-1
   if recent:panel(1210,149+j*32,365,31,Color("13345c"),Color.TRANSPARENT,8)
   txt(line,1226,149+j*32,336,31,18,MINT if recent else DIM).horizontal_alignment=HORIZONTAL_ALIGNMENT_LEFT
  chat(366)
  controls(g,total,changed)
 if drawer in TOURNAMENT_TABS: tournament_panel(g)
 if g.phase=="end":
  ui.get_child(0).create_tween().tween_callback(final_view).set_delay(maxf(.02,(final_at-Time.get_ticks_msec())/1000.0))

func compact_table(g,changed,reveal):
 if changed and g.turn==state.me: drawer=""
 pic(TABLE,55,43,1090,522)
 panel(6,2,1188,60)
 txt("Main %d"%g.hand,7,4,144,55,22)
 network_label=txt("",151,4,132,55,21,MINT)
 clock_label=txt("",284,4,524,55,21,GOLD)
 sound_button(813,3,83,57)
 btn("Tournoi",905,3,155,57,toggle_drawer.bind("stats"),drawer in TOURNAMENT_TABS,23)
 btn("Chat",1066,3,126,57,toggle_drawer.bind("chat"),drawer=="chat",23)
 var total=0
 var lit=[]
 for p in g.ps: total+=p.total
 for res in g.result: lit.append_array(res.cards)
 panel(403,218,394,47,Color("07171bf5"),Color("aa8951"),20)
 txt("Pot   %d"%total if not g.result else g.result[0].name,330,218,540,47,30,GOLD,true)
 for j in 5:
  var x=386+j*88
  if j<g.board.size(): studio_board(g,j,x,270,78,lit)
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
 table_extras(g,total)
 if drawer=="chat":
  compact_chat()
 if g.phase=="end":
  var tw=ui.get_child(0).create_tween()
  tw.tween_interval(maxf(.02,(final_at-Time.get_ticks_msec())/1000.0))
  tw.tween_callback(final_view)

func compact_seat(g,p,x,y,mine,reveal,lit):
 var active=g.turn==p.i and not g.has("paused")
 var winner=g.result.any(func(r):return r.i==p.i)
 var on=state.users[p.i].on
 var w=338 if mine else 260
 var left=x-w/2
 panel(left,y,w,106,Color("164a3e") if active else Color("08171cf5"),GOLD if active or winner else Color("736044"))
 var face=actor(p.skin,left+42,y+1,80)
 if quality and (winner or (previous and previous[p.i].bet!=p.bet)):
  face.pivot_offset=Vector2(40,100)
  face.rotation=-.09 if winner else .075
  face.create_tween().tween_property(face,"rotation",0,.45).set_trans(Tween.TRANS_SINE)
 if p.fold: face.modulate=Color("85878c")
 var role="D " if g.d==p.i else ""
 if g.get("rule")!="Bomb Pot": role+=("PB" if g.sbSeat==p.i else ("GB" if g.bbSeat==p.i else ""))
 var tx=left+82
 var tw=157 if mine else 174
 txt(p.name,tx,y+1,tw,27,21,GOLD if active else IVORY)
 txt("%d  ·  %d"%[p.stack,p.bet],tx,y+27,tw,26,20,MINT)
 var status=p.status if on else "Absent"
 if g.has("win") and not p.fold:
  status="%.1f / %.1f"%[g.win[str(int(p.i))],g.tie[str(int(p.i))]]
 if p.place>1: status="%de"%p.place
 txt(role,tx,y+54,tw,23,18,GOLD)
 if active:
  timer_fill=panel(left+8,y+102,w-16,4,IVORY,Color.TRANSPARENT,2)
  action_time=txt("",tx,y+76,tw,28,23,GOLD)
 else: txt(status,tx,y+76,tw,28,20,GOLD if winner or status=="Tapis" else DIM)
 if p.initial and (not p.fold or mine):
  var cw=47 if mine else (35 if p.cards else 20)
  for j in 2:
   var c=p.cards[j] if p.cards else ""
   var face_card=card(c,(left+236 if mine else left+4)+j*(cw+2),y+102-cw*1.41,cw,c in lit)
   var source=ui.get_transform().affine_inverse()*studio_deck() if upright else studio_deck()
   motion.pocket(self,face_card,c,source,41/ui.scale.x if upright else 32,p.i,j)
 studio_chips(p,Vector2(left+60,y+70),Vector2(x,y+40))

func compact_controls(g,total,changed):
 var l=g.legal
 finish(panel(0,530,1200,130,INK,Color.TRANSPARENT,0),"111c32","05090f")
 if g.has("paused"):
  paused_controls(g)
  return
 if after_hand(g): return
 if not g.legal:
  if prepare_controls(g,548 if compact else 775): return
  var s="Prochaine main…" if g.turn<0 else "À "+g.ps[g.turn].name+" de jouer"
  if g.phase=="runout": s=equity_message(g)
  if g.ps[state.me].place>1: s="Spectateur   •   "+s
  if g.result:
   s="   /   ".join(g.result.map(func(r):return g.ps[r.i].name+" +%d"%r.amount))
  txt(s,14,542,1170,100,24,GOLD,true)
  return
 if push_controls(g):return
 var bank=bank_control(g,13,596,54)
 bet_button("Se coucher",13,536 if bank else 545,182,54 if bank else 98,bet_move.bind("fold",0,g.id,g.seq),false,25)
 bet_button("Suivre %d"%l.call if l.call else "Parole",202,545,223,98,bet_move.bind("call" if l.call else "check",0,g.id,g.seq),true,25)
 if not l.raise: return
 if changed: wager=l.min
 wager=clampi(int(wager),int(l.min),int(l.max))
 var slider=register_bet_control(put(HSlider.new(),447,604,475,48))
 betting_slider(slider)
 slider.min_value=l.min
 slider.max_value=l.max
 slider.step=1
 slider.value=wager
 var label="Relancer à" if g.price else "Miser"
 var confirm=bet_button(label+"\n"+str(int(wager)),946,545,239,98,confirm_raise.bind(g.id,g.seq),true,26)
 slider.value_changed.connect(func(v): wager=v;confirm.text=label+"\n"+str(int(v)))
 shortcuts(g,total,slider,432,535,85,65,20)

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
  btn(emoji,300+j*115,434,105,73,send.bind({"a":"reaction","symbol":emoji}),false,30)
 btn("Masquer…",650,434,250,73,compact_mute,false,24)

func compact_mute():
 panel(287,68,626,456,INK,GOLD)
 for j in state.users.size():
  btn(("Afficher " if j in muted else "Masquer ")+state.users[j].name,294+308*(j%2),81+int(j/2)*87,302,78,toggle_mute.bind(j),false,20)

func compact_lobby():
 finish(panel(0,0,1200,102),"13243b","060910")
 txt("CODE",126,11,122,26,17,DIM)
 txt(code,126,37,122,50,34,GOLD,true)
 btn("Copier",250,12,135,78,copy_code,false,23)
 lobby_tools()
 btn("Chat",903,12,119,78,toggle_drawer.bind("chat"),drawer=="chat",23)
 btn("Quitter",1032,12,153,78,home,false,23)
 var ready=state.users.size()>=2 and state.users.all(func(person):return person.ready and person.on)
 var first=page_start(state.users.size(),478,474)
 lobby_seats(first,600,108,229)
 enamel(btn("Annuler mon accord" if state.users[state.me].ready else "Je suis prêt",38,540,540,92,send.bind({"a":"ready"}),true,29),"azure")
 if state.rules.mode=="Sit & Go":
  txt("Départ à %d joueurs prêts"%state.capacity,610 if compact else 640,540 if compact else 733,540,80,24,GOLD)
 elif state.host==state.me:
  var b=btn("Lancer le tournoi",622,540,540,92,send.bind({"a":"start"}),ready,29)
  enamel(b,"gold")
  b.disabled=not ready
 else: txt("L’hôte lance le tournoi",622,540,540,92,25)
 if drawer=="chat": compact_chat()
 if drawer=="manage": manage()
 elif drawer in ["formats","variants"]: format_panel()
 elif drawer=="career": career_panel()

func fullscreen_button(x,y):
 btn("Écran",x,y,88,54,fullscreen,false,18)

func fullscreen():
 if OS.has_feature("web"):
  JavaScriptBridge.eval("""if(document.fullscreenElement){document.exitFullscreen()}else if(document.documentElement.requestFullscreen){document.documentElement.requestFullscreen().catch(()=>{})}""")
 else:
  var full=DisplayServer.window_get_mode()==DisplayServer.WINDOW_MODE_FULLSCREEN
  DisplayServer.window_set_mode(DisplayServer.WINDOW_MODE_WINDOWED if full else DisplayServer.WINDOW_MODE_FULLSCREEN)

func buzz(ms):
 if not haptics: return
 if OS.has_feature("web"):
  JavaScriptBridge.eval("if(navigator.vibrate && document.visibilityState==='visible')navigator.vibrate(%d)"%ms)
 elif OS.has_feature("mobile"): Input.vibrate_handheld(ms)

func load_audio():
 # The synchronous Web copy survives a reload before IndexedDB has flushed.
 var prefs={}
 if OS.has_feature("web"):
  var stored=JavaScriptBridge.eval("try { localStorage.getItem('rgpoker-audio') || '{}' } catch (_) { '{}' }")
  if stored is String:
   var decoded=JSON.parse_string(stored)
   if decoded is Dictionary:prefs=decoded
 for key in ["sound","effects_enabled","alerts_enabled","haptics","ambient","track"]:
  var value=prefs.get(key,cfg.get_value("p",key,get(key)))
  if key=="ambient":
   if value is float or value is int:ambient=clampf(value,0,1)
  elif key=="track":
   if value is float or value is int:track=clampi(int(value),0,3)
  elif value is bool:set(key,value)

func save_audio():
 var prefs={"sound":sound,"effects_enabled":effects_enabled,"alerts_enabled":alerts_enabled,"haptics":haptics,"ambient":ambient,"track":track}
 for key in prefs:cfg.set_value("p",key,prefs[key])
 cfg.save("user://royale.cfg")
 if OS.has_feature("web"):
  var value=JSON.stringify(JSON.stringify(prefs))
  JavaScriptBridge.eval("try { localStorage.setItem('rgpoker-audio', "+value+") } catch (_) {}")

func choose_track():
 music.stop()
 music.stream=[SOUNDS[3],preload("res://art/minuit.ogg"),preload("res://art/room.wav"),null][track]

func play_music():
 if sound and music.stream and ambient>0:
  music.volume_db=linear_to_db(ambient)
  if not music.playing:music.play()
 else:music.stop()

func audio_setting(key,url=null):
 if url!=null:endpoint=url.text
 match key:
  "sound":sound=not sound
  "effects_enabled":effects_enabled=not effects_enabled
  "alerts_enabled":alerts_enabled=not alerts_enabled
  "track":
   track=(track+1)%TRACKS.size()
   choose_track()
  "ambient":ambient=fmod(ambient+.25,1.25)
  "haptics":
   haptics=not haptics
   buzz(65)
  _:return
 # Interrupt sounds that were already playing, including a long victory effect.
 for node in get_children():
  if node is AudioStreamPlayer and node.has_meta("alert"):
   if not sound or not (alerts_enabled if node.get_meta("alert") else effects_enabled):
    node.stop()
    node.queue_free()
 play_music()
 save_audio()
 if url!=null:menu("settings")
 else:refresh_audio()

func sound_button(x,y,w,h):
 var b=btn("",x,y,w,h,audio_setting.bind("sound"),false,20,false)
 b.name="TableSound"
 enamel(b,"slate")
 var d=h*.65
 sound_icon=ornament("speaker",(w-d)/2,(h-d)/2,d,d,IVORY,b)
 refresh_audio()

func refresh_audio():
 if is_instance_valid(sound_icon):
  sound_icon.design="speaker" if sound else "muted"
  sound_icon.ink=IVORY if sound else Color("ff937e")
  sound_icon.get_parent().tooltip_text="Couper le son" if sound else "Réactiver le son"
  sound_icon.queue_redraw()
 if audio_buttons.is_empty():return
 audio_buttons.sound.text="Couper tous les sons" if sound else "Réactiver le son"
 audio_buttons.track.text="Ambiance   ·   "+TRACKS[track]
 audio_buttons.ambient.text="Volume ambiance   ·   %d %%"%(ambient*100)
 audio_buttons.effects_enabled.text="Bruitages   ·   "+("Oui" if effects_enabled else "Non")
 audio_buttons.alerts_enabled.text="Alertes de tour   ·   "+("Oui" if alerts_enabled else "Non")
 audio_buttons.haptics.text="Vibrations   ·   "+("Oui" if haptics else "Non")

func audio_panel(x,y):
 txt("Sur cet appareil uniquement",x+16,y+84,884,90 if upright else 57,39 if upright else 25,GOLD,true)
 var keys=["sound","haptics","track","ambient","effects_enabled","alerts_enabled"]
 for j in keys.size():
  var key=keys[j]
  var b:Button
  if upright:
   b=btn("",x-70,y+196+j*147,1056,128,audio_setting.bind(key),false,39,false)
  else:
   b=btn("",x+27+(j%2)*438,y+151+int(j/2)*94,424,79,audio_setting.bind(key),false,23,false)
  enamel(b,"azure" if key=="sound" else "slate")
  audio_buttons[key]=b
 refresh_audio()

func mode_caption():
 return state.rules.mode+"  ·  "+state.rules.get("variant","No Limit")

func lobby_tools():
 var host=state.me==state.host
 var seats=2 if state.rules.mode=="Heads-up" else state.cap
 var count="%d/%d   ·   %d/table"%[state.users.size(),state.capacity,seats]
 var summary="Entrées fermées" if state.locked else count
 var x=395 if compact else 542
 var y=12 if compact else 149
 var width=498 if compact else 604
 var manage_width=154 if compact else 190
 btn("Profil",12 if compact else 350,12 if compact else 28,110 if compact else 150,78 if compact else 54,toggle_drawer.bind("career"),false,21)
 if host:
  btn("Gérer\n"+summary,x,y,manage_width,78,toggle_drawer.bind("manage"),false,17 if compact else 20)
  x+=manage_width+10
  width-=manage_width+10
 var label="Mode de jeu" if host else summary
 var action=open_mode_choice if host else toggle_drawer.bind("formats")
 enamel(btn(label+"\n"+mode_caption(),x,y,width,78,action,false,20 if compact else 23),"azure")

func cycle_delay():
 var values=[-1,0,15,30]
 var delay=values[(values.find(int(state.delay))+1)%4]
 send({"a":"settings","delay":delay,"cap":state.cap,"first":state.first,"locked":state.locked,"buy":state.buy})

func cycle_cap():
 var cap=4 if state.cap>=10 else state.cap+2
 send({"a":"settings","cap":cap,"buy":state.buy,"first":state.first,"locked":state.locked})

func cycle_timer(bank):
 var key="bankMs" if bank else "turnMs"
 var choices=[0,15000,30000,60000] if bank else [15000,30000,45000,60000]
 var data={"a":"settings","buy":state.buy,"first":state.first,"locked":state.locked}
 data[key]=choices[(choices.find(int(state[key]))+1)%choices.size()]
 send(data)

func configure(buy,first,locked):
 send({"a":"settings","buy":buy,"first":first,"locked":locked})

func change_rule(key,value):
 var data={"a":"settings","buy":state.buy,"first":state.first,"locked":state.locked}
 data[key]=value
 send(data)

func next_rule(key,values):
 var current=state.get(key,state.rules.get(key))
 change_rule(key,values[(values.find(int(current))+1)%values.size()])

func init_mode_choice(initial=false):
 mode_pick={"mode":state.rules.mode,"variant":state.rules.get("variant","No Limit"),"initial":initial,"back":drawer}
 mode_sending=false
 drawer="modes"

func open_mode_choice():
 if state.me!=state.host or state.has("g") or state.has("launchAt"):return
 init_mode_choice()
 lobby()

func pick_rule(key,value):
 if drawer!="modes" or mode_sending:return
 mode_pick[key]=value
 lobby()

func mode_fits(mode):
 if mode=="Heads-up":return state.users.size()<=2
 if mode=="Sit & Go":return state.users.size()<=state.cap
 return true

func mode_settings():
 var mode=mode_pick.mode
 var data={"a":"settings","mode":mode,"variant":mode_pick.variant,"first":state.first,"buy":state.buy,"locked":state.locked,"levelMs":state.rules.levelMs}
 # Changing the betting variant alone preserves custom stacks and blind levels.
 if mode!=state.rules.mode:
  data.levelMs=120000 if mode=="Turbo" else (60000 if mode=="Hyper Turbo" else 240000)
  data.buy=50000 if mode=="Deep Stack" else 20000
  if mode in ["Heads-up","Sit & Go"]: data.late=0
  if mode=="Freezeout":
   data.rebuys=0
   data.addon=false
 return data

func confirm_mode():
 if drawer!="modes" or mode_sending or state.me!=state.host or state.has("g") or state.has("launchAt"):return
 if not mode_fits(mode_pick.mode):return
 var data=mode_settings()
 if data.mode==state.rules.mode and data.variant==state.rules.get("variant","No Limit"):
  drawer=""
 else:
  mode_sending=send(data)
  if not mode_sending:
   toast("Connexion interrompue. Réessaie après la reconnexion.")
   return
 lobby()

func mode_panel():
 var x=logical.x/2-568
 var y=logical.y/2-316
 var data=mode_settings()
 finish(panel(x,y,1136,632,INK,GOLD,26),"132a48","040c18")
 txt("Choisis ton mode de jeu",x+30,y+9,810,66,38,GOLD,true).horizontal_alignment=HORIZONTAL_ALIGNMENT_LEFT
 if mode_pick.initial:
  txt("HÔTE   ·   "+code,x+846,y+12,261,60,24,MINT)
 else:
  var cancel=btn("Annuler",x+890,y+14,215,58,toggle_tab.bind(mode_pick.back),false,23)
  cancel.disabled=mode_sending
 var details={
  "Classique":"Tournoi standard","Turbo":"Blindes rapides","Hyper Turbo":"Blindes très rapides",
  "Deep Stack":"Tapis de départ augmenté","Heads-up":"Duel à deux","Bounty":"100 points par élimination",
  "Freezeout":"Sans recave ni add-on","Sit & Go":"Départ à %d joueurs prêts"%state.cap}
 txt("FORMAT DU TOURNOI",x+30,y+80,300,42,21,MINT).horizontal_alignment=HORIZONTAL_ALIGNMENT_LEFT
 txt("%s    ·    %d jetons    ·    %d min / niveau"%[details[data.mode],data.buy,data.levelMs/60000],x+330,y+80,772,42,22,IVORY).horizontal_alignment=HORIZONTAL_ALIGNMENT_RIGHT
 for j in MODES.size():
  var mode=MODES[j]
  var b=btn(mode,x+30+272*(j%4),y+134+int(j/4)*83,260,72,pick_rule.bind("mode",mode),false,25)
  enamel(b,"gold" if mode==data.mode else "slate")
  b.disabled=mode_sending or not mode_fits(mode)
 txt("VARIANTE DE HOLD’EM",x+30,y+309,850,42,21,MINT).horizontal_alignment=HORIZONTAL_ALIGNMENT_LEFT
 var j=0
 for key in VARIANTS:
  var b=btn(key,x+30+j*218,y+363,205,74,pick_rule.bind("variant",key),false,23)
  enamel(b,"azure" if key==data.variant else "slate")
  b.disabled=mode_sending
  j+=1
 txt(VARIANTS[data.variant],x+26,y+445,1084,64,24,IVORY)
 var fits=mode_fits(data.mode)
 var changed=data.mode!=state.rules.mode or data.variant!=state.rules.get("variant","No Limit")
 var hint="Tu pourras modifier ce choix avant le départ."
 if changed and state.users.any(func(u):return u.ready):hint="Chaque joueur devra confirmer à nouveau."
 if not fits:hint="Trop de joueurs pour ce format."
 txt(hint,x+30,y+524,612,78,22,DIM if fits else Color("ff947d"))
 var confirm=btn("Validation…" if mode_sending else "Valider le mode",x+662,y+516,440,92,confirm_mode,true,28)
 enamel(confirm,"gold")
 confirm.disabled=mode_sending or not fits

func format_panel():
 var x=logical.x/2-545
 var y=logical.y/2-306
 var shield=panel(0,0,logical.x,logical.y,Color("000910df"))
 shield.mouse_filter=Control.MOUSE_FILTER_STOP
 panel(x,y,1090,612,INK,GOLD)
 var o=state.rules
 var host=state.me==state.host
 if drawer=="variants":
  txt(mode_caption(),x+15,y+9,790,70,31,GOLD,true)
  btn("Retour",x+816,y+12,255,62,toggle_drawer.bind("formats"),false,23)
  var j=0
  for key in VARIANTS:
   var top=y+92+j*88
   var ink=GOLD if o.get("variant","No Limit")==key else IVORY
   txt(key,x+20,top,268,80,24,ink)
   var description=txt(VARIANTS[key],x+305,top,752,80,22,ink)
   description.horizontal_alignment=HORIZONTAL_ALIGNMENT_LEFT
   description.autowrap_mode=TextServer.AUTOWRAP_WORD_SMART
   j+=1
  txt("Seul l’hôte peut changer le mode avant le départ.",x+10,y+548,1070,40,22,DIM)
  return
 txt("Format et options",x+15,y+9,700,70,34,GOLD,true)
 btn("Retour",x+816,y+12,255,62,toggle_drawer.bind("manage" if host else ""),false,23)
 if host:
  enamel(btn("Mode de jeu   ·   "+mode_caption()+"      ›",x+18,y+90,1050,76,open_mode_choice,false,25),"azure")
 else:
  enamel(btn("Choix de l’hôte   ·   "+mode_caption()+"      ›",x+18,y+90,1050,76,toggle_drawer.bind("variants"),false,25),"azure")
 txt(VARIANTS[o.get("variant","No Limit")],x+18,y+170,1050,65,23,IVORY)
 var freeze=o.mode=="Freezeout"
 var labels=["Places par table   ·   %d"%(2 if o.mode=="Heads-up" else state.cap),"Niveaux   %d min"%(o.levelMs/60000),"Capital   %d"%state.buy,"Recaves   "+("∞" if o.rebuys<0 else str(int(o.rebuys))),"Add-on   "+("Oui" if o.addon else "Non"),"Retard   %d min"%o.late,"Feutre   "+("Libre" if o.theme<0 else FABRICS[o.theme])]
 var callbacks=[cycle_cap,next_rule.bind("levelMs",[60000,120000,240000,360000,600000]),next_rule.bind("buy",[5000,10000,20000,50000]),next_rule.bind("rebuys",[0,1,2,3,-1]),change_rule.bind("addon",not o.addon),next_rule.bind("late",[0,5,10,20]),next_rule.bind("theme",[-1,0,1,2])]
 for j in labels.size():
  var b=btn(labels[j],x+18+352*(j%3),y+250+int(j/3)*85,340,76,callbacks[j],false,22)
  b.disabled=not host or (freeze and j in [3,4]) or (j==5 and o.mode in ["Heads-up","Sit & Go"]) or (j==0 and o.mode=="Heads-up")
 var small=[10,20,30,50][int(state.first)]
 txt("Blindes %d / %d    ·    Tour %d s    ·    Réserve %d s"%[small,2*small,state.turnMs/1000,state.bankMs/1000],x+370,y+420,692,76,23,IVORY)
 txt("Recave ou add-on = un capital de départ. Crédit à la prochaine main.",x+10,y+510,1070,43,21,DIM)
 txt("100 points par élimination" if o.mode=="Bounty" else "Modifier les règles annule les accords.",x+10,y+551,1070,42,21,GOLD)

func career_panel():
 var x=logical.x/2-552
 var y=logical.y/2-300
 var shade=panel(0,0,logical.x,logical.y,Color("000910ea"))
 shade.mouse_filter=Control.MOUSE_FILTER_STOP
 panel(x,y,1104,600,INK,GOLD)
 btn("Fermer",x+880,y+16,207,67,toggle_drawer.bind(""),true,24)
 txt("Mon parcours",x+23,y+17,645,64,35,GOLD,true)
 var p=state.profile.mine
 if p:
  var n=maxi(1,int(p.played))
  var lines=["Rang %d   ·   %d points   ·   Record #%d"%[p.rank,p.score,p.best],"%d tournois   ·   %d titres   ·   %d finales"%[p.events,p.wins,p.finals],"%d mains   ·   %.1f %% gagnées"%[p.played,100.0*p.won/n],"VPIP %.1f %%    PFR %.1f %%    3-bet %.1f %%"%[100.0*p.vpip/n,100.0*p.pfr/n,100.0*p.three/maxi(1,int(p.chances))],"%d éliminations   ·   %d tapis gagnés"%[p.kos,p.allInWins],"Pot max. %d   ·   %s"%[p.big,p.comb],"Bounty   ·   %d points"%p.points]
  for j in lines.size(): txt(lines[j],x+14,y+90+j*42,632,41,23,MINT if j==0 else IVORY)
  for j in p.results.size():
   var h=15+75*float(p.results[j].score)/maxi(1,int(p.score))
   panel(x+615-29*j,y+485-h,22,h,GOLD,Color.TRANSPARENT,3)
  txt("   ♦   ".join(p.badges),x+12,y+501,1080,68,20,GOLD)
 else: txt("Termine un tournoi pour obtenir un rang.",x+16,y+163,632,80,23,DIM)
 txt("Classement général",x+670,y+97,409,57,26,GOLD)
 for j in state.profile.top.size():
  var row=state.profile.top[j]
  txt("%d.   %s   ·   %d pts"%[j+1,row.name,row.score],x+665,y+159+57*j,420,53,22,MINT if row.name=="Moi" else IVORY)

func manage():
 if state.me!=state.host: return
 var x=logical.x/2-523
 var y=logical.y/2-290
 var shield=panel(0,0,logical.x,logical.y,Color("000910c8"))
 shield.mouse_filter=Control.MOUSE_FILTER_STOP
 panel(x,y,1046,580,INK,GOLD)
 btn("Public fermé" if state.delay<0 else "Public +%d s"%state.delay,x+22,y+13,290,72,cycle_delay,false,22)
 btn("Format   ·   "+state.rules.mode,x+328,y+13,476,72,toggle_drawer.bind("formats"),true,23)
 btn("Fermer",x+823,y+13,200,72,toggle_drawer.bind("manage"),true,24)
 txt("Capital de départ",x+20,y+94,465,40,22,DIM)
 txt("Blindes initiales",x+533,y+94,476,40,22,DIM)
 for j in 3:
  var amount=[5000,10000,20000][j]
  var first=[0,1,3][j]
  btn(str(amount),x+21+j*161,y+140,152,70,configure.bind(amount,state.first,state.locked),amount==state.buy,23)
  btn(["10 / 20","20 / 40","50 / 100"][j],x+541+j*161,y+140,152,70,configure.bind(state.buy,first,state.locked),state.first==first,22)
 btn("Ouvrir les entrées" if state.locked else "Verrouiller les entrées",x+22,y+228,438,73,configure.bind(state.buy,state.first,not state.locked),state.locked,24)
 btn("Tour %d s"%(state.turnMs/1000),x+475,y+228,250,73,cycle_timer.bind(false),false,23)
 btn("Réserve %d s"%(state.bankMs/1000),x+736,y+228,280,73,cycle_timer.bind(true),false,23)
 if selected_guest!="":
  var users=state.users.filter(func(u):return u.seat==selected_guest and not u.ready)
  if users:
   txt("Retirer "+users[0].name+" du salon ?",x+30,y+323,986,78,26)
   btn("Annuler",x+125,y+427,350,85,select_guest.bind(""),false,24)
   btn("Retirer",x+565,y+427,350,85,remove_guest,true,24)
   return
 txt("Invités pas encore prêts",x+20,y+306,658,47,21,GOLD)
 var inactive=state.users.slice(1).filter(func(u):return not u.ready)
 if inactive.is_empty():
  txt("Tous les invités sont prêts",x+22,y+365,1002,64,23,DIM)
  return
 var offset=page_start(inactive.size(),x+755,y+302,9)
 for j in mini(9,inactive.size()-offset):
  var guest=inactive[offset+j]
  var status="Pas prêt" if guest.on else "Hors ligne"
  btn(guest.name+"  ·  "+status,x+22+j%3*336,y+355+int(j/3)*72,328,66,select_guest.bind(guest.seat),false,19)

func select_guest(id):
 selected_guest=id
 redraw()

func remove_guest():
 send({"a":"remove","seat":selected_guest})
 selected_guest=""

func equity_message(g):
 if not g.has("win"): return "Tapis   •   Calcul des probabilités…"
 return "Tapis   •   Pot principal   ·   Victoire % / Égalité %"

func table_extras(g,total):
 var mid=600
 var small=compact
 motion.draw_deck(self,studio_deck(),32)
 if total>0:chip(studio_pot().x-12,studio_pot().y-12,total,3)
 var label=""
 if g.phase=="play" and g.get("current"):
  label="Ma main   ·   "+g.current.name
 elif g.phase=="play" and g.ps[state.me].fold:
  label="Spectateur" if g.ps[state.me].place else "Main couchée"
 elif g.phase=="play":
  label="Préflop"
 if label and not (g.pots.size()>1 and g.ps.any(func(q):return not q.stack and q.total) and small):
  var y=382 if small else 520
  panel(mid-184,y,368,33,Color("061414e9"),Color("496e59"),14)
  txt(label,mid-185,y,370,33,21 if small else 19,MINT)
 if g.phase=="runout" and quality and not g.has("paused"):
  var strip=panel(382,211 if small else 351,436,3,GOLD,Color.TRANSPARENT,1)
  strip.create_tween().tween_property(strip,"scale:x",0,maxf(.05,(g.until-state.now)/1000.0))
 if drawer in TOURNAMENT_TABS: tournament_panel(g)

func request_pause():
 drawer=""
 if state.has("control"):
  send({"a":"pause","id":state.control.id,"seq":state.control.seq})
 else: move("pause")

func export_results():
 var rows=state.get("ranks",[])
 if not rows:
  for p in state.g.ps: rows.append({"name":p.name,"stack":p.stack,"place":p.place,"points":p.get("points",0)})
 var data=JSON.stringify(rows,"  ")
 if OS.has_feature("web"):
  JavaScriptBridge.download_buffer(data.to_utf8_buffer(),"resultats.json","application/json")
 else:
  var path="user://resultats-"+str(int(Time.get_unix_time_from_system()))+".json"
  var file=FileAccess.open(path,FileAccess.WRITE)
  if file: file.store_string(data)
  toast(ProjectSettings.globalize_path(path) if file else "Échec de l’export")

func admin_panel(x,y):
 var field=input("",x+12,y+84,484,62,120)
 field.placeholder_text="Annonce générale"
 btn("Diffuser",x+509,y+84,174,62,func():send({"a":"broadcast","text":field.text}),true)
 btn("Resynchroniser",x+689,y+84,215,62,send.bind({"a":"refresh"}))
 var scroll=put(ScrollContainer.new(),x+14,y+157,890,281)
 var rows=VBoxContainer.new()
 scroll.add_child(rows)
 for t in state.monitor:
  var left=duration(t.until-state.g.get("paused",state.now))
  history_line(rows,"Table %d   ·   Main %d   ·   %s   ·   %s"%[t.table,t.hand,t.actor,left])
  history_line(rows,"En jeu   ·   "+", ".join(t.names))
  if t.offline: history_line(rows,"Hors ligne   ·   "+", ".join(t.offline))

func tournament_panel(g):
 var x=144 if compact else 139
 var y=188 if upright else (68 if compact else 157)
 var left=20 if upright else x
 var h=114 if upright else 59
 var body_height=1110 if upright and drawer=="audio" else 397
 panel(left,y,1160 if upright else 916,body_height+h,Color("071629fc"),GOLD)
 var offset=13
 var widths=[217,139,155,148,158] if upright else [142,108,109,107,117]
 var labels=["Classement","Mains","Journal","Audio","Gestion"]
 for j in (5 if state.has("monitor") else 4):
  var key=TOURNAMENT_TABS[j]
  btn(labels[j],left+offset,y+11,widths[j],h,toggle_tab.bind(key),drawer==key,30 if upright else 19)
  offset+=widths[j]+6
 if state.me==state.host and g.phase!="end":
  btn("Reprise" if g.has("paused") else "Pause",left+(873 if upright else 630),y+11,147 if upright else 173,h,request_pause,g.has("paused"),30 if upright else 22)
 btn("×",left+(1035 if upright else 816),y+11,110 if upright else 85,h,toggle_tab.bind(""),false,46 if upright else 32)
 y+=h-59
 if drawer=="audio":
  audio_panel(x,y)
 elif drawer=="admin" and state.has("monitor"):
  admin_panel(x,y)
 elif drawer=="stats" and state.has("ranks"):
  standings(x+10,y+77)
 elif drawer=="stats":
  var order=g.ps.duplicate()
  order.sort_custom(func(a,b):
   if a.place or b.place: return (a.place if a.place else 0)<(b.place if b.place else 0)
   return a.stack+a.bet>b.stack+b.bet)
  var bounty=state.rules.mode=="Bounty"
  var rows=[["Rang","Pseudo","Tapis","Mise","Primes" if bounty else "Victoires"]]
  for j in order.size():
   var p=order[j]
   rows.append([int(p.place) if p.place else j+1,p.name,int(p.stack),int(p.bet),int(p.get("points",0)) if bounty else int(p.won)])
  for j in rows.size():
   for k in 5:
    txt(rows[j][k],x+[16,117,409,585,723][k],y+75+j*33,[93,280,166,135,174][k],33,21,GOLD if not j else (MINT if order[j-1].i==state.me else IVORY))
 elif drawer=="log":
  var p=g.ps[state.me]
  var hands=maxi(1,int(p.played))
  var rates="VPIP %.1f %%    PFR %.1f %%    3-bet %.1f %%    Tapis gagnés %d"%[100.0*p.get("vpip",0)/hands,100.0*p.get("pfr",0)/hands,100.0*p.get("three",0)/maxi(1,int(p.get("chances",0))),p.get("allInWins",0)]
  txt(rates,x+12,y+75,892,39,20,GOLD)
  var lines=g.log.slice(-9)
  for j in lines.size(): txt(lines[j],x+12,y+118+j*36,892,36,22)
 else:
  var history=g.get("history",[])
  if not history:
   txt("La première main est en cours.",x+10,y+179,896,74,26,DIM)
   return
  show_index=clampi(show_index,0,history.size()-1)
  var item=history[show_index]
  btn("‹",x+21,y+93,103,71,history_step.bind(1),false,35)
  btn("›",x+790,y+93,103,71,history_step.bind(-1),false,35)
  txt("Main %d   ·   %s"%[item.hand,item.get("rule","No Limit")],x+128,y+78,656,39,23,GOLD)
  var timeline=create_tween().bind_node(ui.get_child(0))
  var caption=txt("",x+125,y+192,660,30,18,MINT)
  var cards=[]
  for j in item.board.size():
   var face=card(item.board[j],x+281+j*73,y+117,52,false)
   face.visible=false
   cards.append(face)
  var names=item.get("names",g.ps.map(func(q):return q.name))
  var actions=item.get("actions",[])
  for action in actions:
   var line="%s   ·   %s   +%d"%[names[action.i],action.a,action.amount]
   timeline.tween_callback(replay_step.bind(cards,action.street,caption,line))
   timeline.tween_interval(.65)
  for street in [3,4,5]:
   if item.board.size()>=street and (not actions or actions[-1].street<street):
    timeline.tween_callback(replay_step.bind(cards,street,caption,""))
    timeline.tween_interval(.6)
  timeline.tween_callback(replay_step.bind(cards,item.board.size(),caption,"Résultat"))
  var list=put(ScrollContainer.new(),x+30,y+223,856,213)
  var entries=VBoxContainer.new()
  list.add_child(entries)
  for r in item.results:
   var entry=txt("%s   +%d   ·   %s"%[names[r.i],r.amount,r.name],0,0,811,44,23,IVORY,false,entries)
   entry.custom_minimum_size=Vector2(811,44)

  for pot in item.get("awards",[]):
   var payouts=pot.paid.map(func(q):return names[q.i]+" +%d"%q.amount)
   history_line(entries,("Retour " if pot.refund else "Pot ")+str(int(pot.size))+"   ·   "+", ".join(payouts))
  for j in item.get("revealed",[]).size():
   if item.revealed[j]: history_line(entries,names[j]+"   ·   "+"  ".join(item.revealed[j]))
  for action in actions:
   history_line(entries,"%s   ·   %s   ·   %s  +%d"%[{0:"Préflop",3:"Flop",4:"Turn",5:"River"}[int(action.street)],names[action.i],action.a,action.amount])

func history_line(entries,line):
 var row=txt(line,0,0,811,42,21,DIM,false,entries)
 row.custom_minimum_size=Vector2(811,42)

func replay_step(cards,count,caption,line):
 if not is_instance_valid(caption): return
 caption.text=line
 for j in mini(int(count),cards.size()):
  var face=cards[j]
  if not face.visible:
   face.visible=true
   if quality:
    face.scale.x=0
    face.create_tween().tween_property(face,"scale:x",1.0,.22)

func history_step(delta):
 show_index+=delta
 redraw()

func toggle_tab(key):
 drawer=key
 redraw()

func celebration():
 for j in (38 if quality==2 else 14):
  var gleam=txt("♦",randf_range(19,547),-52,34,43,randi_range(13,30),GOLD)
  var t=gleam.create_tween().set_parallel()
  var d=randf_range(.1,1.8)
  t.tween_property(gleam,"position:y",925,randf_range(2.2,4.2)).set_delay(d)
  t.tween_property(gleam,"rotation",randf_range(2,7),3).set_delay(d)
  t.tween_property(gleam,"modulate:a",0,2.4).set_delay(d+.3)

func paused_controls(g):
 var y=536 if compact else 760
 if state.me==state.host:
  txt("Tournoi en pause",55,y,555,110,34,GOLD,true)
  btn("Reprendre le tournoi",625,y+10,509,90,request_pause,true,28)
 else:
  txt("Tournoi en pause   •   Reprise par l’hôte",34,y,1130,110,30,GOLD,true)
