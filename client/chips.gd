extends Control
# One face per denomination. The displayed amount remains authoritative for tall piles.
const VALUES=[5000,1000,100,25,10,5,1]
const COLORS=["9852d6","ec992c","23283d","098764","dc273c","2875d7","c7cace"]
const IVORY=Color("fff3db")
const GOLD=Color("f4c572")
var amount=0
var columns=1
var detail=true

static func groups(value):
 var rest=int(value)
 var piles=[]
 for i in VALUES.size():
  if rest>=VALUES[i]:
   piles.append([i,int(rest/VALUES[i])])
   rest%=VALUES[i]
 return piles

func _draw():
 var piles=groups(amount)
 var n=mini(columns,piles.size())
 for j in n:
  var pile=piles[j]
  var ht=mini(pile[1],5 if columns>1 else 3)
  var center=Vector2(12.5+(j-(n-1)*.5)*22,14+(j%2)*2)
  stack(center,ht,pile[0])

func stack(at,ht,idx):
 var base=Color(COLORS[idx])
 var step=3.0
 draw_set_transform(at,0,Vector2(1,.72))
 draw_circle(Vector2(1,5),14,Color("0000004a"),true,-1,true)
 draw_circle(Vector2(1,4),12.8,Color("000000b0"),true,-1,true)
 for j in ht:
  var c=Vector2(0,-j*step)
  var offset=.17*j
  # The inlays wrap around the edges of the clay discs.
  draw_circle(c+Vector2(0,3.2),12.5,base.darkened(.79),true,-1,true)
  draw_arc(c+Vector2(0,1.8),11.35,0,PI,24,base.darkened(.38),2.3,true)
  for k in 4:
   var theta=k*PI/4+offset
   draw_arc(c+Vector2(0,1.8),11.45,theta,theta+.34,4,Color("bbac96"),2.2,true)
  draw_circle(c,12.5,base,true,-1,true)
 var top=Vector2(0,-(ht-1)*step)
 for k in 8:
  var theta=k*PI/4+.17*(ht-1)
  draw_arc(top,10.4,theta,theta+.34,5,IVORY,4.0,true)
 draw_arc(top,12.1,PI*1.1,PI*1.82,20,Color("ffffffa0"),.8,true)
 draw_circle(top,7.5,base.darkened(.34),true,-1,true)
 draw_arc(top,7.3,0,TAU,32,GOLD,.86,true)
 if detail:
  draw_arc(top,6.1,0,TAU,32,Color("ffffff7a"),.55,true)
  draw_arc(top,11.8,0,PI,24,Color("00000061"),.8,true)
 draw_colored_polygon(PackedVector2Array([top+Vector2(0,-4.7),top+Vector2(3.5,0),top+Vector2(0,4.7),top-Vector2(3.5,0)]),GOLD)
