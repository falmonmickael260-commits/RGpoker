extends Control
# Perspective stacks. Each visible tier represents a band of chip amounts.
var amount=0
var tint=Color("ad2430")

func _draw():
 var ht=clampi(1+int(log(maxi(1,amount)/10.0)/log(3.0)),1,8)
 var c=Vector2(12,13)
 draw_set_transform(c,0,Vector2(1,.62))
 draw_circle(Vector2(1,5),14,Color("00000080"),true,-1,true)
 for j in ht:
  var center=Vector2(0,-j*4)
  draw_circle(center+Vector2(0,3),13,tint.darkened(.56),true,-1,true)
  draw_circle(center,13,tint,true,-1,true)
  for k in 6:
   draw_arc(center,11,k*PI/3+.12,k*PI/3+.57,6,Color("fff0d3"),3,true)
  draw_arc(center,8,0,TAU,32,Color("ffcc83"),1,true)
  draw_colored_polygon(PackedVector2Array([center+Vector2(0,-6),center+Vector2(4,0),center+Vector2(0,6),center-Vector2(4,0)]),Color("ffdea3"))
