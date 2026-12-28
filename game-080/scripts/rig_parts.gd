extends RefCounted
# Head-local, continuous curved lens. H's compact helmet has a different brow.
static func visor(head:Node3D,heavy:bool):
 var geo=SurfaceTool.new()
 geo.begin(Mesh.PRIMITIVE_TRIANGLES)
 for j in 17:
  var u=j/16.
  var x=2.*u-1.
  var t=absf(x)
  var edge=smoothstep(.76,1.,t)
  var depth=(.558-.075*t*t-.077*edge) if heavy else (.695-.091*t*t-.102*edge)
  var bottom=(.131+.017*t+.027*edge) if heavy else (.223+.028*t+.027*edge)
  var top=(.218+.066*t-.021*edge) if heavy else (.349+.095*t-.019*edge)
  for row in 2:
   geo.set_uv(Vector2(u,float(row)))
   geo.set_normal(Vector3(.86*x+.82*edge*signf(x),.09,1.).normalized())
   geo.add_vertex(Vector3(x*(.222 if heavy else .335),top if row else bottom,depth-.009*row))
  if j>0:
   var i=2*j
   for ix in [i-2,i-1,i,i,i-1,i+1]:geo.add_index(ix)
 var glass=MeshInstance3D.new()
 glass.mesh=geo.commit()
 glass.name="BlackGlass"
 var m=ShaderMaterial.new()
 m.shader=preload("res://shaders/blackglass.gdshader")
 glass.material_override=m
 head.add_child(glass)
static func track(foot:Node3D,side:float)->ShaderMaterial:
 var strip=MultiMeshInstance3D.new()
 var pads=MultiMesh.new()
 var shoe=BoxMesh.new()
 shoe.size=Vector3(.156,.023,.077)
 pads.transform_format=MultiMesh.TRANSFORM_3D
 pads.mesh=shoe
 pads.instance_count=24
 for j in 24:pads.set_instance_transform(j,Transform3D.IDENTITY)
 strip.multimesh=pads
 strip.custom_aabb=AABB(Vector3(-.09,-.37,-.55),Vector3(.18,.38,1.1))
 strip.position.x=side*.319
 var mat=ShaderMaterial.new()
 mat.shader=preload("res://shaders/tread.gdshader")
 strip.material_override=mat
 foot.add_child(strip)
 return mat
