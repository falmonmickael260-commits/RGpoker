extends RefCounted

# Lobby controls share the existing Godot focus, scaling and network actions.
const ICON=preload("res://salon_icon.gd")
const GOLD=Color("ffda88")
const WHITE=Color("f7faff")
const SUB=Color("aac0df")
const BLUE=Color("82d6ff")
const TEAL=Color("64efc5")
const LINE=Color("344d70")
const DEEP=Color("09182e")
var app
var state
var vertical
var height
var host

func _init(game):
 app=game
 state=app.state
 vertical=app.upright
 height=app.logical.y
 host=state.me==state.host

func icon(key,x,y,d,color=GOLD,parent=app.ui):
 var n=app.put(ICON.new(),x,y,d,d,parent)
 n.symbol=key
 n.ink=color
 return n

func text(s,x,y,w,h,sz,c=WHITE,align=HORIZONTAL_ALIGNMENT_LEFT,parent=app.ui):
 var l=app.txt(s,x,y,w,h,sz,c,false,parent)
 l.horizontal_alignment=align
 return l

func band(x,y,w,h,c):
 var rect=app.put(ColorRect.new(),x,y,w,h)
 rect.color=c
 return rect

func style(b,active=false):
 var normal=app.box(Color("113e70") if active else Color("10223bf2"),GOLD if active else LINE,15)
 normal.set_border_width_all(3 if active else 1)
 if active:
  normal.shadow_size=7
  normal.shadow_color=Color("087eff39")
 b.add_theme_stylebox_override("normal",normal)
 var hover=normal.duplicate()
 hover.bg_color=Color("194676") if active else Color("183456")
 hover.border_color=GOLD if active else BLUE
 b.add_theme_stylebox_override("hover",hover)
 b.add_theme_stylebox_override("pressed",app.box(Color("0b3767"),GOLD,15))
 b.add_theme_stylebox_override("disabled",app.box(Color("0b1428"),Color("263448"),15))
 b.add_theme_color_override("font_disabled_color",Color("8da3c3"))
 b.clip_text=true
 return b

func brand(x,y):
 icon("spade",x,y+8,45)
 var l=text("RG POKER",x+56,y,213,60,35,GOLD)
 l.add_theme_font_override("font",app.DISPLAY)

func badge(b,x,y):
 app.put(Panel.new(),x,y,28,28,b).add_theme_stylebox_override("panel",app.box(GOLD,Color.TRANSPARENT,14))
 icon("tick",x+4,y+4,20,DEEP,b)

func mode_tile(key,sub,x,y,w,h,selected):
 var b=style(app.btn(key,x,y,w,h,app.pick_rule.bind("mode",key),false,26),selected)
 b.disabled=app.mode_sending or not app.mode_fits(key)
 # Keep the actual button label for keyboard focus and the test harness.
 b.alignment=HORIZONTAL_ALIGNMENT_LEFT
 var pad=88 if vertical else 78
 for k in ["normal","hover","pressed","disabled"]:
  var box=b.get_theme_stylebox(k)
  box.content_margin_left=pad
  box.content_margin_bottom=29
  box.content_margin_right=22
 var d=61 if vertical else 54
 icon(key,14,(h-d)/2,d,GOLD,b)
 text(sub,pad,h/2+1,w-pad-5,33,21 if vertical else 19,BLUE if selected else SUB,HORIZONTAL_ALIGNMENT_LEFT,b)
 if selected:badge(b,w-34,6)
 if b.disabled:b.modulate.a=.53
 return b

func section(label,x,y,w):
 var l=text(label,x,y,w,42,22,BLUE)
 var end=l.get_theme_font("font").get_string_size(label,HORIZONTAL_ALIGNMENT_LEFT,-1,22).x+18
 band(x+end,y+21,w-end,1,LINE)

func chooser():
 var data=app.mode_settings()
 var v=vertical
 var left=26 if v else 42
 var width=app.logical.x-2*left
 var scale_y=(height-1340)/220.0 if v else 0
 var header=170 if v else 92
 brand(left,15)
 if v:
  text("Mode de jeu",left,78,width,84,55,WHITE)
 else:
  band(left+270,21,1,49,Color("6b7b93"))
  text("Mode de jeu",left+298,5,440,79,43,WHITE)
 var fx=432 if v else 780
 var fy=85 if v else 9
 for n in 2:
  var face=app.card(["Ah","As"][n],fx+n*37,fy+n*3,50,false)
  face.rotation=[-.24,.16][n]
 if app.quality:
  app.chip(fx+75,fy+47,3000).scale=Vector2.ONE*1.52
  app.chip(fx+102,fy+53,10).scale=Vector2.ONE*1.16
 if app.mode_pick.initial:
  text("SALON PRIVÉ",app.logical.x-left-207,8,207,31,18,SUB,HORIZONTAL_ALIGNMENT_RIGHT)
  text(app.code,app.logical.x-left-207,31,207,49,37,GOLD,HORIZONTAL_ALIGNMENT_RIGHT)
 else:
  var cancel=style(app.btn("Annuler",app.logical.x-left-181,12,181,64,app.toggle_tab.bind(app.mode_pick.back),false,24))
  cancel.disabled=app.mode_sending
 band(left,header,width,1,Color("536787"))
 section("FORMAT DU TOURNOI",left,header+4,width)
 var subtitles=["Jeu standard","Blindes rapides","Très rapide","Grand tapis","Duel à deux","100 pts par KO","Sans recave","À %d joueurs"%state.cap]
 var cols=2 if v else 4
 var w=(width-(cols-1)*14)/cols
 var h=114+scale_y*13 if v else 93
 var y=header+52
 for i in app.MODES.size():
  var key=app.MODES[i]
  var sub=subtitles[i] if app.mode_fits(key) else "Trop de joueurs"
  mode_tile(key,sub,left+(i%cols)*(w+14),y+int(i/cols)*(h+12),w,h,key==data.mode)
 y+=(4 if v else 2)*(h+12)
 section("VARIANTE DE HOLD’EM",left,y,width)
 y+=49
 var j=0
 var vh=88+scale_y*14 if v else 68
 for key in app.VARIANTS:
  var row=1 if v and j>1 else 0
  var n=(2 if row==0 else 3) if v else 5
  var vw=(width-(n-1)*12)/n
  var x=left+(j-2*row)*(vw+12)
  var active=key==data.variant
  var b=style(app.btn(key,x,y+row*(vh+12),vw,vh,app.pick_rule.bind("variant",key),false,24 if v else 23),active)
  b.disabled=app.mode_sending
  if active:
   b.add_theme_color_override("font_color",GOLD)
   icon("tick",5,(vh-25)/2,25,GOLD,b)
   for k in ["normal","hover","pressed"]:b.get_theme_stylebox(k).content_margin_left=22
  j+=1
 y+=2*vh+14 if v else vh
 var tip=text(app.VARIANTS[data.variant],left,y,width,100 if v else 62,25 if v else 22,WHITE,HORIZONTAL_ALIGNMENT_CENTER)
 tip.autowrap_mode=TextServer.AUTOWRAP_WORD_SMART
 var fits=app.mode_fits(data.mode)
 var changed=data.mode!=state.rules.mode or data.variant!=state.rules.get("variant","No Limit")
 var hint="Modifiable avant le départ"
 if changed and state.users.any(func(u):return u.ready):hint="Chaque joueur devra confirmer à nouveau"
 if not fits:hint="Trop de joueurs pour ce format"
 var footer=height-(224 if v else 128)
 band(0,footer,app.logical.x,height-footer,Color("061122f2"))
 band(0,footer,app.logical.x,1,LINE)
 var stack=str(int(data.buy))
 stack=stack.left(-3)+" "+stack.right(3)
 var total="%s jetons     ·     Niveaux de %d min"%[stack,data.levelMs/60000]
 var a=HORIZONTAL_ALIGNMENT_CENTER if v else HORIZONTAL_ALIGNMENT_LEFT
 text(total,left,footer+10,width if v else 645,51,28,GOLD,a)
 text(hint,left,footer+57,width if v else 645,40,22,SUB if fits else Color("ff9c8c"),a)
 var confirm=app.btn("Validation…" if app.mode_sending else "Valider le mode",left if v else 709,height-(113 if v else 109),width if v else 449,92,app.confirm_mode,true,31 if v else 28)
 app.enamel(confirm,"gold")
 app.ornament("arrow",confirm.size.x-65,26,40,40,DEEP,confirm)
 confirm.disabled=app.mode_sending or not fits

func navigation():
 var v=vertical
 var w=720 if v else 1200
 var x=24 if v else 32
 brand(x,14)
 var invite=style(app.btn("Copier",364 if v else 320,10,330 if v else 308,70,app.copy_code,false,21))
 invite.alignment=HORIZONTAL_ALIGNMENT_RIGHT
 for k in ["normal","pressed","hover"]:invite.get_theme_stylebox(k).content_margin_right=20
 text(app.code,10,0,150,70,37,GOLD,HORIZONTAL_ALIGNMENT_CENTER,invite)
 icon("copy",170,19,32,BLUE,invite)
 var by=96 if v else 10
 var bx=24 if v else 690
 var bw=212 if v else 148
 for item in [["Profil","person",app.toggle_drawer.bind("career")],["Chat","chat",app.toggle_drawer.bind("chat")],["Quitter","exit",app.home]]:
  if item[0]=="Chat" and not app.compact:continue
  var b=style(app.btn(item[0],bx,by,bw,70,item[2],false,25 if v else 22))
  b.alignment=HORIZONTAL_ALIGNMENT_LEFT
  var size=37 if v else 31
  var ix=34 if v else 14
  for k in ["normal","pressed","hover"]:b.get_theme_stylebox(k).content_margin_left=ix+size+11
  if item[1]=="chat":icon("chat",ix,(70-size)/2,size,BLUE,b)
  else:app.ornament(item[1],ix,(70-size)/2,size,size,BLUE if item[1]=="person" else SUB,b)
  bx+=bw+(18 if v else 16)
 if not app.compact:
  var screen=style(app.btn("Plein écran",1018,10,153,70,app.fullscreen,false,22))
  screen.tooltip_text="Activer ou quitter le plein écran"
 var y=186 if v else (91 if app.compact else 107)
 var button=style(app.btn("Mode de jeu" if host else "Règles du tournoi",x,y,(440 if host else 672) if v else (450 if host else 700),102 if v else 85,app.open_mode_choice if host else app.toggle_drawer.bind("formats"),false,20))
 button.alignment=HORIZONTAL_ALIGNMENT_LEFT
 for k in ["normal","hover","pressed"]:
  var bg=button.get_theme_stylebox(k)
  bg.content_margin_bottom=33
  bg.content_margin_left=84
 button.add_theme_color_override("font_color",BLUE)
 icon(state.rules.mode,13,(button.size.y-53)/2,53,GOLD,button)
 var caption=text(app.mode_caption(),84,(button.size.y-8)/2,button.size.x-123,43,24,WHITE,HORIZONTAL_ALIGNMENT_LEFT,button)
 shrink(caption)
 text("›",button.size.x-40,0,34,button.size.y,40,GOLD,HORIZONTAL_ALIGNMENT_CENTER,button)
 if host:
  var seats=2 if state.rules.mode=="Heads-up" else state.cap
  var info="Entrées fermées" if state.locked else "%d/%d  ·  %d/table"%[state.users.size(),state.capacity,seats]
  var manage=style(app.btn("Gérer",x+button.size.x+14,y,218 if v else 231,button.size.y,app.toggle_drawer.bind("manage"),false,23))
  for k in ["normal","hover","pressed"]:
   var box=manage.get_theme_stylebox(k)
   box.content_margin_bottom=30
   box.content_margin_left=36
  app.ornament("sliders",manage.size.x/2-61,manage.size.y/2-29,29,29,GOLD,manage)
  text(info,2,manage.size.y/2,manage.size.x-4,38,19,SUB,HORIZONTAL_ALIGNMENT_CENTER,manage)
 var ready=state.users.filter(func(p):return p.ready and p.on).size()
 var multiple=state.users.size()>10
 var rx=x if v else 785
 var ry=y+116 if v else y
 var rw=(390 if multiple else 672) if v else (148 if multiple else 376)
 var words="%d / %d prêts"%[ready,state.users.size()]
 if state.users.size()==1:words="En attente d’invités"
 text(words,rx,ry+1,rw,45,21 if multiple else 26,TEAL if ready==state.users.size() else WHITE,HORIZONTAL_ALIGNMENT_CENTER)
 app.panel(rx,ry+57,rw,9,Color("263b57"),Color.TRANSPARENT,5)
 if ready:app.panel(rx,ry+57,rw*ready/state.users.size(),9,TEAL,Color.TRANSPARENT,5)
 return app.page_start(state.users.size(),452 if v else 947,ry+7)

func shrink(label):
 var font=label.get_theme_font("font")
 var sz=label.get_theme_font_size("font_size")
 while sz>16 and font.get_string_size(label.text,HORIZONTAL_ALIGNMENT_LEFT,-1,sz).x>label.size.x-3:sz-=1
 label.add_theme_font_size_override("font_size",sz)
 label.text_overrun_behavior=TextServer.OVERRUN_TRIM_ELLIPSIS

func seat(i,x,y,w,h,across):
 var player=state.users[i]
 var ready=player.on and player.ready
 var owner=i==state.host
 var self_seat=i==state.me
 var status="Prêt" if ready else ("En attente" if player.on else "Hors ligne")
 var c=TEAL if ready else (GOLD if player.on else Color("ff9696"))
 var d=minf(h-24,109) if across else minf(h-69,160)
 var px=x+15+d*.5 if across else x+w*.5
 var py=y+h*.5 if across else y+d*.5
 var top=0 if across else d*.36
 var bg=Color("113563f5") if self_seat else Color("0d203ae5")
 app.panel(x,y+top,w,h-top,bg,Color("549df5") if self_seat else Color("324c6a"),19)
 var portrait=app.medallion(player.skin,px,py,d,GOLD if owner else (TEAL if ready else SUB))
 portrait.pivot_offset=portrait.size*.5
 portrait.scale.x=app.ui.scale.y/app.ui.scale.x
 if not player.on:portrait.modulate=Color(.62,.67,.78)
 if owner or ready:
  var dim=38 if across or d>110 else 32
  var corner=Vector2(px+d*portrait.scale.x*.33,py+d*.32)-Vector2.ONE*dim*.5
  app.panel(corner.x,corner.y,dim,dim,GOLD if owner else TEAL,DEEP,dim*.5)
  icon("crown" if owner else "tick",corner.x+4,corner.y+4,dim-8,DEEP)
 var tx=x+d+29 if across else x+6
 var ty=py-39 if across else py+d*.5
 var tw=w-(d+39 if across else 12)
 var align=HORIZONTAL_ALIGNMENT_LEFT if across else HORIZONTAL_ALIGNMENT_CENTER
 var title=text(player.name,tx,ty,tw,43 if across else 34,27 if across else 23,WHITE,align)
 shrink(title)
 text(status,tx,ty+(44 if across else 31),tw,32,22 if across else 19,c,align)

func waiting_room():
 var first=navigation()
 var count=mini(10,state.users.size()-first)
 var footer=height-(212 if vertical else (129 if app.compact else 148))
 if vertical:
  var cols=2 if count>5 else 1
  var w=328 if cols==2 else 672
  var rows=ceili(float(count)/cols)
  var row_height=minf(178,(footer-412)/rows)
  var start=394+maxf(0,(footer-406-row_height*rows)*.34)
  for i in count:
   seat(first+i,24+(i%cols)*344,start+int(i/cols)*row_height,w,row_height-13,true)
 else:
  var columns=ceili(count*.5) if count>5 else count
  var rows=2 if count>5 else 1
  var top=185 if app.compact else 223
  var step=minf(246,1150./columns)
  var rh=minf(249,(footer-top)/rows)
  var start=top+(footer-top-rh*rows)/2
  for i in count:
   var row=int(i/columns)
   var n=mini(columns,count-row*columns)
   var x=600+step*(i%columns-n*.5)
   seat(first+i,x+7,start+row*rh,step-14,rh-10,false)
 var w=720 if vertical else 1200
 band(0,footer,w,height-footer,Color("051020ed"))
 band(0,footer,w,1,LINE)
 var y=footer+(15 if vertical else (19 if app.compact else 28))
 var width=672 if vertical else 552
 var h=86 if vertical else 92
 var me_ready=state.users[state.me].ready
 var b=app.btn("Annuler mon accord" if me_ready else "Je suis prêt",24 if vertical else 36,y,width,h,app.send.bind({"a":"ready"}),true,29)
 app.enamel(b,"slate" if me_ready else "azure")
 if not me_ready:icon("tick",width*.5-143,(h-40)/2,40,WHITE,b)
 var x=24 if vertical else 612
 if vertical:y+=99
 if state.rules.mode=="Sit & Go":
  text("Départ à %d joueurs prêts"%state.capacity,x,y,width,h,26,GOLD,HORIZONTAL_ALIGNMENT_CENTER)
 elif host:
  var ready=state.users.size()>=2 and state.users.all(func(person):return person.ready and person.on)
  var start=app.btn("Lancer le tournoi",x,y,width,h,app.send.bind({"a":"start"}),ready,29)
  app.enamel(start,"gold")
  start.disabled=not ready
  start.add_theme_stylebox_override("disabled",app.box(Color("11213a"),LINE,19))
  start.add_theme_color_override("font_disabled_color",Color("9fb6d3"))
  if ready:app.ornament("arrow",width-67,(h-42)/2,42,42,DEEP,start)
 else:
  text("L’hôte lance le tournoi",x,y,width,h,26,SUB,HORIZONTAL_ALIGNMENT_CENTER)

# Secondary views use a full page on a vertical phone. The existing landscape
# dialogs remain available for desktop and tablet layouts.
func title(label,back,close="Retour"):
 text(label,24,19,470,82,36,GOLD)
 style(app.btn(close,514,19,182,82,app.toggle_drawer.bind(back),false,26))
 band(24,122,672,2,LINE)

func manage():
 if not host:return
 title("Gérer le salon","","Fermer")
 var audience="Public fermé" if state.delay<0 else "Public +%d s"%state.delay
 style(app.btn(audience,24,151,257,90,app.cycle_delay,false,24))
 app.enamel(app.btn("Format   ·   "+state.rules.mode,295,151,401,90,app.toggle_drawer.bind("formats"),false,25),"azure")
 section("CAPITAL DE DÉPART",24,269,672)
 section("BLINDES INITIALES",24,446,672)
 for j in 3:
  var amount=[5000,10000,20000][j]
  var first=[0,1,3][j]
  var x=24+j*229
  style(app.btn(str(amount),x,325,213,94,app.configure.bind(amount,state.first,state.locked),false,28),state.buy==amount)
  style(app.btn(["10 / 20","20 / 40","50 / 100"][j],x,500,213,94,app.configure.bind(state.buy,first,state.locked),false,28),state.first==first)
 style(app.btn("Tour %d s"%(state.turnMs/1000),24,628,328,91,app.cycle_timer.bind(false),false,26))
 style(app.btn("Réserve %d s"%(state.bankMs/1000),368,628,328,91,app.cycle_timer.bind(true),false,26))
 var lock="Ouvrir les entrées" if state.locked else "Verrouiller les entrées"
 style(app.btn(lock,24,739,672,89,app.configure.bind(state.buy,state.first,not state.locked),false,26),state.locked)
 var guests=state.users.slice(1).filter(func(u):return not u.ready)
 var selected=guests.filter(func(u):return u.seat==app.selected_guest)
 if selected:
  text("Retirer "+selected[0].name+" du salon ?",24,912,672,80,27,WHITE,HORIZONTAL_ALIGNMENT_CENTER)
  style(app.btn("Annuler",24,1030,328,96,app.select_guest.bind(""),false,28))
  app.enamel(app.btn("Retirer",368,1030,328,96,app.remove_guest,false,28),"ruby")
  return
 text("Invités en attente",24,865,406,62,27,GOLD)
 if guests.is_empty():
  text("Aucun invité en attente",24,965,672,80,24,SUB,HORIZONTAL_ALIGNMENT_CENTER)
  return
 var offset=app.page_start(guests.size(),452,866,6)
 for i in mini(6,guests.size()-offset):
  var g=guests[offset+i]
  style(app.btn(g.name+("\nPas prêt" if g.on else "\nHors ligne"),24+i%2*344,949+int(i/2)*114,328,100,app.select_guest.bind(g.seat),false,23))

func formats():
 var variant=state.rules.get("variant","No Limit")
 if app.drawer=="variants":
  title("Variantes","formats")
  var y=160
  for key in app.VARIANTS:
   text(key,24,y,672,70,33,GOLD if key==variant else WHITE)
   text(app.VARIANTS[key],24,y+67,672,115,26,SUB).autowrap_mode=TextServer.AUTOWRAP_WORD_SMART
   y+=206
  text("Seul l’hôte peut changer le mode.",24,1220,672,74,25,GOLD,HORIZONTAL_ALIGNMENT_CENTER)
  return
 title("Format et options","manage" if host else "")
 var label="Mode de jeu" if host else "Choix de l’hôte"
 var action=app.open_mode_choice if host else app.toggle_drawer.bind("variants")
 app.enamel(app.btn(label+"\n"+app.mode_caption()+"   ›",24,155,672,132,action,false,28),"azure")
 var tip=text(app.VARIANTS[variant],24,303,672,130,26,WHITE,HORIZONTAL_ALIGNMENT_CENTER)
 tip.autowrap_mode=TextServer.AUTOWRAP_WORD_SMART
 app.rule_controls(0,477)

func chat():
 if app.drawer=="chat_filters":
  title("Messages visibles","chat")
  var offset=app.page_start(state.users.size(),238,163)
  for j in mini(10,state.users.size()-offset):
   var i=offset+j
   var label=("Afficher " if i in app.muted else "Masquer ")+state.users[i].name
   style(app.btn(label,24,245+j*103,672,88,app.toggle_mute.bind(i),false,24))
  return
 title("Conversation","","Fermer")
 var scroll=app.put(ScrollContainer.new(),24,144,672,height-411)
 var list=VBoxContainer.new()
 scroll.add_child(list)
 for m in state.chat:
  if int(m.i) in app.muted:continue
  var who="" if m.i<0 else state.users[m.i].name+"   "
  var row=Label.new()
  row.custom_minimum_size=Vector2(638,59)
  row.autowrap_mode=TextServer.AUTOWRAP_WORD_SMART
  row.add_theme_font_override("font",app.BODY)
  row.add_theme_font_size_override("font_size",26)
  row.add_theme_color_override("font_color",SUB if m.i<0 else WHITE)
  row.text=who+m.text
  list.add_child(row)
 scroll.set_deferred("scroll_vertical",100000)
 app.chat_entry=app.input(app.draft,24,height-235,479,94,160)
 app.chat_entry.placeholder_text="Message"
 app.chat_entry.text_submitted.connect(app.post)
 app.enamel(app.btn("Envoyer",517,height-235,179,94,app.submit_chat,true,25),"gold")
 for j in 3:
  var emoji=["♥","☺","★"][j]
  style(app.btn(emoji,24+j*133,height-119,120,90,app.send.bind({"a":"reaction","symbol":emoji}),false,34))
 style(app.btn("Masquer…",425,height-119,271,90,app.toggle_drawer.bind("chat_filters"),false,24))
