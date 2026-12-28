extends MultiMeshInstance3D
# Fixed-size scorch sheet. Stamps use only the local game clock: pausing
# stops the fade. No timers, transient nodes or combat RNG calls at impact.
const LIMIT=24
const LIFETIME=12.
var cursor=0
var active_count=0
var time=0.
var last=-LIFETIME
var stamps:ShaderMaterial
func prepare(plane:Mesh):
 name="FloorScars"
 multimesh=MultiMesh.new()
 multimesh.transform_format=MultiMesh.TRANSFORM_3D
 multimesh.use_custom_data=true
 multimesh.mesh=plane
 multimesh.instance_count=LIMIT
 stamps=ShaderMaterial.new()
 stamps.shader=preload("res://shaders/scars.gdshader")
 stamps.set_shader_parameter("soot",preload("res://assets/kit/scorch_02.png"))
 material_override=stamps
 cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
 custom_aabb=AABB(Vector3(-47.,-.02,-37.),Vector3(94.,.16,74.))
 reset_sheet()
func reset_sheet():
 cursor=0
 active_count=0
 time=0.
 last=-LIFETIME
 multimesh.visible_instance_count=0
 stamps.set_shader_parameter("battle_time",0.)
 hide()
func advance(dt:float):
 if !active_count:return
 time+=dt
 if time-last>=LIFETIME:
  reset_sheet()
  return
 stamps.set_shader_parameter("battle_time",time)
func stamp(site,point:Vector3,width:float,ink:float):
 var p=Vector2(point.x,point.z)
 if !site or !site.inside(p,width*.504):return
 # Do not paint over a ford, fire, ice, or the active grid. These strips
 # carry combat information, so their original materials stay visible.
 for index in site.slow.size():
  if site.slow[index].grow(width*.49).has_point(p):return
 var angle=fposmod(point.x*2.34+point.z*1.21+float(cursor)*2.4,TAU)
 var rot=Basis(Vector3.UP,angle).scaled(Vector3(width,1.,width))
 var pos=Vector3(point.x,.027 if site.zone<0 else .016,point.z)
 multimesh.set_instance_transform(cursor,Transform3D(rot,pos))
 multimesh.set_instance_custom_data(cursor,Color(time,ink,1. if site.zone==4 else .0,0.))
 cursor=(cursor+1)%LIMIT
 last=time
 if active_count<LIMIT:
  active_count+=1
  multimesh.visible_instance_count=active_count
 if active_count==1:show()
