extends "res://scripts/mecha.gd"

var field=false
var bashing=false
var guard_plate: Node3D
var dash_kick=false
const FLIP_TIME=.66
var flip_left=0.
var flip_dir=Vector3.ZERO

func pose_flip():
 var f=clampf(1.-flip_left/FLIP_TIME,0.,1.)
 var fold=smoothstep(.02,.34,f)*(1.-smoothstep(.65,.97,f))
 var extend=1.-smoothstep(.0,.26,f)
 var pivot=Vector3.UP*1.14
 var lift=4.*1.44*f*(1.-f)
 # Rotate the articulated rig about its centre of mass, leaving the contact patch on the ground.
 var turn=Basis(Vector3.RIGHT,-TAU*(.32*f+.68*smoothstep(0.,1.,f)))
 model.transform=Transform3D(turn,pivot-turn*pivot+Vector3.UP*lift+Vector3.BACK*.19*extend)
 for i in 2:
  var leg=legs[i]
  var foot=leg[2]
  leg[0].position=leg[1]+Vector3.UP*(.12*fold)
  leg[0].rotation=Vector3(-1.17*fold-(1.58*extend if i==1 else 0.),0.,(.09 if i else -.09)*fold)
  foot.rotation.x=.68*fold+(.54*extend if i==1 else 0.)
 if shoot<=0.:arm_r.rotation.x=-.35-.52*fold
 if !guard and launch<=0.:arm_l.rotation.x=-.39-.47*fold

var heavy=false
var brace
var plating: ShaderMaterial
var flare: MeshInstance3D
var muzzle: Marker3D
var left_gun: Node3D
var left_muzzle: Marker3D
var left_flare: MeshInstance3D
var head: Node3D
var legs=[]
var recoil=0.
var last_flash=-1.
var flash=0.
var elapsed=0.
var gait=0.
var axis=Vector3.BACK
var landed=false
var previous_pos=Vector3.ZERO
var stepped=false
var gait_hz=0.
var shield_home: Vector3
var gun_home: Vector3
const RigParts=preload("res://scripts/rig_parts.gd")
var panels:Array[Node3D]=[]
var spread:Node3D
var folded:Node3D
var torso:Node3D
var belts:Array[ShaderMaterial]=[]
var boot_rest:Array[Vector3]=[]
var belt_distance=0.
var face_paint:ShaderMaterial
var fittings:ShaderMaterial
func fit_metal(parent:Node3D,mesh:Mesh,label:String):
 if !fittings:fittings=preload("res://scripts/workshop.gd").coating(true)
 var m=MeshInstance3D.new()
 m.name=label
 m.mesh=mesh
 m.material_override=fittings
 parent.add_child(m)

var flight=0.
var steer_angle=0.
func apply_flash(value:float):
 if value==last_flash:return
 last_flash=value
 plating.set_shader_parameter("impact",value)
 if face_paint:face_paint.set_shader_parameter("impact",value)
func apply_rim(h_rim:float,c_rim:float,tint:Color,bounce=Vector3.ZERO):
 if plating:plating.set_shader_parameter("ground_bounce",bounce)
 if face_paint:face_paint.set_shader_parameter("ground_bounce",bounce)
 if fittings:
  fittings.set_shader_parameter("combat_rim",c_rim)
  fittings.set_shader_parameter("rim_tint",tint)
 if plating:
  plating.set_shader_parameter("hangar_rim",h_rim)
  plating.set_shader_parameter("combat_rim",c_rim)
  plating.set_shader_parameter("rim_tint",tint)
 if face_paint:
  face_paint.set_shader_parameter("hangar_rim",h_rim)
  face_paint.set_shader_parameter("combat_rim",c_rim)
  face_paint.set_shader_parameter("rim_tint",tint)


func part(root,at,dims,paint,lit=false):
 var obj=MeshInstance3D.new()
 var shape=BoxMesh.new()
 shape.size=dims
 obj.mesh=shape
 var m=StandardMaterial3D.new()
 m.albedo_color=Color(paint)
 m.roughness=.32
 m.metallic=.46
 if lit:
  var strip=root==gun or root==guard_plate
  m.emission_enabled=true
  m.emission=Color("00b8f0") if strip and !commander else Color(paint)
  m.emission_energy_multiplier=.95 if strip else 1.55
 elif root!=blade:preload("res://scripts/batch.gd").grade(m)
 obj.material_override=m
 root.add_child(obj)
 obj.position=at
 return obj

const PBR_SHADER=preload("res://shaders/sd_pbr.gdshader")
const H_STAND_SHADER=preload("res://shaders/sd_pbr_stand.gdshader")
const SHOWROOM={
 "type_b":preload("res://assets/finish/type_b.scn"),
 "type_s":preload("res://assets/finish/type_s.scn"),
 "type_h":preload("res://assets/finish/type_h.scn")
}
const FIELD_MODELS={
 "type_b":preload("res://assets/finish/type_b_field.scn"),
 "type_s":preload("res://assets/finish/s_flight.scn"),
 "type_h":preload("res://assets/finish/type_h_field.scn")
}
func setup(kind:String,ally:bool):
 heavy=kind=="type_h"
 unit_type=kind
 friendly=ally
 commander=!ally
 model=(FIELD_MODELS[kind] if field else SHOWROOM[kind]).instantiate()
 add_child(model)
 plating=ShaderMaterial.new()
 # 18 independent source groups. SD and S share three GPU images across
 # both LODs, including their two crests and the four articulated wing panels.
 var prefix="res://assets/finish/h_pbr/h_" if heavy else "res://assets/finish/bs_pbr/bs_"
 # Only the friendly H studio model has neutral paint and no night fill.
 # Every combat and ace model uses the complete shared material.
 var h_stand=heavy and !field and !commander
 plating.shader=H_STAND_SHADER if h_stand else PBR_SHADER
 plating.render_priority=-60
 if !heavy:plating.set_shader_parameter("pearl_cut",.36 if !field else .309)
 for slot in ["albedo","normal","orm"]:
  plating.set_shader_parameter(slot+"_tex",load(prefix+slot+".png"))
 if !h_stand:plating.set_shader_parameter("ace",commander)
 for node in model.find_children("*","MeshInstance3D",true,false):
  node.material_override=plating
  node.lod_bias=.65
  if heavy:node.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_ON
 torso=model.get_node("body")
 head=model.find_child("head",true,false)
 if commander:
  face_paint=plating.duplicate()
  face_paint.set_shader_parameter("eye_mask",.31 if heavy else .47)
  head.material_override=face_paint
  RigParts.visor(head,heavy)
 if field and kind=="type_s":
  spread=torso.get_node("Extended")
  folded=torso.get_node("Folded")
  for i in range(1,5):panels.append(spread.get_node("Wing"+str(i)))
 arm_l=model.find_child("armL",true,false)
 arm_r=model.find_child("armR",true,false)
 shield=model.find_child("shieldPivot",true,false)
 if shield:shield_home=shield.position
 if !shield and ally and field:
  # The compact standard rig lacks an articulated shield. Deploy a segmented plate.
  guard_plate=Node3D.new()
  add_child(guard_plate)
  fit_metal(guard_plate,preload("res://assets/finish/fleet/guard_center.res"),"GuardCenter")
  for side in [-1,1]:
   var side_plate=Node3D.new()
   guard_plate.add_child(side_plate)
   side_plate.position=Vector3(side*.51,0,-.045)
   side_plate.rotation.y=side*.34
   fit_metal(side_plate,preload("res://assets/finish/fleet/guard_cheek.res"),"GuardCheek")
  part(guard_plate,Vector3(0,.20,.18),Vector3(.18,.072,.02),"43ddff",true)
 for side in ["L","R"]:
  var leg=model.find_child("leg"+side,true,false)
  legs.append([leg,leg.position,model.find_child("foot"+side,true,false)])
  if field and heavy:
   var boot=legs[-1][2]
   boot_rest.append(leg.get_parent().position+leg.position+boot.position)
   belts.append(RigParts.track(boot,1. if side=="L" else -1.))
 var palm=model.find_child("gloveR",true,false)
 gun=Node3D.new()
 var color="ff5021" if commander else "19dcff"
 if heavy and ally:
  brace=preload("res://scripts/heavy_scatter.gd").new()
  brace.assemble(self,palm,model.find_child("gloveL",true,false))
 elif !heavy:
  # The live flare and luminous strips use the original coordinates. The
  # rigid receiver is a single offline UV mesh shared across both LODs.
  palm.add_child(gun)
  gun_home=Vector3(-.045,-.035,.08)
  fit_metal(gun,preload("res://assets/finish/fleet/carbine_red.res") if commander else preload("res://assets/finish/fleet/carbine.res"),"Carbine")
  part(gun,Vector3(0,.237,.347),Vector3(.091,.038,.014),color,true)
  for sign_x in [-1,1]:
   var x=sign_x*(.29*.5+.023)
   part(gun,Vector3(x*1.06,.083,.17),Vector3(.011,.032,.323),color,true)
  part(gun,Vector3(0,.04,1.089),Vector3(.06,.06,.011),color,true)
 else:
  palm.add_child(gun)
  gun_home=Vector3(-.045,-.035,.08)
  var white="bf2821" if commander else "d5e3ed"
  var width=.375 if heavy else .29
  jacket(gun,Vector3(0,.045,.27),Vector3(width,.31,.84),"202e43")
  jacket(gun,Vector3(0,.098,.23),Vector3(width+.04,.245,.61),white)
  jacket(gun,Vector3(0,.09,.47),Vector3(width+.046,.255,.106),"203b65")
  jacket(gun,Vector3(0,.045,.618),Vector3(width+.016,.34,.087),"63778b")
  jacket(gun,Vector3(0,.236,.194),Vector3(.142,.104,.3),"1d2e46")
  part(gun,Vector3(0,.237,.347),Vector3(.091,.038,.014),color,true)
  jacket(gun,Vector3(0,-.125,.165),Vector3(.214,.214,.26),"37465b")
  jacket(gun,Vector3(0,-.225,.165),Vector3(.225,.063,.274),"c09547")
  for sign_x in [-1,1]:
   var x=sign_x*(width*.5+.023)
   part(gun,Vector3(x,.083,.175),Vector3(.018,.087,.383),"264568")
   part(gun,Vector3(x*1.06,.083,.17),Vector3(.011,.032,.323),color,true)
   for j in 4:
    var vent=part(gun,Vector3(x,.171,.05+j*.075),Vector3(.018,.062,.032),"162c40")
    vent.rotation.x=-.36
  for row in ([-.119,.119] if heavy else [0.]):
   for ring in [[.72,.22,.085,"263549"],[.77,.05,.089,"ffb733"],[.86,.19,.063,"6a7e90"],[.976,.175,.092,"172638"],[1.045,.05,.096,"8191a5"],[1.076,.02,.075,"0b1727"]]:
    var barrel=part(gun,Vector3(row,.04,ring[0]),Vector3.ONE,ring[3])
    var shape=CylinderMesh.new()
    shape.radial_segments=10
    shape.top_radius=ring[2]*(1.22 if heavy and ally else 1.)
    shape.bottom_radius=shape.top_radius
    shape.height=ring[1]
    barrel.mesh=shape
    barrel.rotation.x=PI/2.
   part(gun,Vector3(row,.04,1.089),Vector3(.06,.06,.011),color,true)
 preload("res://scripts/batch.gd").gun_lights(gun)
 muzzle=Marker3D.new()
 gun.add_child(muzzle)
 muzzle.position=brace.TIP if brace else Vector3(0,.04,1.1)
 flare=part(muzzle,Vector3(0,0,.13),Vector3(.16,.16,.34),"ffbd4d",true)
 if kind=="type_s":
  # Duplicate the batched weapon once. Meshes and materials remain shared.
  gun.scale=Vector3(.80,.84,.89)
  left_gun=gun.duplicate()
  model.find_child("gloveL",true,false).add_child(left_gun)
  left_muzzle=left_gun.get_child(muzzle.get_index())
  left_flare=left_muzzle.get_child(flare.get_index())
 if heavy and ally:flare.scale=Vector3(2.2,1.65,1.5)
 blade=Node3D.new()
 palm.add_child(blade)
 part(blade,Vector3(0,0,.16),Vector3(.47,.12,.09),"f0aa32")
 part(blade,Vector3(0,0,1.02),Vector3(.135,.064,1.68),color,true)
 part(blade,Vector3(0,0,1.18),Vector3(.075,.078,1.45),"edffff",true)
 # Keep the two thrust anchors, boost timing and travel. The ion plume
 # narrows downstream and has no opaque shadow or solid end cap.
 var plasma=ShaderMaterial.new()
 plasma.shader=preload("res://shaders/exhaust.gdshader")
 plasma.set_shader_parameter("ion",Color("ff682e" if commander else "19b7fa"))
 for x in [-.29,.29]:
  var nozzle=MeshInstance3D.new()
  nozzle.mesh=preload("res://assets/finish/exhaust.res")
  nozzle.material_override=plasma
  nozzle.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
  model.add_child(nozzle)
  nozzle.position=Vector3(x,1.22,-.92)
  jets.append(nozzle)
 pose(0.)

func fire():
 recoil=1.
 shoot=.24

# Only the head continues to move when the dedicated showroom rig has settled.
func preview_pose(dt:float):
 if field or elapsed<.9:
  pose(dt)
  return
 elapsed+=dt
 head.rotation.y=sin(elapsed*1.7)*.04

func pose(dt:float):
 elapsed+=dt
 var travel=position-previous_pos
 var speed=0.
 if stepped and dt>0. and travel.length()<.81:speed=travel.length()/dt
 stepped=true
 previous_pos=position
 var k=1.-exp(-dt*23.)
 var running=smoothstep(.1,3.65,speed)
 var running_boost=boost if field and unit_type=="type_b" and combo<=0. else 0.
 var active=clampf(speed/1.8,0.,1.)*(1.-boost+running_boost)*(1. if combo<=0 else .14)
 gait=lerpf(gait,active,1.-exp(-dt*21.))
 if speed>.1:axis=axis.lerp((global_basis.inverse()*travel).normalized(),1.-exp(-dt*25.))
 var skating=heavy and field and combo<=0. and flip_left<=0.
 var stride=lerpf(1.33,2.40 if heavy else 2.8,running)
 stride+=.54*running_boost
 gait_hz=minf(speed/stride,2.07+.92*running_boost) if !skating else minf(speed/4.5,1.12)
 var last=floori(phase*2.)
 phase+=dt*gait_hz
 landed=!skating and last!=floori(phase*2.) and gait>.34
 phase=fmod(phase,1.)
 var swing=cos(TAU*phase)*gait
 var bob=-cos(TAU*2.*(phase-.15))*gait*.049
 if skating:
  swing*=.42
  bob*=.25
 var support=lerpf(.48,.305,running)-.055*running_boost
 var offset=phase
 for pair in legs:
  if skating:
   pair[0].rotation=Vector3.ZERO
   pair[0].position=pair[1]
   continue
  if heavy and field:
   pair[2].position=boot_rest[legs.find(pair)]-pair[1]-pair[0].get_parent().position
   pair[2].rotation.y=0.
  var t=fmod(offset,1.)
  var up=clampf((t-support)/(1.-support),0.,1.)
  var height=sin(PI*up)
  var extent=stride*support
  var step=(support*.5-t)*stride if t<support else extent*(smoothstep(0.,1.,up)-.5)-.11*sin(TAU*up)
  var lift=height*height*(.12+.16*running+.105*running_boost)*gait
  var offset_v=axis*step*gait
  var angle=-offset_v.z*.97
  pair[0].position=pair[1]+Vector3.UP*(lift-bob)+Vector3(offset_v.x*.47,0,offset_v.z*.43)
  pair[0].rotation.x=angle-(boost-running_boost)*.16
  pair[0].rotation.z=offset_v.x*.48
  pair[2].rotation.x=-angle+sin(TAU*up)*.32*gait
  pair[2].rotation.z=-pair[0].rotation.z
  offset+=.5
 flight=smoothstep(.0,1.,boost) if !panels.is_empty() and combo<=0. else 0.
 if spread:
  var open=flight>.0001
  if spread.visible!=open:
   spread.visible=open
   folded.visible=!open
  if open:
   for j in 4:
    var side=1. if j%2==0 else -1.
    panels[j].rotation=Vector3(-.45 if j<2 else .38,-side*.24,side*(-.99 if j<2 else .84))*flight
 model.position.y=bob-.038*boost if skating else (boost-running_boost)*.14-landing*.05+bob+flight*.54
 model.rotation.x=boost*.085+.107*gait*axis.z
 head.rotation.y=sin(elapsed*1.7)*.04
 var swing_arm=swing*(.19+.21*running+.24*running_boost)
 var right=Vector3(-.13-swing_arm if shoot<=0 else -.19-recoil*.12,0,-.08*gait)
 var left=Vector3(-.17+swing_arm,0,.08*gait)
 if left_gun and shoot>0:left=Vector3(right.x,0,.08*gait)
 if guard:left=Vector3(-.77,-.38,.1)
 if launch>0:left=Vector3(-1.,.12,.08)
 var body_turn=swing*.082 if shoot<=0 else 0.
 var lean=0.
 var t=2.04-combo
 var sword=Vector3.ZERO
 if bashing:
  var drive=smoothstep(.0,.17,combo)
  right=Vector3(.25,.16,-.15)*drive
  left=Vector3(-1.12,-.42,.22)*drive
  body_turn=-.44*drive
  lean=.31*drive
  model.position.z=.24*drive
 elif combo>0:
  # time, shoulder pitch/yaw/roll, wrist pitch/yaw, torso yaw, forward lean
  for i in range(1,STRIKES.size()):
   var b=STRIKES[i]
   if t>b[0]:continue
   var a=STRIKES[i-1]
   var f=smoothstep(a[0],b[0],t)
   right=Vector3(a[1],a[2],a[3]).lerp(Vector3(b[1],b[2],b[3]),f)
   sword=Vector3(lerpf(a[4],b[4],f),lerpf(a[5],b[5],f),.73 if t<.5 else 0.)
   body_turn=lerpf(a[6],b[6],f)
   lean=lerpf(a[7],b[7],f)
   break
  left=Vector3(-.54,-.18,.27)
  if t>=1.29:
   var raise_leg=smoothstep(1.29,1.57,t)*(1.-smoothstep(1.75,2.02,t))
   var snap=smoothstep(1.49,1.67,t)*(1.-smoothstep(1.73,1.94,t))
   var knee=legs[1]
   knee[0].rotation.x=-1.33*raise_leg-.25*snap
   knee[0].position=knee[1]+Vector3(.12,.055,.15)*raise_leg
   knee[2].rotation.x=.81*(raise_leg-snap)+.17*snap
   left=Vector3(-.89,.18,.48)
  blade.rotation=sword
  blade.scale.z=.12+.88*smoothstep(.06,.235,t)*(1.-smoothstep(1.27,1.52,t))
  model.position.z=.31*smoothstep(.95,1.14,t)*(1.-smoothstep(1.21,1.37,t))+.19*smoothstep(1.5,1.66,t)*(1.-smoothstep(1.74,1.96,t))
 else:model.position.z=0.
 model.rotation.x+=lean+flight*.24
 if flight>0.:
  for pair in legs:
   pair[0].rotation.x+=flight*.46
   pair[2].rotation.x-=flight*.25
 model.rotation.y=body_turn
 model.rotation.z=0. if bashing else -.16*smoothstep(1.32,1.55,t)*(1.-smoothstep(1.77,2.02,t)) if combo>0 else swing*.046+.075*gait*axis.x
 head.rotation.y-=body_turn*.72
 if skating:skate(dt,travel)
 elif heavy:model.position.x=0.
 if flight>0.:head.rotation.x=-flight*.19
 elif !panels.is_empty():head.rotation.x=0.
 arm_r.rotation=arm_r.rotation.lerp(right,k)
 arm_l.rotation=arm_l.rotation.lerp(left,k)
 if shield:
  shield.rotation.y=lerpf(shield.rotation.y,-1.12 if bashing else -.7 if guard else 0.,k)
  shield.position=shield_home+Vector3(-.31,.03,.26)*(-shield.rotation.y)
  shield.rotation.x=-arm_l.rotation.x*.82 if bashing else 0.
 if guard_plate:
  guard_plate.visible=bashing or guard
  if guard_plate.visible:
   guard_plate.position=Vector3(.17,1.08,1.31) if bashing else Vector3(.30,1.14,.88)
   guard_plate.rotation.x=.19 if bashing else -.08
 if flip_left>0. and combo<=0.:pose_flip()
 gun.visible=combo<=0.
 if brace:brace.sync(self)
 else:
  gun.position=gun_home-Vector3.BACK*recoil*.14
  gun.rotation.x=-arm_r.rotation.x+(.25 if shoot<=0 else .01)
 blade.visible=combo>0. and !bashing and !dash_kick and t<1.52
 flare.visible=recoil>.66
 if left_gun:
  left_gun.visible=gun.visible and !guard
  left_gun.position=Vector3(.045,gun.position.y,gun.position.z)
  left_gun.rotation.x=-arm_l.rotation.x+(.25 if shoot<=0 else .01)
  left_flare.visible=flare.visible
 for jet in jets:
  jet.visible=boost>.1
  if running_boost>0.:
   var thrust=running_boost*(.92+.08*sin(elapsed*48.))
   jet.scale=Vector3(1.17,1.17,1.+thrust*.72)
   jet.position.z=-.92-.3168*thrust
 recoil=maxf(0,recoil-dt*9)
 flash=maxf(0,flash-dt*7)
 apply_flash(flash)
 shoot=maxf(0,shoot-dt)
 launch=maxf(0,launch-dt)
 landing=maxf(0,landing-dt*4)

func jacket(root,at,dims,paint):
 var obj=part(root,at,dims,paint)
 var mesh=ImmediateMesh.new()
 var loop=[]
 var a=dims.x*.5
 var b=dims.y*.5
 var z=dims.z*.5
 var r=minf(a,b)*.34
 for v in [Vector2(-a+r,b),Vector2(a-r,b),Vector2(a,b-r),Vector2(a,-b+r),Vector2(a-r,-b),Vector2(-a+r,-b),Vector2(-a,-b+r),Vector2(-a,b-r)]:
  loop.append(Vector3(v.x,v.y,0))
 mesh.surface_begin(Mesh.PRIMITIVE_TRIANGLES)
 for i in 8:
  var p=loop[i]
  var q=loop[(i+1)%8]
  var back=Vector3.BACK*z
  mesh.surface_set_normal((q-p).cross(Vector3.FORWARD).normalized())
  for v in [p+back,p-back,q-back,p+back,q-back,q+back]:mesh.surface_add_vertex(v)
  mesh.surface_set_normal(Vector3.BACK)
  for v in [back,p+back,q+back]:mesh.surface_add_vertex(v)
  mesh.surface_set_normal(Vector3.FORWARD)
  for v in [-back,q-back,p-back]:mesh.surface_add_vertex(v)
 mesh.surface_end()
 obj.mesh=mesh
 return obj

const STRIKES=[
 [0.,-.14,0.,0.,0.,0.,0.,0.],
 [.10,-.43,.74,.15,-.26,.72,.26,.04],
 [.23,-1.81,-.93,-.48,.98,.17,-.56,-.07],
 [.345,-1.07,.08,-.16,1.08,.07,.05,.06],
 [.49,-.39,1.16,.38,.99,.31,.58,.15],
 [.60,-.86,1.21,.22,.84,.35,.49,.07],
 [.75,-.94,-.13,.1,.94,-.14,-.09,.03],
 [.88,-.71,-1.14,-.18,.71,-.34,-.53,-.03],
 [1.,-.39,.08,-.17,.33,.23,-.37,-.11],
 [1.14,-1.17,.22,.21,1.09,-.43,.32,.23],
 [1.23,-1.14,.22,.21,1.12,-.43,.32,.2],
 [1.43,-.22,-.68,-.35,.28,-.1,-.26,-.05],
 [1.66,.31,-.27,-.55,-.2,-.2,.29,-.29],
 [1.76,.19,-.16,-.41,-.1,-.2,.23,-.2],
 [2.04,-.15,0.,0.,0.,0.,0.,0.]]

# Feet counter the upper-body lean. The loaded leg presses outwards,
# then slides back in while the other leg takes the load.
func skate(dt:float,travel:Vector3):
 var drive=clampf(gait+boost,0.,1.)
 var local=global_basis.inverse()*travel
 var heading=atan2(axis.x,axis.z)
 if absf(heading)>PI*.5:heading=wrapf(heading+PI,-PI,PI)
 steer_angle=lerpf(steer_angle,clampf(heading,-.48,.48)*drive,1.-exp(-dt*17.))
 var motion=sin(TAU*phase)*gait
 var glide=cos(TAU*phase)*gait
 model.position.x=.056*motion
 model.rotation.z=-.076*motion-.038*drive*axis.x
 model.rotation.x=.088*drive*axis.z+.092*boost
 var inverse=(model.transform*torso.transform).affine_inverse()
 for j in 2:
  var side=1. if j==0 else -1.
  var pair=legs[j]
  var leg:Node3D=pair[0]
  var boot:Node3D=pair[2]
  var push=.5*(gait+side*glide)
  var shift=Vector3(side*(.044*drive+.087*push),0.,side*.179*motion+.065*side*boost)
  leg.position=pair[1]+Vector3(shift.x*.48,-.026*drive,shift.z*.48)
  leg.rotation=Vector3(shift.z*.65,steer_angle*.52,shift.x*.51)
  var yaw=steer_angle+side*.16*push
  var target=Transform3D(Basis(Vector3.UP,yaw),boot_rest[j]+shift)
  boot.transform=leg.transform.affine_inverse()*inverse*target
 if dt>0. and travel.length_squared()<.65 and not travel.is_zero_approx():
  var facing=Vector3(sin(steer_angle),0.,cos(steer_angle))
  var signed_distance=travel.length()*signf(local.dot(facing))
  belt_distance=fposmod(belt_distance+signed_distance,1.46+TAU*.153)
  for mat in belts:mat.set_shader_parameter("travel",belt_distance)
