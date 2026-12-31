extends Control
# Vector details are drawn in logical coordinates, including on high DPI screens.
var design="spark"
var ink=Color("f1ce85")
var clock=0.0
var progress=1.0
var animate=false

# All card backs share one unit-width mesh instead of submitting 50 polygons
# per card every time a new bet redraws the table.
static var back_pattern:ArrayMesh
static func pattern():
 if back_pattern:return back_pattern
 var points=PackedVector2Array()
 var dx=.83/8.0
 var dy=1.24/10.0
 for i in range(-3,4):
  for j in range(-4,5):
   if abs(i)+abs(j)<3:continue
   var dot=Vector2(i*dx,j*dy)
   var radius=dx*(.42 if (i+j)%2==0 else .21)
   var side=Vector2(.74*radius,0)
   var up=Vector2(0,radius)
   points.append_array(PackedVector2Array([dot-up,dot+side,dot+up,dot-up,dot+up,dot-side]))
 var arrays=[]
 arrays.resize(Mesh.ARRAY_MAX)
 arrays[Mesh.ARRAY_VERTEX]=points
 back_pattern=ArrayMesh.new()
 back_pattern.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES,arrays)
 return back_pattern

func _process(delta):
 if not animate:
  set_process(false)
  return
 clock+=delta
 queue_redraw()

func line(a,b,width=1.5):
 draw_line(a,b,ink,width,true)

func diamond(c,r):
 draw_colored_polygon(PackedVector2Array([c+Vector2(0,-r),c+Vector2(r*.74,0),c+Vector2(0,r),c+Vector2(-r*.74,0)]),ink)

func _draw():
 var c=size/2
 match design:
  "speaker","muted":
   draw_set_transform(c,0,Vector2.ONE*size.x/32.0)
   draw_colored_polygon(PackedVector2Array([Vector2(-13,-5),Vector2(-8,-5),Vector2(-1,-11),Vector2(-1,11),Vector2(-8,5),Vector2(-13,5)]),ink)
   if design=="speaker":
    for r in [7,12]:draw_arc(Vector2.ZERO,r,-.82,.82,18,ink,2.4,true)
   else:
    line(Vector2(4,-5),Vector2(14,5),2.6)
    line(Vector2(4,5),Vector2(14,-5),2.6)
  "ring":
   draw_arc(c,c.x-2,-PI/2,-PI/2+TAU*progress,72,ink,4,true)
  "motif":
   for side in [-1,1]:
    var point=c+Vector2(side*17,0)
    line(point,c+Vector2(side*c.x,0),1.0)
    diamond(point,3)
   diamond(c,8)
  "corner":
   for x in [-1,1]:
    for y in [-1,1]:
     var corner=c+Vector2(x,y)*(c-Vector2(15,15))
     var dx=Vector2(-x,0)
     var dy=Vector2(0,-y)
     for v in [dx,dy]: line(corner+v*11,corner+v*49,1.3)
     line(corner+11*dx,corner+11*dy,1.3)
     diamond(corner+10*(dx+dy),4)
  "stars":
   for i in 42:
    var r=.45+1.6*pow(sin(i*13.8),4)
    var path=Vector2(fposmod(i*193.6+7*sin(clock*.5+i),size.x),fposmod(i*79.17-clock*(2+r*4),size.y))
    var col=Color(ink,.3+.27*sin(clock+i))
    draw_circle(path,r,col,true,-1,true)
    if r>1.8: draw_circle(path,3*r,Color(col,col.a*.13),true,-1,true)
  "plus","arrow","exit","sliders","book","person","expand":
   draw_set_transform(c,0,Vector2.ONE*size.x/32.0)
   match design:
    "plus":
     draw_arc(Vector2.ZERO,12,0,TAU,40,ink,2,true)
     line(Vector2(-6,0),Vector2(6,0),2)
     line(Vector2(0,-6),Vector2(0,6),2)
    "arrow","exit":
     line(Vector2(-10,0),Vector2(9,0),2)
     for i in [-1,1]:line(Vector2(9,0),Vector2(2,7*i),2)
     if design=="exit":
      line(Vector2(13,-12),Vector2(13,12),2)
      for i in [-1,1]:line(Vector2(13,12*i),Vector2(0,12*i),2)
    "book":
     for i in [-1,1]:
      draw_polyline(PackedVector2Array([Vector2(0,-8),Vector2(13*i,-11),Vector2(13*i,9),Vector2(0,12),Vector2(0,-8)]),ink,1.9,true)
    "expand":
     for x in [-1,1]:
      for y in [-1,1]:
       line(Vector2(11*x,11*y),Vector2(11*x,4*y),2)
       line(Vector2(11*x,11*y),Vector2(4*x,11*y),2)
    "sliders":
     for i in [-1,0,1]:
      var x=5 if i==0 else -5
      line(Vector2(-13,i*9),Vector2(x-3,i*9),2)
      line(Vector2(x+3,i*9),Vector2(13,i*9),2)
      draw_arc(Vector2(x,i*9),3,0,TAU,22,ink,1.8,true)
    "person":
     draw_arc(Vector2(0,-6),6,0,TAU,32,ink,2,true)
     draw_arc(Vector2(0,14),11,PI,TAU,32,ink,2,true)
  "burst":
   var u=minf(1,clock/1.45)
   for i in 36:
    var dir=Vector2.from_angle(i*2.39996)
    var pos=c+dir*(.1+u*(1.9-u))*(.5+.45*abs(sin(i*4.63)))*c
    pos.y+=u*u*35
    ink=Color("ffe7a2") if i%2 else Color("e4a14e")
    ink.a=1-u
    diamond(pos,2.4+3.0*abs(cos(i+u*5)))
   if u>=1: queue_free()
  "backs":
   # Etched lozenges and a solid centre under the spade.
   var padding=size.x*.085
   var rect=Rect2(Vector2.ONE*padding,size-Vector2.ONE*padding*2)
   draw_rect(rect,Color("f9cd84"),false,maxf(.7,size.x*.024),true)
   draw_mesh(pattern(),null,Transform2D(Vector2(size.x,0),Vector2(0,size.x),c),ink)
   var sigil=PackedVector2Array([c-Vector2(0,size.y*.262),c+Vector2(size.x*.322,0),c+Vector2(0,size.y*.262),c-Vector2(size.x*.322,0),c-Vector2(0,size.y*.262)])
   draw_polyline(sigil,Color("edc57c"),maxf(.65,size.x*.022),true)
