extends RefCounted
# A single reusable set per sortie. Labels and terrain rings share their targets.
const Shop=preload("res://scripts/workshop.gd")
const Waypoint=preload("res://shaders/waypoint.gdshader")
var root
var rings=[]
var bodies=[]
var copy
var tow=[]
var barge
var dock
var crown
var plating
var sky
var white
var jobs=[]
var effects
func clear():
 if is_instance_valid(root):
  root.hide()
  root.queue_free()
 root=null
 effects=null
 copy=null
 barge=null
 dock=null
 crown=null
 rings.clear()
 bodies.clear()
 jobs.clear()
 tow.clear()
 plating=null
 sky=null
 white=null

func enamel(color,glow=false):
 var m=StandardMaterial3D.new()
 m.albedo_color=Color(color)
 m.metallic=.46
 m.roughness=.34
 if glow:
  m.emission_enabled=true
  m.emission=Color(color)
  m.emission_energy_multiplier=.84
 return m
func block(parent,pos,size,paint):
 var n=MeshInstance3D.new()
 n.mesh=BoxMesh.new()
 n.mesh.size=size
 n.position=pos
 n.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
 n.material_override=paint
 parent.add_child(n)
 return n

func rig(k):
 var obj=Node3D.new()
 root.add_child(obj)
 if k==4:
  var truck=preload("res://assets/finish/fleet/truck.scn").instantiate()
  obj.add_child(truck)
  truck.get_node("Hull").material_override=Shop.coating(true)
  block(obj,Vector3(0,1.36,0),Vector3(1.38,.32,1.56),white)
  block(obj,Vector3(0,1.56,0),Vector3(1.13,.15,.28),sky)
  block(obj,Vector3(0,1.56,0),Vector3(.28,.15,1.13),sky)
 else:
  var model=MeshInstance3D.new()
  model.mesh=load("res://assets/finish/equipment/target_%02d.res"%(1 if k==9 else k))
  model.material_override=plating
  model.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
  obj.add_child(model)
 obj.hide()
 return obj
func setup(g,k):
 root=Node3D.new()
 root.name="OperationMarkers"
 g.add_child(root)
 sky=enamel("51e1e4",true)
 white=enamel("d6e5ef")
 plating=Shop.coating(false,maxi(g.field.zone,0))
 effects=preload("res://scripts/stage_effects.gd").new()
 effects.setup(self,k)
 var quad=PlaneMesh.new()
 quad.size=Vector2(2.,2.)
 var capacity=[2,3,1,1,1,2,3,2,1,2,1,3,2,1,2,2]
 for i in capacity[k]:
  var r=MeshInstance3D.new()
  r.mesh=quad
  var m=ShaderMaterial.new()
  m.shader=Waypoint
  r.material_override=m
  r.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
  r.hide()
  root.add_child(r)
  rings.append(r)
  bodies.append(rig(k))
  jobs.append(-1)
 if k in [0,1,2,5,7,8,11,12,15]:dock=rig(16 if k==15 else 20)
 if k==13:crown=rig(17)
 if k==7:
  for i in 2:tow.append(rig(18))
 if k==2:tow.append(rig(2))
 if k==9:barge=rig(19)
 if k in [1,9]:
  for i in (3 if k==1 else 1):tow.append(rig(1))
 if k==14:
  copy=MeshInstance3D.new()
  copy.mesh=g.echoes.MESH[g.chassis]
  copy.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
  copy.material_override=ShaderMaterial.new()
  copy.material_override.shader=preload("res://shaders/imprint.gdshader")
  copy.material_override.set_shader_parameter("opacity",.62)
  root.add_child(copy)
  copy.hide()

func prepare(g):
 # Draw the two new shader variants once during an existing hidden render frame.
 # No goals, mission timer, combat actors or new frames are created.
 setup(g,14)
 rings[0].position=g.player.position+Vector3(1.,.08,1.)
 rings[0].scale=Vector3(2.,1.,2.)
 rings[0].show()
 bodies[0].position=rings[0].position
 bodies[0].show()
 imprint(g,g.player.position+Vector3(2.,0.,.3))

func erase_echo():
 if copy:copy.hide()
func imprint(g,where):
 var joints=PackedVector4Array()
 joints.resize(36)
 var inv=g.player.global_transform.affine_inverse()
 var j=0
 for part in g.echoes.joints:
  var tf=inv*part.global_transform
  for row in 3:
   joints[j]=Vector4(tf.basis.x[row],tf.basis.y[row],tf.basis.z[row],tf.origin[row])
   j+=1
 copy.transform=g.player.transform
 copy.position=where
 copy.material_override.set_shader_parameter("joints",joints)
 copy.show()

func sync(g,m):
 effects.sync(g,m)
 for i in rings.size():
  var r=rings[i]
  var b=bodies[i]
  if i>=m.focus:
   if r.visible:r.hide()
   if b.visible:b.hide()
   jobs[i]=-1
   continue
  var a=m.marks[i]
  var id=a.id
  var state=Color(a.tint).to_rgba32()
  if state!=jobs[i]:
   jobs[i]=state
   r.material_override.set_shader_parameter("tint",a.tint)
  if !r.visible:r.show()
  r.position=a.at+Vector3.UP*(.17 if m.index in [13,14] else .086)
  r.scale=Vector3(a.r,1.,a.r)
  var show=(m.mode not in ["commander","extract"] or (m.index==1 and id<3)) and (m.index not in [11,12] or m.drops[id]!=null) and !(m.index==9 and m.cargo>0)
  if m.index==7:show=false
  if b.visible!=show:b.visible=show
  if !show:continue
  if m.index==4:
   var heading=m.along(0,m.travel+1.4)-a.at
   if heading.length_squared()>.02:b.rotation.y=lerp_angle(b.rotation.y,atan2(heading.x,heading.z),.12)
  elif m.index==8:
   var delta=m.points[mini(id+1,m.points.size()-1)]-a.at
   b.rotation.y=atan2(delta.x,delta.z)
  elif m.index in [1,2,9,11,12]:
   b.rotation.y=m.spent*.49
  b.position=a.at
  if m.index==0:b.rotation.y=m.spent*.54
  if m.index in [1,2,9,11,12]:b.position.y=.44+.12*sin(m.spent*2.7+i)
 if dock:
  var lit=m.mode=="extract" or m.index==15
  if dock.visible!=lit:dock.visible=lit
  if lit:
   dock.position=m.points[-1]
   if m.index==15:
    dock.position+=Vector3(0.,3.19,-.76)
    dock.rotation.z=-m.spent*.43
 if crown:
  crown.position=m.moving[0]+Vector3.UP*(.24+2.92*m.load_ratio+.062*sin(m.spent*3.))
  crown.rotation.y=m.spent*.64
  crown.show()
 if barge:
  var delta=m.moving[0]-barge.position
  if delta.length_squared()>.00001:barge.rotation.y=lerp_angle(barge.rotation.y,atan2(delta.x,delta.z),.18)
  barge.position=m.moving[0]
  barge.show()
 for i in tow.size():
  var pod=tow[i]
  if i>=m.cargo:
   pod.hide()
   continue
  var dest=g.player.position-g.player.basis.z*(1.95+i*1.1)+Vector3.UP*(1.21+.21*sin(m.spent*3.+i))
  pod.scale=Vector3.ONE*(.5 if m.index==2 else .74)
  pod.position=pod.position.lerp(dest,.18) if pod.visible else dest
  pod.show()

func radar(g,m,c,scale,large):
 if m.index<0:return
 if large:
  if m.guide_line.size()>1:
   var guide=PackedVector2Array()
   for step in m.guide_line:guide.append(c+step*scale)
   g.hud.draw_polyline(guide,Color("ffcc62bd"),2.5,true)
  for path in m.paths:
   var screen=PackedVector2Array()
   for p in path.pts:screen.append(c+Vector2(p.x,p.z)*scale)
   g.hud.draw_polyline(screen,Color("85efec70"),2.,true)
 if m.index==14 and m.phase==1:
  var here=m.points[m.count*2]
  g.hud.draw_arc(c+Vector2(here.x,here.z)*scale,7.,0.,TAU,16,g.aqua,2.)
 for j in m.focus:
  var a=m.marks[j]
  var p=c+Vector2(a.at.x,a.at.z)*scale
  var r=maxf(10.,scale*a.r) if large else 6.
  g.hud.draw_arc(p,r,0,TAU,20,g.ink,4.,true)
  g.hud.draw_arc(p,r,0,TAU,20,a.tint,2.,true)
  if a.id==m.pinned:
   g.hud.draw_arc(p,r+4.,0.,TAU,24,g.white,1.9,true)
   g.hud.draw_circle(p,3. if large else 1.7,g.white)
  if !large:continue
  g.cut(p.x-48,p.y-31,96,20,Color("061724e3"),6.)
  g.txt(p.x-47,p.y-16,a.label,13,a.tint,94,HORIZONTAL_ALIGNMENT_CENTER)

func tag(g,a,w,h,selected):
 var pos=g.camera.unproject_position(a.at+Vector3.UP*1.38)
 var origin=Vector2(w*.5,h*.46)
 var delta=pos-origin
 if g.camera.is_position_behind(a.at):delta=-delta
 var left=82.
 var right=w-83.
 if pos.y<244.:right=w-303.
 if pos.y>h-189.:
  right=w-390.
  left=236.
 var ypad=118. if g.ace and g.ace.alive else 97.
 var min_x=left if delta.x<0. else right
 var min_y=ypad if delta.y<0. else h-112.
 var k=minf(1.,minf(absf((min_x-origin.x)/(delta.x+.00001)),absf((min_y-origin.y)/(delta.y+.00001))))
 var off=k<.999 or g.camera.is_position_behind(a.at)
 if !selected and off:return
 var pin=origin+delta*k
 if pin.x<308. and pin.y<204.:pin.y=205.
 var text=a.label+"   %d m"%roundi(g.player.position.distance_to(a.at))
 var span=clampf(g.game_font.get_string_size(g.loc(text),HORIZONTAL_ALIGNMENT_LEFT,-1,14).x+24.,95.,147.)
 var x=pin.x-span*.5
 var y=pin.y-9.
 # Reserve the full text bounds, with clearance for the arrow tip.
 var box=Rect2(x,y,span,24)
 for avoid in [Rect2(0,h-196,224,196),Rect2(w-405,h-290,405,290),Rect2(w-240,56,240,185),Rect2(w-532,h-186,128,52)]:
  if box.intersects(avoid.grow(18)):
   box.position.x=avoid.end.x+19 if avoid.position.x==0 else avoid.position.x-span-19
 x=box.position.x
 pin.x=x+span*.5
 var v=delta.normalized() if off else Vector2.DOWN
 var pad=Vector2(v.x*span*.5,v.y*13.)
 var tip=pin+pad+v*11.
 var foot=tip-v*10.
 var cross=v.orthogonal()*6.
 g.hud.draw_colored_polygon(PackedVector2Array([foot+cross,tip,foot-cross]),a.tint)
 g.cut(x,y,span,24,Color("072133ee"),6.)
 g.box2(x,y,3,24,a.tint)
 g.txt(x+2,y+17,text,14,a.tint,span-4.,HORIZONTAL_ALIGNMENT_CENTER)

func overlay(g,m,w,h):
 if m.index<0:return
 var cx=w*.5
 var tw=clampf(w-618.,284.,382.)
 var x=cx-tw*.5
 g.cut(x,14,tw,58,Color("051c30f4"),12.)
 g.box2(x,16,3,52,g.amber)
 var reserve=89. if m.timer>=0 else 6.
 g.txt(x+12,39,"%02d    "%(m.index+1)+m.order,18,g.white,tw-14-reserve)
 if m.timer>=0.:
  g.txt(x+tw-85.,39,"%04.1f s"%maxf(0.,m.timer),17,g.red if m.timer<5. else g.amber,70,HORIZONTAL_ALIGNMENT_RIGHT)
 var label=m.detail if m.detail!="" else g.Tables.lvHints[m.index]
 g.txt(x+12,60,label,14,g.aqua,tw-21)
 g.bar(x+9,67,tw-22,3,m.load_ratio,g.amber)
 if g.mode!="battle":return
 for i in m.focus:
  var a=m.marks[i]
  if m.index==14 and (a.id%2)!=m.phase:continue
  var is_current=m.current_mark!=null and a.id==m.current_mark.id
  if is_current or g.player.position.distance_squared_to(a.at)<144.:tag(g,a,w,h,is_current)
