extends RefCounted
# Static port / skyline silhouette kit. Built off-line and stored in the same
# spatial batches as cover. All supports are outside the playable perimeter.
const STEEL="344756"
const LIT="a3d9e2"
const SUN="ffb445"
const PAINT="c24636"
static func truss(f,a,b,wide,c):
 var dir=(b-a).normalized()
 var up=Vector3.UP
 if absf(dir.y)>.97:up=Vector3.RIGHT
 var cross=up.cross(dir).normalized()*.32
 for side in [-1.,1.]:f.girder(a+cross*side,b+cross*side,wide,c)
 var n=ceili(a.distance_to(b)/1.1)
 for i in n:
  var side=1 if i%2 else -1
  f.girder(a.lerp(b,float(i)/n)+cross*side,a.lerp(b,float(i+1)/n)-cross*side,wide*.51,c)
static func ring(f,center,r,tilt,c,trim,n=24):
 var a=center+Vector3.RIGHT*r
 for i in n:
  var angle=TAU*(i+1)/n
  var b=center+Vector3(cos(angle),sin(angle)*cos(tilt),sin(angle)*sin(tilt))*r
  f.girder(a,b,.48 if i%3 else .73,c if i%4 else trim)
  var da=a.lerp(center,.11)
  f.girder(da,b.lerp(center,.11),.111,trim)
  if i%3==0:f.girder(a,da,.26,STEEL)
  a=b
# Baked sites retain their original skyline. Place the functional gantry
# relative to the moving hook so the cable always meets the trolley.
static func gantry(v,node,i):
 node.name="Gantry"+str(i+1)
 var gold=v.enamel("f2a43b")
 var blue=v.enamel("233954")
 var red=v.enamel("b74e32")
 v.block(node,Vector3(0,5.34,0),Vector3(10.,.15,.21),blue)
 v.block(node,Vector3(0,5.92,0),Vector3(10.,.13,.24),gold)
 for n in 14:
  var beam=v.block(node,Vector3((n-6.5)*.71,5.63,0),Vector3(.95,.084,.13),gold)
  beam.rotation.z=.69 if n%2 else -.69
 for d in [-1,1]:
  v.block(node,Vector3(d*4.83,2.96,0),Vector3(.2,5.92,.3),blue)
  v.block(node,Vector3(d*4.83,.27,0),Vector3(.58,.54,1.9),gold)
  var brace=v.block(node,Vector3(d*4.25,4.79,0),Vector3(.17,1.63,.24),gold)
  brace.rotation.z=d*.78
  v.block(node,Vector3(.47*d,4.07,0),Vector3(.047,2.42,.047),blue)
 v.block(node,Vector3(0,5.2,0),Vector3(1.45,.48,.87),gold)
 v.block(node,Vector3(0,3.03,0),Vector3(1.5,.23,.5),gold)
 for n in 6:
  var bend=n*.63
  var claw=v.block(node,Vector3(sin(bend)*.235,2.82+cos(bend)*.24,.36),Vector3(.136,.21,.14),gold)
  claw.rotation.z=-bend+.5*PI
 v.block(node,Vector3(0,2.,0),Vector3(2.42,.96,1.28),red)
 for n in 8:v.block(node,Vector3(.31*n-1.08,2.,.65),Vector3(.085,.87,.08),blue)
 for d in [-1.,1.]:
  v.block(node,Vector3(0,2.+.49*d,0),Vector3(2.55,.08,1.36),blue)
  v.block(node,Vector3(0,.105,d*.71),Vector3(2.56,.04,.052),gold)
  v.block(node,Vector3(1.27*d,.105,0),Vector3(.052,.04,1.46),gold)
 preload("res://scripts/batch.gd").merge(node)

static func assemble(f):
 var wall=-f.bounds.y-2.8
 var north=Vector3(0,0,wall)
 var id=f.route
 for dir in [-1,1]:
  var edge=Vector3((f.bounds.x+2.4)*dir,0,0)
  var p=north+Vector3.RIGHT*dir*13.
  match id:
   7:
    # Container cranes with lattice boom, cable, counterweight and trolley.
    for v in [p,edge+Vector3.BACK*9.]:
     var top=v+Vector3.UP*(11.2 if v==p else 8.5)
     var span=Vector3.LEFT*dir
     for d in [-1,1]:
      truss(f,v+span*d*2.,top+span*d*.93,.23,SUN)
     truss(f,top-span*4.,top+span*10.,.29,SUN)
     f.box(top-span*3.41,Vector3(2.6,1.7,1.72),STEEL)
     f.box(top+span*1.6-Vector3.UP*.52,Vector3(2.11,1.51,1.91),"e6e5d9")
     f.box(top+span*1.6-Vector3.UP*.5,Vector3(2.24,.66,1.99),"295261")
     f.girder(top+Vector3.UP*3.4,top+span*8.8,.084,STEEL)
     f.girder(top+Vector3.UP*3.4,top-span*3.8,.084,STEEL)
     for x in [5.35,6.65]:f.cylinder(top+span*x-Vector3.UP*1.7,.048,3.4,STEEL)
     f.box(top+span*6.-Vector3.UP*3.42,Vector3(2.4,.28,1.1),PAINT)
   8:
    # Wind farms on both escarpments.
    for k in 4:
     var m=p+Vector3(dir*5.*k,0,-k*1.7)
     var ht=7.+(k+1)%3*2.2
     f.cylinder(m+Vector3.UP*ht*.5,.39,ht,"d9d8bb").mesh.top_radius=.24
     var hub=m+Vector3(0,ht,.67)
     f.box(hub,Vector3(.89,.78,1.94),SUN)
     for j in 3:
      var t=TAU*j/3.+k*.47
      var tip=Vector3(cos(t),sin(t),0)
      f.girder(hub+Vector3.BACK*.91,hub+Vector3.BACK*.91+tip*3.4,.24,"f0e0c7")
      f.girder(hub+Vector3.BACK*.91+tip*3.4,hub+Vector3.BACK*.91+tip*4.32,.17,PAINT)
   9:
    var dock=edge
    for k in 4:
     var q=dock+Vector3.FORWARD*(k*3.-4.)
     f.box(q+Vector3.UP*.95,Vector3(6.,.45,2.88),"90693e")
     for a in [-2,2]:f.cylinder(q+Vector3(a,1.44,0),.32,2.9,STEEL)
    f.tower(p,"dcb161")
    for k in 9:f.pine(p.x+dir*(k*1.86),p.z-3.-sin(k*2.8),1.06+.45*absf(cos(k*4.2)))
   10:
    for k in 3:
     var q=p+Vector3(k*7.*dir,0,-k)
     f.tower(q,LIT)
     var apex=q+Vector3(0,11-k,0)
     truss(f,q+Vector3.UP*2.4,apex+Vector3.RIGHT*.2,.15,STEEL)
     for j in 4:f.cylinder(apex-Vector3.UP*(j*.55+1.73),.93 if j%2 else 1.26,.21,LIT)
     f.cylinder(apex,.065,3.,SUN)
     f.cylinder(apex+Vector3.UP*1.5,.22,.4,PAINT)
   11:
    for k in 12:
     var point=p+Vector3((1.57*k-8.)*dir,0,-1.8*sin(k))
     var ht=2.3+absf(sin(.77*k))*6.3
     var ice=f.cylinder(point+Vector3.UP*ht*.35,1.5,ht,"aed1e4" if k%2 else "6097b5")
     ice.mesh.top_radius=.2
     ice.mesh.radial_segments=5
     ice.rotation.z=dir*(sin(k)*.33-.3)
    ring(f,p+Vector3.UP*6.8,4.8,.33*dir,"547886","e0ecfb",20)
   12:
    for k in 4:
     var q=p+Vector3((k*8.-7.)*dir,0,-2.)
     f.box(q+Vector3.UP*4.,Vector3(1.2,8.,1.35),STEEL)
     f.box(q+Vector3.UP*6.85,Vector3(1.29,.48,1.42),SUN)
     f.box(q+Vector3.UP*8.,Vector3(7.94,1.,2.8),"42647e")
     f.box(q+Vector3(0,8.31,1.39),Vector3(7.8,.26,.25),LIT)
     f.box(q+Vector3(0,9.33,0),Vector3(7.89,1.76,1.81),PAINT if k%2 else "98845d")
   13:
    for k in 2:
     var q=p+Vector3(dir*5.*k,0,-3.*k)
     f.cylinder(q+Vector3.UP*11.,.37,22.,STEEL)
     for j in 5:f.cylinder(q+Vector3.UP*(3.+j*4.),.65,.33,LIT)
    f.box(p+Vector3.UP*10.,Vector3(2.8,3.7,3.3),"3478a0")
    f.box(p+Vector3.UP*10.7,Vector3(2.93,.33,3.41),SUN)
   14:
    ring(f,p+Vector3.UP*7.3,6.56,.29*dir,PAINT,LIT)
    ring(f,p+Vector3.UP*7.3,4.89,-.5*dir,STEEL,SUN)
    f.box(p+Vector3.UP*1.88,Vector3(3.,3.76,2.6),STEEL)
   15:
    for k in 4:
     var q=p+Vector3(dir*k*4.8,0,-1.4*k)
     f.box(q+Vector3.UP*(6.-k),Vector3(2.,12.-k*2.,2.7),STEEL)
     f.box(q+Vector3(0,6.-k,1.39),Vector3(.45,11.-k*2.,.18),PAINT if k%2 else SUN)
 if id==13:
  ring(f,north+Vector3.UP*12.7,11.85,.49,"426482",LIT,36)
  ring(f,north+Vector3.UP*12.7,9.6,-.33,"527994",SUN,32)
  f.cylinder(north+Vector3.UP*13.,.24,26.,LIT)
 if id==15:
  ring(f,north+Vector3.UP*10.,9.35,.04,"6f363a",SUN,32)
  ring(f,north+Vector3.UP*10.,7.56,-.22,STEEL,PAINT,30)
  for i in 12:
   var radial=Vector3(cos(i*PI/6.),sin(i*PI/6.),0.)
   f.girder(north+Vector3.UP*10.+radial*7.96,north+Vector3.UP*10.+radial*9.86,.49,SUN)
