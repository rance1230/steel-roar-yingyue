class_name HarborMecha
extends Node3D
var reaction=preload("res://scripts/counterplay.gd").new()
var model: Node3D
var arm_l: Node3D
var arm_r: Node3D
var shield: Node3D
var blade: Node3D
var gun: Node3D
var anim: AnimationPlayer
var hp = 180.0
var max_hp = 180.0
var friendly = false
var commander = false
var velocity = Vector3.ZERO
var phase = 0.0
var combo = 0.0
var combo_next = 0
var shoot = 0.0
var guard = false
var boost = 0.0
var landing = 0.0
var launch = 0.0
var fire_clock = 0.0
var alive = true
var respawn = 0.0
var jets: Array[MeshInstance3D] = []
var home = Vector3.ZERO
var unit_type = "player"
var vehicle_finish:ShaderMaterial
func apply_vehicle_finish():
 vehicle_finish=preload("res://scripts/workshop.gd").coating(true)
 model.get_node("Hull").material_override=vehicle_finish
func apply_rim(_hangar:float,combat:float,tint:Color):
 if vehicle_finish:
  vehicle_finish.set_shader_parameter("combat_rim",combat)
  vehicle_finish.set_shader_parameter("rim_tint",tint)
func setup(kind: String, ally: bool):
 unit_type=kind;friendly=ally;commander=kind=="commander"
 if kind=="wing-fighter":
  model=preload("res://assets/finish/fleet/fighter.scn").instantiate()
  model.name="Model"
  add_child(model)
  apply_vehicle_finish()
  return
 model=load("res://assets/"+kind+".glb").instantiate()
 model.name="Model"
 add_child(model)
 var armor=ShaderMaterial.new();armor.shader=load("res://shaders/armor.gdshader")
 var glow=ShaderMaterial.new();glow.shader=load("res://shaders/glow.gdshader")
 for node in model.find_children("*","MeshInstance3D",true,false):
  node.material_override=glow if "glow" in node.name or "blade_mesh" in node.name else armor
 arm_l=model.find_child("armL",true,false);arm_r=model.find_child("armR",true,false)
 shield=model.find_child("shieldPivot",true,false);blade=model.find_child("bladePivot",true,false);gun=model.find_child("weaponPivot",true,false)
 if blade:
  var grip=Vector3(0,-.69,.16)
  blade.position=grip
  for child in blade.get_children():child.position-=grip
  blade.visible=false
 if friendly and arm_l:
  for x in [-.24,.24]:
   var jet=MeshInstance3D.new();var cone=CylinderMesh.new();cone.top_radius=.025;cone.bottom_radius=.12;cone.height=.85
   jet.mesh=cone;jet.position=Vector3(x,1.15,-.72);jet.rotation.x=PI/2
   var jm=StandardMaterial3D.new();jm.shading_mode=BaseMaterial3D.SHADING_MODE_UNSHADED;jm.albedo_color=Color(.2,.8,1);jm.emission_enabled=true;jm.emission=Color(.12,.6,1);jm.emission_energy_multiplier=3
   jet.material_override=jm;model.add_child(jet);jets.append(jet)
 if arm_r:
  anim=AnimationPlayer.new();add_child(anim);anim.root_node=NodePath("..")
  var library=AnimationLibrary.new();var clip=Animation.new();clip.length=1.65
  var right=[Vector3(.1,-.7,-.9),Vector3(.1,-.7,-.9),Vector3(-.3,1.1,.4),Vector3(-.3,-1.1,-.4),Vector3(-.25,0,-.2),Vector3(-.25,0,-.2),Vector3(-.25,0,-.2),Vector3(-1.1,0,-.15),Vector3(-2.1,0,-.15),Vector3(.2,0,-.15),Vector3.ZERO]
  var left=[Vector3(-.25,0,0),Vector3(-.25,0,0),Vector3(-.25,0,0),Vector3(-.25,0,0),Vector3(-.5,0,0),Vector3(-.9,0,0),Vector3(-1.45,0,0),Vector3(-.4,0,0),Vector3(-.4,0,0),Vector3(-.3,0,0),Vector3.ZERO]
  var times=[0.0,.12,.22,.45,.58,.72,.85,1.02,1.18,1.38,1.65]
  for pair in [[arm_r,right],[arm_l,left]]:
   var track=clip.add_track(Animation.TYPE_VALUE)
   clip.track_set_path(track,NodePath(str(get_path_to(pair[0]))+":rotation"))
   clip.track_set_interpolation_type(track,Animation.INTERPOLATION_CUBIC)
   for i in times.size():clip.track_insert_key(track,times[i],pair[1][i])
  library.add_animation("combo",clip);anim.add_animation_library("",library)
func start_combo():
 if combo<=0 and alive:
  combo=2.04;combo_next=0
  if anim:anim.play("combo",.10)
func pose(delta: float):
 var speed=velocity.length();phase+=speed*delta*3
 var running=clampf(speed/4,0,1);var stride=sin(phase)*.45*running
 var forward=velocity.dot(global_basis.z)
 if forward<0:stride=-stride
 var lift=boost*.10-landing*.12
 model.position.y=abs(sin(phase))*.025*running+lift
 for side in ["L","R"]:
  var leg=model.find_child("leg"+side,true,false);var knee=model.find_child("knee"+side,true,false)
  var step=stride if side=="L" else -stride
  if leg:leg.rotation.x=lerpf(leg.rotation.x,lerpf(step,-.3 if side=="L" else .2,boost),minf(1,delta*18))
  if knee:knee.rotation.x=lerpf(knee.rotation.x,lerpf(maxf(0,-step)*1.3+landing*.4,.55,boost),minf(1,delta*18))
 if arm_r and combo<=0:
  arm_r.rotation=arm_r.rotation.lerp(Vector3(-.55,0,0) if shoot>0 else Vector3.ZERO,1-exp(-delta*18))
  arm_l.rotation=arm_l.rotation.lerp(Vector3(-1.35,0,-.18) if launch>0 else Vector3(-.8,0,-.25) if guard else Vector3(-.3,0,0) if shoot>0 else Vector3.ZERO,1-exp(-delta*18))
 if shield:
  var braced=shoot>0 and combo<=0 and not guard
  shield.position=shield.position.lerp(Vector3(.8,-.25,0) if braced else Vector3.ZERO,1-exp(-delta*20))
  shield.rotation.z=lerpf(shield.rotation.z,-PI/2 if braced else .3 if combo>0 and combo<1.05 and combo>.65 else 0,1-exp(-delta*20))
 if blade:blade.visible=combo>0 and combo<1.52
 if gun:gun.visible=combo<=0;gun.position.y=lerpf(gun.position.y,.12 if shoot>0 else 0,1-exp(-delta*20))
 for jet in jets:jet.visible=boost>.15;jet.scale.y=.8+boost*.8+sin(phase*7)*.08
 if unit_type=="wing-fighter":model.position.y=1.3+sin(phase)*.08
 shoot=maxf(0,shoot-delta);launch=maxf(0,launch-delta);landing=maxf(0,landing-delta*4)

# Velocities in game metres/s. The motor and external impulse are independent.
var mass=1.
var impulse=Vector3.ZERO
var stagger=0.
var contact_lock=0.
var elite=false
var boss=false
var truck=false
var nav_clock=0.
var waypoint=Vector3.ZERO
var volley=0
var shield_cd=0.
var charge_cd=2.3
var ram=0.
var ram_dir=Vector3.ZERO
