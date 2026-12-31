extends Control
# A 64-unit drawing surface for the tournament pictograms.
var symbol=""
var ink=Color("f9d690")
const WHITE=Color("fffbec")
const NAVY=Color("0a1937")
const GOLD=Color("ffd074")

func path(points,c,w=3.0):
 var line=PackedVector2Array()
 for i in range(0,points.size(),2):line.append(Vector2(points[i],points[i+1]))
 draw_polyline(line,c,w,true)

func shape(points,c):
 var v=PackedVector2Array()
 for i in range(0,points.size(),2):v.append(Vector2(points[i],points[i+1]))
 draw_colored_polygon(v,c)

func dot(x,y,r,c):
 draw_circle(Vector2(x,y),r,c,true,-1,true)

func ring(x,y,r,c,w=2.5):
 draw_arc(Vector2(x,y),r,0,TAU,48,c,w,true)

func bolt(x,y,s,c):
 draw_set_transform(Vector2(x,y)*size.x/64.,0,Vector2.ONE*size.x*s/64.)
 shape([0,2,21,2,5,25,23,25,-9,62,-2,34,-18,34],c.darkened(.24))
 shape([0,1,20,1,-1,31,-18,31],c.lightened(.18))
 shape([-1,31,22,25,-9,60],c)
 path([-16,30,1,2,18,2],WHITE,1.8)

func _draw():
 draw_set_transform(Vector2.ZERO,0,Vector2.ONE*size.x/64.)
 match symbol:
  "Classique":
   for x in [15,49]:
    ring(x,20,11,Color("d99542"),5)
    ring(x,19,11,Color("ffe3a0"),2)
   shape([29,31,35,31,36,45,46,52,18,52,28,45],GOLD)
   shape([13,9,51,9,49,26,44,35,32,41,20,35,15,26],Color("df8e29"))
   shape([14,9,42,9,39,30,32,39,20,34,15,25],GOLD)
   shape([16,10,23,10,25,32,19,28],WHITE)
   path([10,8,54,8],Color("fff0c1"),5)
   path([18,53,46,53],Color("da882c"),5)
   path([14,58,50,58],GOLD,5)
   dot(33,22,5,NAVY)
   shape([27,29,33,19,39,29],NAVY)
  "Turbo":
   path([5,17,22,17],GOLD,3)
   path([0,26,16,26],Color("f59034"),3)
   path([3,42,17,42],GOLD,3)
   bolt(35,0,1,Color("ffae28"))
  "Hyper Turbo":
   bolt(20,6,.83,Color("9d79fe"))
   bolt(41,1,.95,Color("e1acff"))
  "Deep Stack":
   for k in 2:
    var cx=21+24*k
    var c=Color("32aff6") if k==0 else GOLD
    for j in range(5 if k==0 else 3):
     var cy=48+4*k-9*j
     draw_set_transform(Vector2(cx,cy)*size.x/64.,0,Vector2(1,.5)*size.x/64.)
     dot(0,7,18,NAVY)
     dot(0,5,17,c.darkened(.36))
     dot(0,0,17,c)
     for q in 7:draw_arc(Vector2.ZERO,14,q*TAU/7,q*TAU/7+.36,6,WHITE,6,true)
     dot(0,0,10,NAVY)
     ring(0,0,8,c,2)
  "Heads-up":
   for k in [-1,1]:
    draw_set_transform(Vector2(32+11*k,32)*size.x/64.,k*.24,Vector2.ONE*size.x/64.)
    draw_rect(Rect2(-15,-21,30,44),NAVY)
    draw_rect(Rect2(-14,-20,28,41),WHITE)
    var c=Color("ef4154") if k==1 else NAVY
    dot(-9,-15,2,c)
    dot(9,15,2,c)
    draw_set_transform(Vector2(32+11*k,32)*size.x/64.,k*.24,Vector2(1,-k)*size.x/64.)
    dot(-4,3,5,c)
    dot(4,3,5,c)
    shape([-8,0,0,-10,8,0],c)
    if k==-1:shape([-4,10,0,0,4,10],c)
  "Bounty":
   dot(32,32,25,Color("ae253e"))
   ring(32,32,24,Color("ff6571"),4)
   ring(32,32,15,WHITE,5)
   dot(32,32,6,GOLD)
   for i in 4:
    var d=Vector2.from_angle(i*PI/2)
    draw_line(Vector2(32,32)+d*20,Vector2(32,32)+d*32,GOLD,4,true)
  "Freezeout":
   for i in 6:
    draw_set_transform(size*.5,i*PI/3,Vector2.ONE*size.x/64.)
    path([0,0,0,-30],Color("83dfff"),4)
    path([-9,-21,0,-14,9,-21],Color("c4f6ff"),3)
   dot(0,0,6,WHITE)
  "Sit & Go":
   ring(32,36,23,Color("40dfbd"),5)
   path([24,4,40,4],WHITE,5)
   path([32,4,32,12],WHITE,4)
   path([49,16,54,11],GOLD,5)
   shape([26,23,26,48,45,35],Color("80ffdc"))
  "tick":path([12,32,26,46,53,17],ink,7)
  "crown":
   shape([6,14,20,26,32,8,44,26,58,14,52,45,12,45],ink)
   path([12,52,52,52],ink,5)
  "copy":
   path([16,45,8,45,8,7,41,7,41,14],ink,4)
   draw_rect(Rect2(22,20,33,38),ink,false,4,true)
  "chat":
   path([6,8,58,8,58,45,28,45,13,57,13,45,6,45,6,8],ink,4)
   for x in [20,32,44]:dot(x,27,3,ink)
  "spade":
   dot(21,34,14,ink)
   dot(43,34,14,ink)
   shape([8,29,32,3,56,29,32,40],ink)
   shape([19,59,27,51,32,30,37,51,45,59],ink)
