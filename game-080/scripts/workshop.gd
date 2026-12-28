extends RefCounted
# Mesh transforms, UVs, profiles and ink masks are authored offline.
# The shared samplers are resident for the life of a loaded game script only.
const INK="res://assets/finish/metal/trim_ink.png"
const FINISH="res://assets/finish/metal/trim_finish.png"
const SURFACE=preload("res://shaders/workshop.gdshader")
const DOCK=preload("res://shaders/dock_metal.gdshader")
const FLEET=preload("res://shaders/fleet.gdshader")
static func coating(vehicle:bool,biome=-1)->ShaderMaterial:
 var mat=ShaderMaterial.new()
 mat.shader=FLEET if vehicle else (DOCK if biome<0 else SURFACE)
 if !vehicle and biome>=0:mat.set_shader_parameter("biome",biome)
 mat.set_shader_parameter("ink_map",load(INK))
 mat.set_shader_parameter("finish_map",load(FINISH))
 return mat

static func sector_path(zone:int)->String:
 return "res://assets/finish/sites/sector_%d.scn"%zone

static func mount(site)->ShaderMaterial:
 # Keep the live sky, deck, weather, zones, signs and moving supplies separate.
 # Only the same opaque solids formerly passed to Batch.merge are replaced.
 var assembled=load(sector_path(site.sector_id())).instantiate()
 var paint=coating(false,site.zone)
 paint.render_priority=55
 for part in assembled.get_children():
  if site.zone>=0:part.layers|=site.PLATE_SITE
  if part.name=="cell_9_9":
   var distant=ShaderMaterial.new()
   distant.shader=preload("res://shaders/distance.gdshader")
   distant.set_shader_parameter("ink_map",paint.get_shader_parameter("ink_map"))
   distant.set_shader_parameter("biome",site.zone)
   distant.render_priority=91
   part.material_override=distant
  else:part.material_override=paint
 site.prop_materials.append(paint)
 site.add_child(assembled)
 return paint
