extends Node3D
# Three past world poses. Each is one rigid-parts mesh and one draw.
const MESH={"b":preload("res://assets/finish/echo_b.res"),"s":preload("res://assets/finish/echo_s.res"),"h":preload("res://assets/finish/echo_h.res")}
const GAP=.102
var copies:Array[MeshInstance3D]=[]
var joints:Array[Node3D]=[]
var poses=PackedVector4Array()
var ages=[1.,1.,1.]
var next=0
var timer=0.
var last=Vector3.ZERO
var active=0
func _ready():
 poses.resize(36)
 for i in 3:
  var n=MeshInstance3D.new()
  n.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
  var mat=ShaderMaterial.new()
  mat.shader=preload("res://shaders/echo.gdshader")
  n.material_override=mat
  n.hide()
  add_child(n)
  copies.append(n)
func clear_trail():
 for i in 3:
  copies[i].hide()
  ages[i]=1.
 timer=0.
 active=0
 next=0
func bind_player(player,k):
 clear_trail()
 joints.clear()
 for path in MESH[k].get_meta("joints"):joints.append(player.model.get_node(path))
 for n in copies:n.mesh=MESH[k]
 last=player.position
func sample_pose(player):
 var inv=player.global_transform.affine_inverse()
 var j=0
 for node in joints:
  var t=inv*node.global_transform
  var b=t.basis
  poses[j]=Vector4(b.x.x,b.y.x,b.z.x,t.origin.x)
  poses[j+1]=Vector4(b.x.y,b.y.y,b.z.y,t.origin.y)
  poses[j+2]=Vector4(b.x.z,b.y.z,b.z.z,t.origin.z)
  j+=3
 var n=copies[next]
 n.transform=player.transform
 n.material_override.set_shader_parameter("joints",poses)
 ages[next]=0.
 last=player.position
 next=(next+1)%3
func tick(player,d,intensity=1.):
 var on=player.boost>.1 and player.combo<=0. and player.flip_left<=0.
 if !on and active==0:
  timer=0.
  return
 timer-=d
 if on and timer<=0. and player.position.distance_squared_to(last)>.18:
  sample_pose(player)
  timer=maxf(.0,timer)+GAP
 active=0
 for i in 3:
  if ages[i]>=1.:continue
  var n=copies[i]
  ages[i]+=d
  if ages[i]>=GAP*3.4:
   n.hide()
   ages[i]=1.
   continue
  var u=ages[i]/(GAP*3.4)
  n.material_override.set_shader_parameter("opacity",intensity*.105*(1.-u*.83)*smoothstep(0.,.05,ages[i]))
  if !n.visible:n.show()
  active+=1
