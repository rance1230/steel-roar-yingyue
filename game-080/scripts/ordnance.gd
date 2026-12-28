extends Node3D
# +Y points towards nose in local manufacturing coordinates. -Z in flight.
var motor
static var jet_mesh:ArrayMesh
static var jet_paint:ShaderMaterial
var carrier=false
func build(world,from_ship=false):
 carrier=from_ship
 var shell=Node3D.new()
 add_child(shell)
 shell.rotation.x=-PI/2
 var rings=[[0,.089,.61,.089,"e4e7db"],[.39,.092,.18,.012,"e85524"],[.216,.094,.05,.094,"2f4659"],[-.22,.093,.09,.093,"f6a625"],[-.344,.074,.09,.083,"35475c"]]
 if carrier:
  # Long two-stage casing, black fairing, amber bands and a wide nozzle.
  rings=[[0,.132,1.04,.132,"cdd9e3"],[.605,.132,.19,.085,"344662"],
   [.762,.085,.124,.013,"17283d"],[.486,.135,.083,.135,"ffb32d"],
   [.381,.135,.033,.135,"ffb32d"],[.108,.134,.105,.134,"263854"],
   [-.322,.135,.06,.135,"ffb32d"],[-.51,.144,.115,.144,"253952"],
   [-.607,.127,.076,.10,"8096aa"],[-.66,.13,.043,.125,"233249"]]
 for spec in rings:
  var ring=world.cylinder(Vector3.UP*spec[0],spec[1],spec[2],spec[4])
  ring.mesh.top_radius=spec[3]
  ring.reparent(shell,false)
 for i in 4:
  var fin=world.box(Vector3(.113,-.216,0),Vector3(.19,.17,.025),"324b60")
  if carrier:
   fin.position=Vector3(.19,-.393,0)
   fin.scale=Vector3(1.65,1.45,1.28)
   var vane=world.box(Vector3(.14,.21,0),Vector3(.128,.093,.019),"546782")
   vane.rotation.z=.48
   vane.transform=vane.transform.rotated(Vector3.UP,PI*i*.5+PI*.25)
   vane.reparent(shell,false)
  fin.rotation.z=.47
  fin.transform=fin.transform.rotated(Vector3.UP,PI*i*.5)
  fin.reparent(shell,false)
 # Stage.material() is shared by paint color. Grade only private shell copies.
 for piece in shell.get_children():
  piece.material_override=piece.material_override.duplicate()
  preload("res://scripts/batch.gd").grade(piece.material_override)
 preload("res://scripts/batch.gd").merge_hard_surface(shell)
 # Both exhaust cones oscillate about y=-.38 with the same phase.
 # Bake their separate tip radii, lengths and offsets before applying the shared scale.
 if jet_mesh==null:
  var st=SurfaceTool.new()
  st.begin(Mesh.PRIMITIVE_TRIANGLES)
  for i in 2:
   var cone=CylinderMesh.new()
   cone.radial_segments=12
   cone.height=.36
   cone.bottom_radius=.006
   cone.top_radius=.073 if i==0 else .052
   var data=cone.surface_get_arrays(0)
   var size=1. if i==0 else 1.62
   var dy=-.18 if i==0 else -.29
   for index in data[Mesh.ARRAY_INDEX]:
    var v:Vector3=data[Mesh.ARRAY_VERTEX][index]
    var normal:Vector3=data[Mesh.ARRAY_NORMAL][index]
    normal.y/=size
    st.set_color(Color(float(i),0.,0.))
    st.set_normal(normal.normalized())
    st.add_vertex(Vector3(v.x,v.y*size+dy,v.z))
  st.index()
  jet_mesh=st.commit()
  jet_paint=ShaderMaterial.new()
  jet_paint.shader=preload("res://shaders/motor.gdshader")
  jet_paint.set_shader_parameter("outer_color",Color("ff8322"))
  jet_paint.set_shader_parameter("core_color",Color("fffad6"))
 motor=MeshInstance3D.new()
 motor.mesh=jet_mesh
 motor.material_override=jet_paint
 if carrier:
  motor.scale=Vector3(1.52,1.,1.52)
  motor.position.y=-.68
 else:motor.position.y=-.38
 motor.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
 shell.add_child(motor)
func jet(age):
 motor.scale.y=(1.55 if carrier else 1.)*(1.+.16*sin(age*95.))
