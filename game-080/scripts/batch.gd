extends RefCounted
# Bake opaque paint into vertices within each rigid assembly and harbor zone.
static var hard_paint:ShaderMaterial
# Keep every finish inside one opaque pass. Phosphor strips stay separate.
static func grade(m:StandardMaterial3D):
 var c=m.albedo_color
 if c.r>.74 and c.g>.74 and c.b>.70:
  m.metallic=.12
  m.roughness=.30
 elif c.r>c.b*1.7 and c.g>c.b*1.36 and c.g>.37:
  m.metallic=.80
  m.roughness=.25
 elif c.r<.105 and c.g<.161 and c.b<.22:
  m.metallic=.68
  m.roughness=.48
 elif c.r>.54 and c.r>c.g*1.7:
  m.metallic=.14
  m.roughness=.32
 else:
  m.metallic=.58
  m.roughness=.41
static func merge_hard_surface(root):
 merge(root,false,true)
static func merge(root,spatial=false,hard=false):
 var bins={}
 var prop_mats={}
 for n in root.get_children():
  if not n is MeshInstance3D or n.get_child_count()>0:continue
  if not n.material_override is StandardMaterial3D:continue
  var mat=n.material_override
  if mat.emission_enabled:continue
  var zone=0
  if spatial:
   var col=floori(n.position.x/15.)
   var row=floori(n.position.z/13.)
   zone=col+16*row
   # The dock origin bisects four adjacent static batches. Keep the perimeter
   # independently culled. Moving pallets are added after the static bake.
   if root.zone==-1 and col in [-1,0] and row in [-1,0]:zone=16*row
  var key=[zone] if hard else [zone,mat.roughness,mat.metallic]
  if not bins.has(key):bins[key]=[]
  bins[key].append(n)
 for group in bins.values():
  if group.size()<2 and !hard:continue
  var st=SurfaceTool.new()
  st.begin(Mesh.PRIMITIVE_TRIANGLES)
  for obj in group:
   var mat=obj.material_override
   var pigment=mat.albedo_color
   # Opaque vertex alpha tags the five harbor runway blocks, not the pale hull plates.
   if spatial and mat.albedo_color==Color("f5efe0"):pigment.a=.5
   if hard:
    var code=roundi(mat.metallic*15.)*16+clampi(roundi(mat.roughness*20.),0,15)
    pigment.a=float(code)/255.
   st.set_color(pigment)
   var data=obj.mesh.surface_get_arrays(0)
   var ix=data[Mesh.ARRAY_INDEX]
   var v=data[Mesh.ARRAY_VERTEX]
   var normals=data[Mesh.ARRAY_NORMAL]
   var frame=obj.basis.inverse().transposed() if hard else obj.basis
   for j in (ix if ix!=null and ix.size()>0 else range(v.size())):
    st.set_normal((frame*normals[j]).normalized())
    st.add_vertex(obj.transform*v[j])
  st.index()
  var combined=MeshInstance3D.new()
  combined.mesh=st.commit()
  if hard or (spatial and root.zone==-1):attach_shadow(combined.mesh)
  if hard:
   if !hard_paint:
    hard_paint=ShaderMaterial.new()
    hard_paint.shader=preload("res://shaders/weapon_finish.gdshader")
   combined.material_override=hard_paint
  elif spatial:
   var mat0=group[0].material_override
   var pkey=[mat0.roughness,mat0.metallic]
   if !prop_mats.has(pkey):
    var paint=ShaderMaterial.new()
    paint.shader=preload("res://shaders/prop_finish.gdshader")
    paint.set_shader_parameter("base_roughness",mat0.roughness)
    paint.set_shader_parameter("base_metallic",mat0.metallic)
    paint.set_shader_parameter("scene_dark_scale",1.)
    paint.set_shader_parameter("scene_tint",Color.WHITE)
    prop_mats[pkey]=paint
    if "prop_materials" in root:root.prop_materials.append(paint)
   combined.material_override=prop_mats[pkey]
  else:
   var paint=group[0].material_override.duplicate()
   paint.albedo_color=Color.WHITE
   paint.vertex_color_use_as_albedo=true
   paint.vertex_color_is_srgb=true
   combined.material_override=paint
  root.add_child(combined)
  for obj in group:
   obj.visible=false
   obj.queue_free()

# Fixed luminous strips and muzzle inserts all share a single paint.
# Keep the firing flash, blade and jets separate for animation.
static func gun_lights(root):
 var groups={}
 for part in root.get_children():
  if not part is MeshInstance3D or not part.visible:continue
  var paint=part.material_override
  if not paint is StandardMaterial3D or not paint.emission_enabled:continue
  var key=[paint.albedo_color,paint.emission,paint.emission_energy_multiplier,paint.metallic,paint.roughness]
  if not groups.has(key):groups[key]=[]
  groups[key].append(part)
 for group in groups.values():
  if group.size()<2:continue
  var st=SurfaceTool.new()
  for part in group:st.append_from(part.mesh,0,part.transform)
  var lights=MeshInstance3D.new()
  lights.mesh=st.commit()
  lights.material_override=group[0].material_override
  root.add_child(lights)
  for part in group:
   part.hide()
   part.queue_free()

# These two opaque shaders never displace vertices. Preserve index order and every
# XYZ exactly, sharing only identical positions at color and normal boundaries.
static func attach_shadow(mesh:ArrayMesh):
 if mesh.surface_get_array_len(0)<48:return
 var a=mesh.surface_get_arrays(0)
 var vertices:PackedVector3Array=a[Mesh.ARRAY_VERTEX]
 var indices:PackedInt32Array=a[Mesh.ARRAY_INDEX]
 var lookup:Dictionary[Vector3,int]={}
 var positions=PackedVector3Array()
 var remap=PackedInt32Array()
 remap.resize(vertices.size())
 for i in vertices.size():
  var pos=vertices[i]
  if !lookup.has(pos):
   lookup[pos]=positions.size()
   positions.append(pos)
  remap[i]=lookup[pos]
 for i in indices.size():indices[i]=remap[indices[i]]
 var data=[]
 data.resize(Mesh.ARRAY_MAX)
 data[Mesh.ARRAY_VERTEX]=positions
 data[Mesh.ARRAY_INDEX]=indices
 var shadow=ArrayMesh.new()
 shadow.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES,data)
 mesh.shadow_mesh=shadow
