extends "res://scripts/stage.gd"
var floor_scars
var spark_mesh=SphereMesh.new()
class SparkBatch:
 var node:MultiMeshInstance3D
 var mm:MultiMesh
 var paint:ShaderMaterial
 var time:float=0.
 var radius:float=.052
 var duration:float=.5
 var count:int=0
 func _init(n:MultiMeshInstance3D):
  node=n
  mm=n.multimesh
  paint=n.material_override
var effects:Array[SparkBatch]=[]
var spark_batches={}
var arc:MeshInstance3D
var arc_life=0.
var player
var sparks=[]
func reserve_sparks():
 prepare_slash()
 for i in 33:
  var n=MultiMeshInstance3D.new()
  var mm=MultiMesh.new()
  mm.transform_format=MultiMesh.TRANSFORM_3D
  mm.use_colors=true
  mm.use_custom_data=true
  mm.mesh=spark_mesh
  mm.instance_count=48
  n.multimesh=mm
  for j in mm.instance_count:mm.set_instance_transform(j,Transform3D.IDENTITY)
  var mat=ShaderMaterial.new()
  mat.shader=preload("res://shaders/spark_flight.gdshader")
  n.material_override=mat
  add_child(n)
  spark_batches[n]=SparkBatch.new(n)
  recycle_spark(n)

func recycle_spark(n):
 n.hide()
 sparks.append(n)

func burst(pos: Vector3, color: Color, count: int, duration: float=.5,radius:float=.052):
 if sparks.is_empty():return
 var n=sparks.pop_back()
 var batch:SparkBatch=spark_batches[n]
 var mm:MultiMesh=batch.mm
 batch.time=0.
 batch.duration=duration
 batch.radius=radius
 batch.count=count
 mm.visible_instance_count=count
 # A cut can emit *after* this frame's update. Reset motion before showing a recycled batch.
 batch.paint.set_shader_parameter("motion",Vector3(0.,radius,0.))
 batch.paint.set_shader_parameter("ember",color)
 var reach=3.4*duration+radius+.001
 var drop=2.*duration*duration
 n.custom_aabb=AABB(Vector3(-reach,-reach-drop,-reach),Vector3(reach*2.,reach*2.+drop,reach*2.))
 n.position=pos
 n.show()
 for j in count:
  var velocity=Vector3(randf_range(-1,1),randf_range(.1,1.2),randf_range(-1,1)).normalized()*randf_range(1.0,3.4)
  mm.set_instance_custom_data(j,Color(velocity.x,velocity.y,velocity.z,0.))
  mm.set_instance_color(j,color.lightened(randf()*.3))
 effects.append(batch)
func update_fx(delta):
 if floor_scars:floor_scars.advance(delta)
 step_fire(delta)
 if arc_life>0.:
  arc_life-=delta
  if arc_life<=0.:arc.hide()
  else:arc.transparency=1.-arc_life/.24
 for i in range(effects.size()-1,-1,-1):
  var e:SparkBatch=effects[i]
  e.time+=delta
  if e.time>=e.duration:recycle_spark(e.node);effects.remove_at(i);continue
  e.paint.set_shader_parameter("motion",Vector3(e.time,(1.-e.time/e.duration)*e.radius,-2.*e.time*e.time))

func prepare_slash():
 arc=MeshInstance3D.new();var mesh=ImmediateMesh.new();var mat=StandardMaterial3D.new();mat.shading_mode=BaseMaterial3D.SHADING_MODE_UNSHADED;mat.albedo_color=Color("90f9ff");mat.emission_enabled=true;mat.emission=Color("62edff");mat.emission_energy_multiplier=1.48;mat.cull_mode=BaseMaterial3D.CULL_DISABLED
 mesh.surface_begin(Mesh.PRIMITIVE_TRIANGLES)
 for i in 16:
  var a=-1.3+i*.16;var b=a+.16
  var va=Vector3(sin(a)*1.8,0,cos(a)*1.8);var vb=Vector3(sin(b)*1.8,0,cos(b)*1.8)
  for v in [va,vb,vb*.80,va,vb*.80,va*.80]:mesh.surface_add_vertex(v)
 mesh.surface_end();arc.mesh=mesh;arc.material_override=mat;arc.hide();add_child(arc)

func slash_fx(stage:int):
 arc.show()
 arc.transparency=0.
 arc.transform=player.global_transform;arc.position.y+=1.15
 if stage==0:arc.rotate_object_local(Vector3.FORWARD,.84)
 if stage==1:arc.scale=Vector3(1.35,1.,1.19)
 if stage==2:arc.scale=Vector3(.11,1.,1.81)
 if stage==3:
  arc.hide()
  burst(player.position+player.global_basis.z*1.44+Vector3.UP*.82,Color("d7edff"),12,.19)
 arc_life=.16

class Fire:
 var node:MeshInstance3D
 var paint:ShaderMaterial
 var origin:Vector3
 var offset:Vector3
 var age:float
 var size:float
 var life:float
class Fragment:
 var index:int
 var group:int
 var velocity:Vector3
 var position:Vector3
 var angles:Vector3
 var remaining:float
var fire_pool:Array[Fire]=[]
var fire_active:Array[Fire]=[]
var rubble_pool:Array[Fragment]=[]
var rubble:Array[Fragment]=[]
var chunks:Array[MultiMesh]=[]
var debris_nodes:Array[MultiMeshInstance3D]=[]
var radial:Array[Vector3]=[]
var launch_vectors:Array[Vector3]=[]
# Both fireball and contact shaders fade completely at UV radius 0.5.
# The circumscribed polygon retains that full disc and the original UV mapping.
static func disc_mesh(size:Vector2,floor_plane:bool)->ArrayMesh:
 const SIDES=16
 var vertices=PackedVector3Array([Vector3.ZERO])
 var texcoords=PackedVector2Array([Vector2(.5,.5)])
 var indices=PackedInt32Array()
 var radius=.5/cos(PI/SIDES)
 for i in SIDES:
  var uv=Vector2.from_angle((i+.5)*TAU/SIDES)*radius
  var v=uv*size
  vertices.append(Vector3(v.x,0.,v.y) if floor_plane else Vector3(v.x,-v.y,0.))
  texcoords.append(uv+Vector2(.5,.5))
  indices.append_array(PackedInt32Array([0,i+1,(i+1)%SIDES+1]))
 var data=[]
 data.resize(Mesh.ARRAY_MAX)
 data[Mesh.ARRAY_VERTEX]=vertices
 data[Mesh.ARRAY_TEX_UV]=texcoords
 data[Mesh.ARRAY_INDEX]=indices
 var mesh=ArrayMesh.new()
 mesh.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES,data)
 return mesh

func prepare_fire():
 floor_scars=preload("res://scripts/scars.gd").new()
 floor_scars.prepare(disc_mesh(Vector2.ONE,true))
 add_child(floor_scars)
 var sphere=disc_mesh(Vector2(2.8,2.8),false)
 for i in 18:
  var b=MeshInstance3D.new()
  b.mesh=sphere
  b.material_override=ShaderMaterial.new()
  b.material_override.shader=preload("res://shaders/fireball.gdshader")
  b.material_override.set_shader_parameter("smoke",preload("res://assets/finish/smoke_pair.res"))
  b.material_override.set_shader_parameter("flame",preload("res://assets/finish/flame_mask.res"))
  b.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
  add_child(b)
  b.hide()
  var fire=Fire.new()
  fire.node=b
  fire.paint=b.material_override
  fire_pool.append(fire)
  radial.append(Vector3(cos(i*2.4),.31+sin(i*4.)*.29,sin(i*2.4)) if i else Vector3.UP*.42)
  launch_vectors.append(Vector3(cos(i*2.4)*3.1,0.,sin(i*2.4)*3.1))
 # Fixed slots in three batches preserve the original size and paint per fragment.
 for i in 3:
  var mm=MultiMesh.new()
  mm.transform_format=MultiMesh.TRANSFORM_3D
  var piece=BoxMesh.new()
  piece.size=Vector3(.12+i*.085,.056,.225)
  mm.mesh=piece
  mm.instance_count=6 if i==0 else 5
  mm.visible_instance_count=0
  var group=MultiMeshInstance3D.new()
  group.material_override=material(["283949","ba4128","607485"][i])
  group.multimesh=mm
  group.hide()
  add_child(group)
  chunks.append(mm)
  debris_nodes.append(group)
 for i in 16:
  var f=Fragment.new()
  f.group=i%3
  rubble_pool.append(f)

func explosion(pos:Vector3,size:float,count:int):
 for i in count:
  if fire_pool.is_empty():break
  var f:Fire=fire_pool.pop_back()
  f.origin=pos
  f.offset=radial[i]*size
  f.age=0.
  f.size=size*(1. if !i else randf_range(.47,.84))
  f.life=randf_range(.56,.83)*clampf(size,.51,1.3) if size>=.35 else .073+size*.42
  f.node.transform=Transform3D(Basis.IDENTITY.scaled(Vector3.ONE*.12),pos)
  f.paint.set_shader_parameter("age",0.)
  f.node.show()
  fire_active.append(f)
 if count>=5:
  for i in 14:
   if rubble_pool.is_empty():break
   var f:Fragment=rubble_pool.pop_back()
   var mm=chunks[f.group]
   f.position=pos
   f.velocity=launch_vectors[i]
   f.velocity.y=randf_range(1.7,4.8)
   f.remaining=.86
   f.index=mm.visible_instance_count
   mm.set_instance_transform(f.index,Transform3D(Basis.from_euler(f.angles),pos))
   mm.visible_instance_count+=1
   debris_nodes[f.group].show()
   rubble.append(f)
func step_fire(d:float):
 for i in range(fire_active.size()-1,-1,-1):
  var f:Fire=fire_active[i]
  f.age+=d
  var t:float=f.age/f.life
  if t>=1.:
   f.node.hide()
   fire_pool.append(f)
   fire_active.remove_at(i)
   continue
  f.paint.set_shader_parameter("age",t)
  var at=f.origin+f.offset*(1.-exp(-t*4.))+Vector3.UP*t*t*.8
  var radius=Vector3.ONE*f.size*(.13+.78*(1.-exp(-t*9.))+.17*t)
  f.node.transform=Transform3D(Basis.IDENTITY.scaled(radius),at)
 for i in range(rubble.size()-1,-1,-1):
  var f:Fragment=rubble[i]
  var mm=chunks[f.group]
  f.remaining-=d
  if f.remaining<=0.:
   var last=mm.visible_instance_count-1
   if f.index!=last:
    for moved in rubble:
     if moved.group==f.group and moved.index==last:
      moved.index=f.index
      mm.set_instance_transform(f.index,mm.get_instance_transform(last))
      break
   mm.visible_instance_count=last
   if !last:debris_nodes[f.group].hide()
   rubble_pool.append(f)
   rubble.remove_at(i)
   continue
  f.velocity.y-=d*12.
  f.position+=f.velocity*d
  f.angles+=Vector3(3,5,7)*d
  if f.position.y<.08:
   f.position.y=.08
   f.velocity.y=absf(f.velocity.y)*.27
  mm.set_instance_transform(f.index,Transform3D(Basis.from_euler(f.angles),f.position))
