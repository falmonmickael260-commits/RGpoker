extends Control
# Layout around the local player. The slot determines both the seat and the bet position.
const SEATS=[[600,409,450,333],[235,406,290,344],[132,282,306,279],[132,147,306,151],[300,51,352,117],[600,51,600,112],[900,51,848,117],[1068,147,894,151],[1068,282,894,279],[965,406,910,344]]
const ORDER=[[],[],[0,5],[0,4,6],[0,2,5,8],[0,2,4,6,8],[0,1,3,5,7,9],[0,1,3,4,6,7,9],[0,1,2,3,5,7,8,9],[0,1,2,3,4,6,7,8,9],[0,1,2,3,4,5,6,7,8,9]]
const GOLD=Color("f7ce77")
const LIGHT=Color("fff9ed")
const TEAL=Color("68efbc")
const BLACK=Color("061211")
const ACTIONS={"Check":"Parole","Fold":"Couché","Call":"Suivi","Raise":"Relance","Bet":"Mise","Tapis":"TAPIS"}
var app
var game
var lit=[]
var compact=false
var origin:Vector2
var reveal=false
var total=0

func number(raw):
 var n=str(int(raw))
 var k=n.length()-3
 while k>0:
  n=n.insert(k," ")
  k-=3
 return n

func text(s,x,y,w,h,sz,col=LIGHT,bold=false):
 var l=app.txt(s,x,y,w,h,sz,col)
 if bold:l.add_theme_font_override("font",app.INDEX)
 return l

func plate(x,y,w,h,bg,border,r,glow=false):
 var p=app.panel(x,y,w,h,bg,border,r)
 var style=p.get_theme_stylebox("panel")
 if app.quality:
  style.shadow_color=Color(border,.45) if glow else Color("000000a6")
  style.shadow_offset=Vector2(0,0 if glow else 4)
  style.shadow_size=13 if glow else 5
 if glow:style.set_border_width_all(2)
 return p

func render(client,g,show):
 app=client
 game=g
 compact=app.compact
 reveal=show
 origin=Vector2(600,size.y*.32)
 var felt=app.state.rules.theme
 if felt<0:felt=app.theme_id
 $Cloth.material.set_shader_parameter("tint",[Color("00915e"),Color("297cca"),Color("be3557")][felt])
 $Cloth.material.set_shader_parameter("moving",app.quality==2)
 for result in g.result:lit.append_array(result.cards)
 for player in g.ps:total+=player.total
 draw_board()
 for j in g.ps.size():
  var i=(int(app.state.me)+j)%g.ps.size()
  draw_seat(g.ps[i],ORDER[g.ps.size()][j],j==0)
 app.old_board=g.board.size()
 return total

func draw_board():
 var g=game
 var w=91 if compact else 105
 var spacing=w+7
 var row_y=size.y*.38
 var pot_y=row_y-44 if compact else row_y-60
 var title="Pot   "+number(total)
 if g.result:
  title=g.result[0].name
 elif g.phase=="runout":
  title="TAPIS    •    "+number(total)
 var summits=["Quinte flush royale","Quinte flush","Carré","Full"]
 var special=g.result and title in summits
 var badge=plate(454,pot_y,292,38,Color("041815ed"),GOLD if special else Color("739679"),19,special)
 text(title,457,pot_y,286,38,23,GOLD if special else LIGHT,true)
 if special and reveal and app.quality:
  app.ornament("burst",365,pot_y-76,470,180)
 if total:
  for j in mini(3,1+int(total/500)):
   var coin=app.chip(418-22*j,pot_y+7,total/(j+1))
   coin.scale=Vector2.ONE*1.14
 var combo="Préflop"
 if g.pots.size()>1 and g.ps.any(func(q):return not q.stack and q.total):
  combo=" + ".join(g.pots.map(func(v):return str(int(v))))
 elif g.phase=="runout": combo="Victoire / Égalité  %"
 elif g.phase=="play" and g.get("current"):combo=g.current.name
 elif g.phase=="play" and g.ps[app.state.me].fold:combo="Spectateur" if g.ps[app.state.me].place else "Main couchée"
 elif g.result:combo="   ·   ".join(g.result.map(func(r):return g.ps[r.i].name+" +"+number(r.amount)))
 if g.phase=="runout" and app.quality and not g.has("paused"):
  var bar=app.panel(479,pot_y+37,242,3,GOLD,Color.TRANSPARENT,2)
  bar.create_tween().tween_property(bar,"scale:x",0,maxf(.05,(g.until-app.state.now)/1000.0))
 if g.board.is_empty():
  text("RG  POKER",360,row_y+20,480,66,47,Color("e1f3cf54")).add_theme_font_override("font",app.DISPLAY)
  app.ornament("motif",494,row_y+87,212,16,Color("ecda9f52"))
 for j in 5:
  var x=600+(j-2)*spacing-w*.5
  if j<g.board.size():
   var won=g.board[j] in lit
   var face=app.card(g.board[j],x,row_y-(6 if won else 0),w,won,(j-app.old_board)*.13 if j>=app.old_board else -1,origin)
   if g.result and lit and not won:face.modulate=Color(.74,.82,.78)
  elif g.board:
   app.panel(x,row_y,w,w*1.41,Color("00181260"),Color("d8e6ba58"),9)
 var self_bet=g.ps[app.state.me].bet>0
 var width=288 if self_bet else 486
 var left=524 if self_bet else 357
 var cap=text(combo,left,size.y*333/468-18,width,36,19,LIGHT)
 cap.add_theme_color_override("font_shadow_color",Color("001914"))
 cap.add_theme_constant_override("shadow_offset_y",2)
 if not compact:
  text("RG   POKER     /     TEXAS  HOLD’EM",370,size.y*.55+57,460,27,15,Color("ead7a0ad"))
 if g.phase=="runout" and app.quality and not g.has("paused"):
  badge.modulate.a=.78
  badge.create_tween().tween_property(badge,"modulate:a",1,.3)

func draw_seat(p,slot,mine):
 var g=game
 var pos=SEATS[slot]
 var x=pos[0]-(78 if mine else 0)
 var y=size.y*pos[1]/468.0
 var bet=Vector2(pos[2],size.y*pos[3]/468)
 var active=g.turn==p.i and not g.has("paused")
 var winner=g.result.any(func(r):return r.i==p.i)
 var on=app.state.users[p.i].on
 var allin=p.status=="Tapis" and not g.result and not p.fold
 var prev=app.previous[p.i] if app.previous and p.i<app.previous.size() else {}
 var edge=GOLD if winner else (TEAL if active else (Color("ff715d") if allin else Color("51665f")))
 var fill=Color("123229") if active else (Color("342716") if winner else Color("081514fa"))
 var bg=plate(x-115,y-42,230,84,fill,edge,23,active or winner or allin)
 if active and app.quality:
  var style=bg.get_theme_stylebox("panel")
  var pulse=bg.create_tween().set_loops()
  pulse.tween_property(style,"shadow_size",20,.72).set_trans(Tween.TRANS_SINE)
  pulse.tween_property(style,"shadow_size",9,.72).set_trans(Tween.TRANS_SINE)
 var face=app.actor(p.skin,x-72,y-48,70)
 if p.fold or not on:face.modulate=Color("918e86")
 if p.place>1 and prev and not prev.place and app.quality:
  face.create_tween().tween_property(face,"modulate",Color("757775"),.95).from(Color.WHITE)
 if winner and reveal and app.quality:app.ornament("burst",x-151,y-90,302,175)
 if allin and prev and prev.status!="Tapis" and app.quality:
  var flash=app.panel(x-115,y-42,230,84,Color("ff642d98"),Color.TRANSPARENT,23)
  flash.create_tween().tween_property(flash,"modulate:a",0,.65)
 var label=p.name
 var nickname=text(label,x-37,y-40,142,26,18 if label.length()<12 else 15,edge if active or winner else LIGHT)
 nickname.tooltip_text=label
 text(number(p.stack),x-37,y-17,142,29,23 if p.stack<1000000 else 19,GOLD if winner else LIGHT,true)
 var status=ACTIONS.get(p.status,p.status)
 if not on:status="Hors ligne"
 if g.has("win") and not p.fold:status="%.1f / %.1f"%[g.win[str(int(p.i))],g.tie[str(int(p.i))]]
 if p.place>1:status="%de · Éliminé"%p.place
 if p.get("returning",false):status="Recave"
 if winner:
  var amount=0
  for r in g.result:
   if r.i==p.i:amount+=r.amount
  status="+"+number(amount)
 if active:
  app.timer_fill=app.panel(x-88,y+38,176,5,TEAL,Color.TRANSPARENT,2)
  app.action_time=text("",x-39,y+11,66,26,18,TEAL,true)
  text("À jouer" if on else "Absent",x+27,y+11,81,26,17,TEAL)
 else:
  text(status,x-39,y+10,146,27,17,edge if winner or allin else Color("bbcdc4"),winner or allin)
 if p.initial and (not p.fold or mine):
  var cw=(76 if compact else 86) if mine else (39 if p.cards else 26)
  for j in 2:
   var c=p.cards[j] if p.cards else ""
   var left=x+121+j*(cw+5) if mine else x-112+j*40
   var top=y-cw*.705 if mine else y+42-cw*1.41
   if not c and not mine:left=x-108+j*21
   var delay=(p.i+j*g.ps.size())*.037 if app.fresh else (.075*j if reveal and c and not mine else -1)
   var card=app.card(c,left,top,cw,c in lit,delay,origin)
   if not mine and not c:card.rotation_degrees=-8 if j==0 else 7
   if p.fold:card.modulate=Color("858880")
 elif prev and not prev.fold and app.quality:
  var folded=app.card("",x-86,y,30,false)
  var muck=folded.create_tween().set_parallel()
  muck.tween_property(folded,"position",origin,.36)
  muck.tween_property(folded,"modulate:a",0,.36)
  muck.chain().tween_callback(folded.queue_free)
 if g.d==p.i or g.sbSeat==p.i or g.bbSeat==p.i:
  var role="D" if g.d==p.i else ("PB" if g.sbSeat==p.i else "GB")
  var color=GOLD if role=="D" else (Color("a8dcff") if role=="PB" else Color("f89977"))
  var dx=x-114
  plate(dx-3,y-42,31,31,color,LIGHT,16)
  text(role,dx-3,y-42,31,31,15,BLACK,true)
 if p.bet:
  plate(bet.x-55,bet.y-15,110,30,Color("061511ed"),Color("476855"),15)
  text(number(p.bet),bet.x-23,bet.y-15,74,30,17 if p.bet<100000 else 15,LIGHT,true)
  var chips=app.chip(bet.x-53,bet.y-11,p.bet)
  if app.fresh or prev and p.bet!=prev.bet:app.fly(chips,Vector2(x,y))
 elif prev and prev.bet and app.quality:
  var chips=app.chip(origin.x-15,origin.y,prev.bet)
  app.fly(chips,bet)
  chips.create_tween().tween_property(chips,"modulate:a",0,.16).set_delay(.3)
 if winner and reveal and app.quality:
  for j in 3:
   var payout=app.chip(x-80+j*20,y-12,500)
   app.fly(payout,origin-Vector2(40,0),.24+.09*j)
   payout.create_tween().tween_property(payout,"modulate:a",0,.3).set_delay(.9)
