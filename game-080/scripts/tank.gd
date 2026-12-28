extends "res://scripts/mecha.gd"
const TANKS={"red_tank":preload("res://assets/finish/fleet/red_tank.scn"),"blue_tank":preload("res://assets/finish/fleet/blue_tank.scn")}
var turret
var cannon
var anchor
var heading=0.
var plate:ShaderMaterial
func apply_rim(_hangar:float,combat:float,tint:Color):
 plate.set_shader_parameter("combat_rim",combat)
 plate.set_shader_parameter("rim_tint",tint)
func setup(kind:String,ally:bool):
 friendly=ally
 unit_type=kind
 model=TANKS[kind].instantiate()
 add_child(model)
 model.scale=Vector3.ONE*.65
 model.rotation.y=-PI*.5
 model.position.y=.065
 turret=model.find_child("TURRET_MASTER",true,false)
 cannon=model.find_child("GUN_RECOIL_AXIS",true,false)
 anchor=cannon.position
 plate=preload("res://scripts/workshop.gd").coating(true)
 for piece in model.find_children("*","MeshInstance3D",true,false):piece.material_override=plate
func pose(dt:float):
 if velocity.length()>.1:
  var goal=atan2(velocity.x,velocity.z)
  if cos(goal-heading)<0:goal+=PI
  heading=lerp_angle(heading,goal,1.-exp(-dt*5.))
 model.rotation.y=heading-rotation.y-PI*.5
 turret.rotation.y=rotation.y-heading
 cannon.position=anchor-Vector3.RIGHT*shoot*1.15
 shoot=maxf(0.,shoot-dt)
