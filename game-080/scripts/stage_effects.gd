extends RefCounted
# All dynamic pieces share the mission root, released when leaving a sortie.
var nodes=[]
var tracer
var index=-1
func joint(v):
 var n=Node3D.new()
 v.root.add_child(n)
 nodes.append(n)
 return n

func setup(v,k):
 index=k
 nodes=[]
 tracer=null
 match k:
  1:
   var chest=joint(v)
   v.block(chest,Vector3.ZERO,Vector3(.79,.56,.6),v.enamel("962bd9"))
   for x in [-.23,.23]:v.block(chest,Vector3(x,0,0),Vector3(.075,.64,.65),v.enamel("ffbf30",true))
  5:
   var cone=ImmediateMesh.new()
   var mat=v.enamel("ff522f",true)
   mat.transparency=BaseMaterial3D.TRANSPARENCY_ALPHA
   mat.albedo_color=Color(1.,.14,.08,.38)
   mat.cull_mode=BaseMaterial3D.CULL_DISABLED
   mat.shading_mode=BaseMaterial3D.SHADING_MODE_UNSHADED
   cone.surface_begin(Mesh.PRIMITIVE_TRIANGLES,mat)
   for i in 16:
    cone.surface_add_vertex(Vector3.ZERO)
    for j in 2:
     var a=(i+j-8)*.43/8.
     cone.surface_add_vertex(Vector3(cos(a),0,sin(a))*3.05)
   cone.surface_end()
   for i in 2:
    var beam=MeshInstance3D.new()
    beam.mesh=cone
    var hub=joint(v)
    hub.add_child(beam)
    var laser=v.enamel("ff4028",true)
    for a in [-.43,.43]:
     var edge=v.block(hub,Vector3(1.52*cos(a),.018,1.52*sin(a)),Vector3(3.06,.06,.074),laser)
     edge.rotation.y=-a
    for j in 7:
     var a=.123*(j-3)
     var tip=v.block(hub,Vector3(3.*cos(a),.025,3.*sin(a)),Vector3(.076,.057,.31),laser)
     tip.rotation.y=-a
    laser.emission_enabled=false
    preload("res://scripts/batch.gd").merge(hub)
  7:
   for i in 2:preload("res://scripts/landmarks.gd").gantry(v,joint(v),i)
  8:
   for i in 9:
    var streak=v.block(v.root,Vector3.ZERO,Vector3(1.1,.016,.016),v.sky)
    nodes.append(streak)
   tracer=joint(v)
   for i in [-1,1]:
    v.block(tracer,Vector3(i*1.64,1.,0.),Vector3(.23,2.,.26),v.enamel("394551"))
    v.block(tracer,Vector3(i*.84,1.93,0),Vector3(1.7,.18,.18),v.enamel("ff8519",true))
  11,12:
   var gem=v.enamel("4bdfff" if k==11 else "ffae42",true)
   for i in (3 if k==11 else 2):
    var halo=joint(v)
    for j in 4:
     var a=j*PI*.5
     var bar=v.block(halo,Vector3(cos(a),0,sin(a))*1.02+Vector3.UP*.38,Vector3(.062,.081,2.04),gem)
     bar.rotation.y=-a
    halo.rotation.y=PI*.25
  14:tracer=v.block(v.root,Vector3.ZERO,Vector3(.052,.041,1.),v.sky)
  15:
   var light=v.enamel("ff421b",true)
   var arc=joint(v)
   for i in 24:
    var angle=TAU*i/24.
    var p=v.block(arc,Vector3(sin(angle),cos(angle),0)*5.2,Vector3(1.26,.22 if i%3 else .59,.41),light if i%3 else v.white)
    p.rotation.z=-angle
   # Merge ring segments with vertex colors and keep one glowing draw.
   for section in arc.get_children():
    section.material_override=section.material_override.duplicate()
    section.material_override.emission_enabled=false
   preload("res://scripts/batch.gd").merge(arc)
   for piece in arc.get_children():
    if piece.visible:piece.material_override.shading_mode=BaseMaterial3D.SHADING_MODE_UNSHADED
   for i in 6:
    var crack=v.block(v.root,Vector3.ZERO,Vector3(.087,.035,4.1),light)
    crack.rotation.y=.32 if i%2 else -.32
    nodes.append(crack)
func sync(g,m):
 match index:
  1:
   nodes[0].visible=m.count==2
   if nodes[0].visible:
    nodes[0].position=m.points[m.taken.find(false)]+Vector3.UP*(1.84+.17*sin(m.spent*5.))
    nodes[0].rotation.y=m.spent
  5:
   for i in 2:
    nodes[i].position=m.points[i]+Vector3.UP*.14
    nodes[i].visible=!m.taken[i]
    nodes[i].rotation.y=-m.spent*1.44-PI*i
  7:
   for i in 2:
    nodes[i].visible=!m.taken[i]
    nodes[i].position=m.moving[i]
  8:
   for i in 9:
    nodes[i].position=g.player.position+Vector3(fposmod(i*4.2-7.*cos(m.spent*1.72),17.)-8.5,.35+.25*(i%3),i-5.)
    nodes[i].scale.x=absf(m.wind_force)+.02
   tracer.visible=m.device!=null and m.device.alive
   if tracer.visible:tracer.position=m.device.position
  11,12:
   for i in nodes.size():
    nodes[i].visible=m.guards[i].alive and m.drops[i]==null
    if nodes[i].visible:nodes[i].position=m.guards[i].position
  14:
   tracer.visible=m.phase==1 and m.count<2
   if tracer.visible:
    var a=m.points[m.count*2]
    var b=m.points[m.count*2+1]
    tracer.position=(a+b)*.5+Vector3.UP*.24
    tracer.rotation.y=atan2(b.x-a.x,b.z-a.z)
    tracer.scale.z=a.distance_to(b)
  15:
   nodes[0].position=m.points[2]+Vector3(0,5.1,-.84)
   for i in range(1,7):
    nodes[i].visible=m.phase==2
    if nodes[i].visible:nodes[i].position=m.points[2]+Vector3((-1 if i%2 else 1)*(2.+i*.36),.101,i*1.7)
