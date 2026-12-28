extends "res://scripts/combat.gd"
const SD=preload("res://scripts/sd.gd")
const Tank=preload("res://scripts/tank.gd")
const Unit=preload("res://scripts/mecha.gd")
# Keep static HUD geometry through round changes. No references back to a duel.
var harbor_warning_strips=preload("res://scripts/week2.gd").build_warning_strips()
# Each bullet/rocket keeps its own record through all pooled uses.
class Shot:
 var node:Node3D
 var target
 var shooter
 var rocket:bool
 var ally:bool
 var air:bool
 var reflected:bool
 var cannon_id=0
 var perfect_return=false
 var volley_id=0
 var player_shot=false
 var wing_shot=false
 var ammo:String
 var orient:bool
 var dir:Vector3
 var life:float
 var age:float
 var trail:float
 var power:float
 var damage:float
 func _init(model:Node3D,missile:bool):
  node=model
  rocket=missile
 func launch(aim,direction,friendly,support,force,amount):
  target=aim
  dir=direction
  ally=friendly
  air=support
  power=force
  damage=amount
  cannon_id=0
  perfect_return=false
  volley_id=0
  player_shot=false
  wing_shot=false
  reflected=false
  orient=true
  life=3.
  age=0.
  trail=0.

var tracer_blue:ShaderMaterial
var tracer_red:ShaderMaterial
var tracer_return:ShaderMaterial
var formation=preload("res://scripts/squad.gd").new()
var echoes=preload("res://scripts/afterimages.gd").new()
var records={}
var shell_cd=0.
var shell_queued=false
var breach_left=0.
var breach_foe
var shots:Array[Shot]=[]
var queue=[]
var shot_mesh=SphereMesh.new()
var shield_left=0.
var shield_wait=0.
var kick_buffer=false
var kick_follow_left=0.
var rush=0.
var rush_dir=Vector3.ZERO
var prime_missile=false
var hitstop=0.
var strikes_landed=0
var clock=0.
var next_wave=0.
var foot_time=0.
var energy=100.
var guard_time=0.
var burn=false
var hurt=0.
var chain_time=0.
var launched=0
var hits=0
var parries=0
var parry_bonus_used=false
var deflections=0
const PELLET_RANGE=12.5
const PELLET_STEP=.055
var demo_time=0.
var last_phase=-1
var heading=0.
var shot_count=0
var bombard=0.
var danger=[]
var ace
var dash_was=false
var grace=0.
var report_round=false

var showroom={}
var spare_shots=[]
var reserves=[]
func recycle_shot(n):
 records[n].target=null
 records[n].shooter=null
 n.hide()
 if n is Rocket:
  if n.carrier:carrier_rockets.append(n)
  else:idle_rockets.append(n)
 else:spare_shots.append(n)

var shadow_paint=ShaderMaterial.new()
var walker_patch=disc_mesh(Vector2(3.25,2.5),true)
var tank_patch=disc_mesh(Vector2(2.8,3.56),true)
func _ready():
 shadow_paint.shader=preload("res://shaders/contact.gdshader")
 Input.use_accumulated_input=false
 get_tree().auto_accept_quit=false
 get_tree().quit_on_go_back=false
 randomize()
 game_font=preload("res://assets/fonts/HarborNotoSansSC.ttf")
 spark_mesh.radius=1
 spark_mesh.height=2
 spark_mesh.radial_segments=6
 spark_mesh.rings=3
 shot_mesh.radius=.068
 shot_mesh.height=.136
 shot_mesh.radial_segments=8
 shot_mesh.rings=4
 init_world()
 add_child(echoes)
 var tracer_shader=preload("res://shaders/tracer.gdshader")
 tracer_blue=ShaderMaterial.new()
 tracer_blue.shader=tracer_shader
 tracer_blue.set_shader_parameter("core_color",Color("e8fdff"))
 tracer_blue.set_shader_parameter("rim_color",Color("00b8f5"))
 tracer_blue.set_shader_parameter("power",1.25)
 tracer_red=ShaderMaterial.new()
 tracer_red.shader=tracer_shader
 tracer_red.set_shader_parameter("core_color",Color("fff0cc"))
 tracer_red.set_shader_parameter("rim_color",Color("ff4411"))
 tracer_red.set_shader_parameter("power",1.25)
 tracer_return=ShaderMaterial.new()
 tracer_return.shader=tracer_shader
 tracer_return.set_shader_parameter("core_color",Color("f2ffff"))
 tracer_return.set_shader_parameter("rim_color",Color("36f0ff"))
 tracer_return.set_shader_parameter("power",1.38)
 for model in idle_rockets+carrier_rockets:records[model]=Shot.new(model,true)
 ops.attach(self)
 career.read_save()
 team.read_prefs(self)
 chassis=career.run.hull
 reserve_sparks()
 prepare_fire()
 for i in 128:
  var n=MeshInstance3D.new()
  n.mesh=shot_mesh
  records[n]=Shot.new(n,false)
  add_child(n)
  recycle_shot(n)
 camera=Camera3D.new()
 add_child(camera)
 camera.current=true
 camera.far=72.
 mix=preload("res://scripts/mix.gd").new()
 add_child(mix)
 ops.apply_audio()
 var layer=CanvasLayer.new()
 add_child(layer)
 hud=Control.new()
 layer.add_child(hud)
 hud.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
 hud.mouse_filter=Control.MOUSE_FILTER_IGNORE
 cut_bar=ColorRect.new()
 cut_bar.mouse_filter=Control.MOUSE_FILTER_IGNORE
 cut_bar.color=aqua
 cut_bar.size=Vector2(0,3)
 cut_bar.hide()
 hud.add_child(cut_bar)
 cut_mask.attach(camera,hud,cut_bar)
 prepare_actions()
 pad.attach(self)
 hud.draw.connect(draw_hud)
 hangar()
 if OS.has_feature("android"):prime_android()
 else:add_child(preload("res://scripts/trial.gd").new())

var cut_mask=preload("res://scripts/cut_mask.gd").new()
var warming=false
var progress=0.
func prime_android():
 warming=true
 set_process_input(false)
 var chosen=chassis
 var prior=mix.effects_on
 mix.effects_on=false
 for key in ["s","h","b"]:
  chassis=key
  hangar()
  progress+=.052
  await RenderingServer.frame_post_draw
 begin()
 progress=.24
 # Exercise all battle render variants under the loading cover, including a real
 # explosion, instanced debris, missile motor, shield arc and additive emissives.
 shoot(player,target,true,true)
 # Keep both rocket meshes and the standard shield inside the loading view.
 var ship_preview=carrier_rockets.back()
 ship_preview.position=player.position+Vector3(1.5,1.55,-1.)
 ship_preview.show()
 player.guard=true
 player.pose(0.)
 objective.view.prepare(self)
 shoot(target,player,false,false)
 burst(Vector3.UP,Color.WHITE,12,.3)
 floor_scars.stamp(field,Vector3.ZERO,1.8,.74)
 explosion(Vector3.UP,1.,7)
 slash_fx(0)
 update_fx(.016)
 update_shots(.016)
 # Exercise all three uniform sets independently of the randomized target.
 # The loading view borrows hidden geometry only, without registering new shots.
 var swatches=[tracer_blue,tracer_red,tracer_return]
 for i in swatches.size():
  var sample=spare_shots[i]
  sample.material_override=swatches[i]
  sample.position=player.position+Vector3(-2.+.35*i,1.4,-1.)
  sample.show()
 hud.queue_redraw()
 await RenderingServer.frame_post_draw
 objective.view.clear()
 for i in swatches.size():
  var sample=spare_shots[i]
  sample.hide()
  sample.material_override=null
  sample.transform=Transform3D.IDENTITY
 ship_preview.hide()
 player.guard=false
 for key in ["type_h","type_s","type_b"]:
  var preview=unit(key,false,Vector3.ZERO,1.)
  preview.boost=1.
  preview.pose(.016)
  # Warm the echo shader and its three mesh layouts under the loading screen.
  echoes.bind_player(preview,key.right(1))
  echoes.sample_pose(preview)
  echoes.tick(preview,.016)
  await RenderingServer.frame_post_draw
  echoes.clear_trail()
  store_unit(preview)
  var ally_preview=unit(key,true,Vector3.ZERO,1.)
  # Draw each ally field rig once under the loading cover, before pooling.
  ally_preview.pose(0.)
  var partner_preview=unit(key,true,Vector3(2.,0.,0.),.78)
  partner_preview.pose(0.)
  await RenderingServer.frame_post_draw
  store_unit(partner_preview)
  store_unit(ally_preview)
 # Six standard formation slots include two pickups; the third is the command truck.
 # Keep all three live together to populate distinct slots, not the same slot three times.
 var extras=[]
 for i in 10:extras.append(unit("truck",false,Vector3(i*2.-2.,0,-3.),1.))
 for i in 13:extras.append(unit("red_tank",false,Vector3(40,0,40),.94,false))
 extras.append(unit("wing-fighter",true,Vector3(-3.,0,0),.73))
 extras.append(unit("blue_tank",true,Vector3(3.,0,0),.73))
 player.start_combo()
 player.combo=1.74
 player.pose(.016)
 player.boost=1.
 player.pose(.016)
 await RenderingServer.frame_post_draw
 for extra in extras:store_unit(extra)
 for i in 7:
  set_field(i)
  warm_scene=i
  if i==4:cut_mask.under_cover(hud) # Compile behind the full loading plate.
  progress=.3+.09*i
  hud.queue_redraw()
  await RenderingServer.frame_post_draw
  if i==4:cut_mask.hide()
 chassis=chosen
 hangar()
 randomize()
 progress=1.
 await RenderingServer.frame_post_draw
 mix.effects_on=prior
 warming=false
 hud.queue_redraw()
 set_process_input(true)
 add_child(preload("res://scripts/trial.gd").new())

var roster={}
func store_unit(u):
 u.hide()
 var key=u.unit_type+str(u.friendly)
 if !roster.has(key):roster[key]=[]
 roster[key].append(u)
func unit(kind,ally,at,scale_factor,active=true):
 var key=kind+str(ally)
 if mode!="hangar" and roster.has(key) and !roster[key].is_empty():
  var u=roster[key].pop_back()
  u.position=at
  u.rotation=Vector3.ZERO
  u.scale=Vector3.ONE*scale_factor
  u.velocity=Vector3.ZERO
  u.impulse=Vector3.ZERO
  u.hp=180.
  u.max_hp=180.
  u.alive=true
  u.elite=false
  u.boss=false
  u.mass=.69 if u.truck else 1.
  u.stagger=0.
  u.combo=0.
  u.combo_next=0
  u.fire_clock=0.
  u.shoot=0.
  u.guard=false
  u.launch=0.
  u.boost=0.
  u.landing=0.
  u.respawn=0.
  u.contact_lock=0.
  u.nav_clock=0.
  u.shield_cd=0.
  u.charge_cd=2.3
  u.ram=0.
  u.phase=0.
  if u is Tank:
   u.heading=0.
   u.pose(0.)
  if u is SD:
   u.bashing=false
   u.dash_kick=false
   u.flip_left=0.
   u.flip_dir=Vector3.ZERO
   u.recoil=0.
   u.elapsed=0.
   u.flash=0.
   u.axis=Vector3.BACK
   u.gait=0.
   u.steer_angle=0.
   u.belt_distance=0.
   for paint in u.belts:paint.set_shader_parameter("travel",0.)
   u.stepped=false
   u.landed=false
   u.arm_r.rotation=Vector3.ZERO
   u.arm_l.rotation=Vector3.ZERO
   u.pose(0.)
   if u.shield:
    u.shield.position=u.shield_home
    u.shield.rotation.y=0.
  sync_unit_rim(u)
  if active:u.show()
  return u
 var u=Truck.new() if kind=="truck" else SD.new() if kind.begins_with("type_") else Tank.new() if kind.ends_with("_tank") else Unit.new()
 if !active:u.hide()
 add_child(u)
 if u is SD:u.field=mode!="hangar"
 u.setup(kind,ally)
 sync_unit_rim(u)
 if u is SD:sync_weapon_rim()
 var contact_patch=MeshInstance3D.new()
 contact_patch.mesh=walker_patch if u is SD else tank_patch
 contact_patch.material_override=shadow_paint
 contact_patch.position.y=.095
 contact_patch.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
 u.add_child(contact_patch)
 if ally and u is SD and u.field:
  for mesh_node in u.find_children("*","GeometryInstance3D",true,false):
   mesh_node.layers|=PLATE_SQUAD
 u.position=at
 u.scale=Vector3.ONE*scale_factor
 return u

func flush():
 field_pitch=0.
 sortie_grade=""
 breakout.reset()
 objective.reset()
 ops.reset()
 practice.clear()
 team.reset()
 formation.reset(career.run.diff if campaign else 2)
 chain_time=0.
 streak=0
 streak_left=0.
 hit_mark=-10.
 hit_burst=-10.
 shell_queued=false
 shell_cd=0.
 breach_left=0.
 breach_foe=null
 if floor_scars:floor_scars.reset_sheet()
 last_impacts.clear()
 impact_total=0
 last_impact=""
 echoes.clear_trail()
 stop_cut()
 w2=null
 mix.duel_audio=false
 step_fire(3.)
 release_inputs()
 for u in reserves+[player,wing]:
  if !is_instance_valid(u):continue
  if u is SD and !u.field:u.hide()
  else:store_unit(u)
 for e in effects:recycle_spark(e.node)
 for shot in shots:recycle_shot(shot.node)
 arc.hide()
 arc_life=0.
 reserves.clear()
 effects.clear()
 shots.clear()
 foes.clear()
 queue.clear()
 wing=null
 mix.stop_fx()
 if mode=="hangar":
  if !showroom.has(chassis):showroom[chassis]=unit(frame_spec[0],true,Vector3.ZERO,1.)
  player=showroom[chassis]
  player.show()
 else:player=unit(frame_spec[0],true,Vector3.ZERO,1.)
 player.max_hp=frame_spec[2]
 player.hp=player.max_hp
 charge=0.
 missiles=0.
 support=0.
 energy=100.
 hurt=0.
 guard_time=0.
 dash_was=false
 burn=false
 chain=0
 kills=0
 hits=0
 parries=0
 parry_bonus_used=false
 deflections=0
 second_target=null
 launched=0
 shot_count=0
 next_wave=0.
 danger.clear()
 ace=null
 report_round=false
 grace=0.
 wave=0
 shield_left=0.
 shield_wait=0.
 rear_hits=0
 rush=0.
 kick_buffer=false
 kick_follow_left=0.
 prime_missile=false
 hitstop=0.
 strikes_landed=0
 clock=0.
 demo_time=0.
 last_phase=-1
 banner=""
 banner_time=0.
 target=null

# Select only the covered material pass. Lighting and game state stay in the base.
func apply_atmosphere(index,display):
 dock.select_deck_finish(display)
 super.apply_atmosphere(index,display)

func w1_round(enabled):
 if w1_live==enabled:return
 w1_live=enabled
 layout_actions()
 for material in dock.prop_materials:material.set_shader_parameter("stripe_gain",.7 if enabled else 1.)
 dock.deck_paint.set_shader_parameter("lane_gain",.7 if enabled else 1.)
 for mat in [tracer_blue,tracer_red,tracer_return]:
  mat.set_shader_parameter("profile",(1. if mat==tracer_blue else 2. if mat==tracer_red else 3.) if enabled else 0.)
func hangar():
 w1_round(false)
 # Direct changes within the hangar have no battle objects to return to the pools.
 if mode=="hangar" and !campaign and is_instance_valid(player) and player is SD and !player.field and showroom.has(chassis):
  release_inputs()
  if player!=showroom[chassis]:
   player.hide()
   player=showroom[chassis]
   player.show()
  clock=0.
  heading=-.54
  player.rotation.y=heading
  hud.queue_redraw()
  return
 if campaign:career.settle(false,clock)
 sorties.restore(self)
 campaign=false
 set_field(-1,true)
 mode="hangar"
 flush()
 sync_actions()
 heading=-.54
 camera.projection=Camera3D.PROJECTION_PERSPECTIVE
 camera.fov=29.*maxf(1.,2.16/get_viewport().get_visible_rect().size.aspect())
 camera.position=Vector3(.25,2.06,6.65)
 camera.look_at(Vector3(-.92,1.17,0))
 player.rotation.y=heading
 hud.queue_redraw()

func begin(demo=false,mission=false,training=false,drill=-1):
 if campaign and !mission:
  career.settle(false,clock)
  sorties.restore(self)
 w1_round(w1_enabled and !demo and !training and !warming and !ops.lab and mode!="lab")
 campaign=mission
 set_field(career.cfg.th if mission else -1,false,career.run.level if mission else -1)
 mode="demo" if demo else "battle"
 flush()
 if !mission and w1_live and w2_enabled and drill<0:
  w2=preload("res://scripts/week2.gd").new()
  mix.duel_audio=true
 camera.projection=Camera3D.PROJECTION_ORTHOGONAL
 player.position=Vector3(-1,0,3)
 echoes.bind_player(player,chassis)
 player.rotation.y=PI
 player.mass=Tables.HULLS[Career.TYPES[chassis]].move.mass
 critical_time=0.
 kick=0.
 remaining=0
 sectors.clear()
 duel=false
 if drill>=0:practice.start(self,drill)
 elif training:ops.train()
 else:
  swap_wing()
  if campaign:prepare_campaign()
  field.shuffle_cover()
  deploy_sectors()
  if campaign:objective.setup(self,career.run.level)
  if w2:w2.schedule(self)
 acquire_targets()
 follow(1.)
 sync_actions()
 hud.queue_redraw()
 report_round=demo
 if demo:print("SD_START ",chassis)

func swap_wing():
 if wing:store_unit(wing)
 wing=null
 team.deploy(self)

func announce(msg):
 banner=msg
 banner_time=1.65

func nearest(p):
 var n=null
 var dist=INF
 for e in foes:
  if not e.alive:continue
  var d=p.distance_squared_to(e.position)
  if d>196.:continue
  if blocked(p,e.position):d+=650
  if d<dist:
   dist=d
   n=e
 return n

# Rank the two live enemies in one pass, without sorting or allocating each tick.
# Cover still stops bullets in update_shots, including those from the off hand.
func acquire_targets():
 second_target=null
 # Bias the primary lock toward the right stick, keeping S's other gun independent.
 if mode=="battle" and pad.active and ops.prefs.aim!=0 and pad.aim.length_squared()>.09:
  var dir=pad.aim.normalized()
  var best=.45
  target=null
  for e in foes:
   if !e.alive:continue
   var delta=e.position-player.position
   if delta.length_squared()>196.:continue
   var score=dir.dot(Vector2(delta.x,delta.z).normalized())
   if score>best:
    target=e
    best=score
  if target:
   if chassis=="s":
    var nearest_dist=INF
    for e in foes:
     if e==target or !e.alive:continue
     var dist2=e.position.distance_squared_to(player.position)
     if dist2<=196. and dist2<nearest_dist:
      nearest_dist=dist2
      second_target=e
   return
 if chassis!="s":
  target=nearest(player.position)
  return
 target=null
 var first=INF
 var second=INF
 for e in foes:
  if !e.alive:continue
  var dist=player.position.distance_squared_to(e.position)
  if dist>196.:continue
  if dist<first:
   second_target=target
   second=first
   first=dist
   target=e
  elif dist<second:
   second_target=e
   second=dist

func blocked(a,b):
 var v=Vector3(a.x,0,a.z)
 var to=Vector3(b.x,0,b.z)
 for wall in blockers:
  if wall.intersects_segment(v,to)!=null:return true
 return false

func route(start,goal,_radius):
 return field.waypoint(start,goal)

func place(u,move,radius):
 var p=Vector2(u.position.x,u.position.z)
 var v=Vector2(move.x,move.z)
 var walls=field.clearance(radius)
 for axis in 2:
  var q=p
  q[axis]+=v[axis]
  var valid=field.inside(q,radius)
  for rect in walls:
   if rect.has_point(q):
    valid=false
    break
  if valid:p=q
 u.position=Vector3(p.x,0,p.y)

var chase_pos=Vector3.ZERO
var chase_size=0.
var cut_actor
var cut_offset=Vector3.ZERO
var cut_time=0.
var cut_samples=PackedFloat32Array()
const CUT_LENGTH=2.4
var detonation=0
const BLAST_TIMES=[.15,.53,.94,1.32,1.57]
const BLAST_POINTS=[Vector3(-.62,.17,0),Vector3(.65,-.25,.18),Vector3(0,.62,.34),Vector3.ZERO,Vector3.UP*.6]
var cut_center=Vector3.ZERO
var cut_clock=0
var cut_peak_us=0
var cut_peak_at=0
# Record the preceding frame at the longest entry-to-entry gap, without logging every frame.
var profile_cuts=false
var logic_end_us=0
var draw_end_us=0
var peak_logic_us=0
var peak_draw_us=0
var peak_wait_us=0
var cut_logic_max=0

func profile_draw():
 draw_end_us=Time.get_ticks_usec()

var cut_bar:ColorRect

# Prefer a front three-quarter view without sweeping behind the player.
func start_cut(actor):
 echoes.clear_trail()
 cut_actor=actor
 cut_center=actor.position+Vector3.UP*1.17
 cut_clock=Time.get_ticks_usec()
 cut_peak_us=0
 cut_peak_at=0
 cut_logic_max=0
 peak_logic_us=0
 peak_draw_us=0
 peak_wait_us=0
 hud.queue_redraw()
 detonation=0
 critical_time=0.
 if report_round:print("SD_CUT ",wave)
 if w2:
  cut_offset=w2.select_view(self,actor)
  w2.start_cut(self,actor)
  return
 var best=-INF
 for yaw in [.58,-.58,1.14,-1.14,0.]:
  var arm=Vector3(0,2.05,4.5).rotated(Vector3.UP,yaw)
  var score=cos(actor.rotation.y-yaw)-absf(yaw)*.22
  for wall in blockers:
   if wall.grow(.58).intersects_segment(actor.position,actor.position+arm)!=null:
    score-=4.
  if score>best:
   best=score
   cut_offset=arm
 if best < -2.:cut_offset.y=5.

func stop_cut():
 if w2 and cut_actor:w2.restore(self)
 if is_instance_valid(cut_actor):
  cut_actor.hide()
 cut_actor=null
 if cut_bar:cut_bar.hide()
 hud.queue_redraw()
 cut_time=0.
 cut_samples.clear()

# Open routes use a lower sight line. North and both steering axes are fixed.
var field_pitch=0.
func open_field_arm(dt:float)->Vector3:
 var low=deg_to_rad(12. if field.zone==0 else 14. if field.zone==4 else 15.5 if field.route in [7,9,15] else 18.)
 var guard=0.
 var p=player.position
 # Return to the tactical pitch as a nearby enemy overlaps the player.
 for e in foes:
  if !e.alive or !e.visible:continue
  var v=e.position-p
  if absf(v.x)<4.2 and absf(v.z)<8.5:
   guard=maxf(guard,(1.-smoothstep(1.6,4.2,absf(v.x)))*(1.-smoothstep(3.,8.5,absf(v.z))))
 # Check the view corridor only. Never modify cover, targeting or collision.
 for rect in obstacles:
  var y=rect.position.y-p.z
  if rect.end.y<=p.z or y>=7.:continue
  var x=absf(rect.get_center().x-p.x)-rect.size.x*.5
  guard=maxf(guard,(1.-smoothstep(.4,2.,x))*(1.-smoothstep(1.5,7.,y)))
 var wanted=lerpf(low,atan2(15.,20.),guard)
 field_pitch=lerpf(field_pitch,wanted,1. if dt>=1. else 1.-exp(-dt*(7. if wanted>field_pitch else 2.8)))
 return Vector3(0.,sin(field_pitch),cos(field_pitch))*25.

func field_lens(arm:Vector3):
 # Match the orthographic framing at the point of focus, including cutaways.
 var distance=maxf(16.,arm.length())
 camera.projection=Camera3D.PROJECTION_PERSPECTIVE
 camera.fov=rad_to_deg(2.*atan(camera.size*.5/distance))


func follow(dt):
 var focus=player.position
 if target and target.alive and !ops.free:focus+=(target.position-focus).limit_length(13.)*.44
 focus.y=1.24
 var span=player.position.distance_to(focus)
 var size=clampf(9.7+span*1.12,10.8,22.)
 if campaign and objective.index==15 and objective.points.size()==3 and !cut_actor:
  var gate=objective.points[2]
  var vista=1.-smoothstep(12.,22.,player.position.distance_to(gate))
  focus=focus.lerp(gate+Vector3.UP*6.8,.49*vista)
  size=lerpf(size,20.8,vista)
 var ratio=get_viewport().get_visible_rect().size.aspect()
 size*=maxf(1.,2./ratio)
 var k=1. if dt>=1 else 1.-exp(-dt*6)
 chase_size=lerpf(chase_size,size,k)
 chase_pos=chase_pos.lerp(focus+Vector3(0,15,20),k)
 var low_view=campaign and (field.zone in [0,4] or field.route in [7,9,10,12,13,15])
 var arm=open_field_arm(dt) if low_view else Vector3(0,15,20)
 if cut_actor==null:
  camera.size=chase_size
  camera.position=chase_pos
  if low_view:
   camera.position+=arm-Vector3(0,15,20)
   camera.rotation=Vector3(-field_pitch,0,0)
   if objective.index==15 and objective.phase==2 and ops.prefs.shake:camera.position.x+=sin(clock*28.)*.029*ops.prefs.shake
   field_lens(arm)
  else:
   camera.rotation=Vector3(-atan2(15.,20.),0,0)
  kick=maxf(0.,kick-dt*.97)
  if w2 and w2.beat>0. and ops.prefs.shake:
   camera.position+=player.global_basis.z.normalized()*(.046*w2.beat/.04*ops.prefs.shake*.5)
  if kick>0:camera.position+=Vector3(sin(clock*98.),cos(clock*83.),0)*kick*ops.prefs.shake*.5
  return
 # Keep tracking in parallel so the return is continuous even while steering.
 var t=cut_time
 var weight=smoothstep(0.,.36,t)*(1.-smoothstep(1.83,CUT_LENGTH,t))
 var center=w2.cut_pose(cut_actor,t) if w2 else cut_center
 var pivot=(chase_pos-Vector3(0,15,20)).lerp(center,weight)
 var offset=arm.lerp(cut_offset.rotated(Vector3.UP,.16*(t-.5)),weight)
 if w2 and w2.high:
  offset=Vector3(0,18,3.5).lerp(cut_offset,weight)
 var view=Basis.looking_at(-offset,Vector3.UP)*Basis(Vector3.FORWARD,.073*weight)
 camera.transform=Transform3D(view,pivot+offset)
 camera.size=lerpf(chase_size,4.85*maxf(1.,2./ratio),weight)
 if low_view:
  camera.position=pivot+offset.normalized()*maxf(16.,offset.length())
  field_lens(offset)
 if w2 and t>=1.28 and t<1.66:
  cut_actor.apply_flash(.43*(1.-smoothstep(1.32,1.66,t)))
 if t<(1.64 if w2 else 1.37):
  cut_actor.rotation.z=(.15 if w2 else .24)*t*t
  if cut_actor is SD and (!w2 or t<1.28):cut_actor.apply_flash(maxf(0.,.52-t*1.9))
 elif cut_actor.visible:cut_actor.hide()
 if detonation<5 and t>=BLAST_TIMES[detonation]:
  var at=center+BLAST_POINTS[detonation]
  var main=detonation==3
  burst(at,Color("ffbd45") if !main else Color("fff4bb"),44 if main else 21,.67 if main else .45)
  burst(at,Color("e54a13"),42 if main else 14,.87)
  if w2 and main:
   explosion(at,1.85,4)
   explosion(cut_actor.position+Vector3.UP*.28,1.18,3)
   burst(cut_actor.position+Vector3.UP*.25,Color("ff9231"),32,.54)
  elif w2 and detonation==4:
   explosion(center+Vector3.UP*.16,2.12,3)
  else:explosion(at,1.51 if main else .57,7 if main else 2)
  if main:
   floor_scars.stamp(field,cut_actor.position,3.28,.84)
   burst(at,Color("45383a"),42,.91)
   kick=.119
  mix.play_fx("blast" if main or detonation==1 else "heavy",at,-3. if main else -12.)
  detonation+=1
 kick=maxf(0.,kick-dt*.62)
 if kick>0:camera.position.y+=kick*cos(t*92.)*ops.prefs.shake*.5
 cut_time+=dt
 cut_bar.size.x=208.*minf(1.,cut_time/CUT_LENGTH)

func sample_cut(dt):
 if cut_actor==null:return
 cut_samples.append(dt*1000.)
 if cut_time<CUT_LENGTH:return
 cut_samples.sort()
 var n=cut_samples.size()
 var total=0.
 for ms in cut_samples:total+=ms
 if OS.has_feature("android") and OS.is_debug_build():
  print("TRIAL_CUT ",wave," ",Time.get_ticks_usec()-cut_clock," ",cut_peak_us," ",cut_peak_at)
  if profile_cuts:print("TRIAL_COST ",wave," ",peak_logic_us," ",peak_draw_us," ",peak_wait_us," ",cut_logic_max)
 print("HARBOR_CRITICAL ",wave," frames ",n," fps ",1000.*n/maxf(.001,total)," p95 ",cut_samples[int(n*.95)]," max ",cut_samples[-1])
 stop_cut()

var frame_start=0
var phase_tag=""
func _process(dt):
 if warming:
  hud.queue_redraw()
  return
 var now=Time.get_ticks_usec()
 if profile_cuts and frame_start>0 and now-frame_start>=16667:
  print("TRIAL_GAP ",phase_tag," ",mode," ",wave," ",now-frame_start," ",logic_end_us-frame_start," ",draw_end_us-logic_end_us," ",now-draw_end_us)
 if frame_start>0 and now-frame_start>=20500 and OS.has_feature("android"):
  print("SD_LONG ",phase_tag," ",mode," ",wave," ",now-frame_start)
 var was_paused=phase_tag=="paused"
 if cut_actor and frame_start and now-frame_start>cut_peak_us:
  cut_peak_us=now-frame_start
  cut_peak_at=now-cut_clock
  if profile_cuts:
   peak_logic_us=logic_end_us-frame_start
   peak_draw_us=draw_end_us-logic_end_us if draw_end_us>=logic_end_us else -1
   peak_wait_us=now-draw_end_us if draw_end_us>=logic_end_us else -1
 pad.tick(dt)
 phase_tag=mode
 frame_start=now
 simulate(dt,was_paused)
 if w2 and w2.pending_cleanup:w2.clean(self)
 sync_actions()
 if !profile_cuts:return
 logic_end_us=Time.get_ticks_usec()
 if cut_actor:cut_logic_max=maxi(cut_logic_max,logic_end_us-now)

func enter_battle():
 if mode!="briefing":return
 release_inputs()
 mode="battle"
 sync_actions()
 hud.queue_redraw()

func simulate(dt,was_paused):
 var d=minf(dt,.05)
 mix.listener=player.position
 mix.mix(d,1. if wave>=3 else .43 if wave==2 else 0.,mode not in ["battle","demo"])
 if mode=="briefing":
  panel_age+=d
  if panel_age>=BRIEF_TIME:enter_battle()
  hud.queue_redraw()
  return
 if mode=="win":
  if panel_age<.5:
   panel_age+=d
   hud.queue_redraw()
  return
 if mode not in ["hangar","atlas"] and (!cut_actor or mode=="paused" or was_paused):hud.queue_redraw()
 if mode in ["hangar","status"]:
  if mode=="status":repeat_upgrade(d)
  camera.fov=29.*maxf(1.,2.16/get_viewport().get_visible_rect().size.aspect())
  clock+=d
  player.rotation.y=heading+.11*sin(clock*.69)
  player.preview_pose(d)
  return
 if mode in ["paused","guide","assist","slots","map","lab","atlas"]:return
 sample_cut(dt)
 if report_round and mode in ["win","loss"] and cut_actor==null:
  report_round=false
  print("SD_END ",chassis," ",mode," ",kills," ",clock)
 if cut_actor!=null:
  update_fx(d)
  follow(d)
  return
 if mode not in ["battle","demo"]:return
 clock+=d
 if w2:w2.tick(self,d)
 critical_time=maxf(0.,critical_time-d)
 if campaign:field_tick(d)
 if cut_actor:return
 if practice.active:practice.tick(self,d)
 if ops.step>=0 and remaining>0:ops.lesson_tick(d)
 banner_time=maxf(0,banner_time-d)
 hurt=maxf(0,hurt-d*2)
 grace=maxf(0,grace-d)
 chain_time-=d
 if chain_time<=0:chain=0
 if streak_left>0.:
  streak_left=maxf(0.,streak_left-d)
  if streak_left==0.:streak=0
 shell_cd=maxf(0.,shell_cd-d)
 breach_left=maxf(0.,breach_left-d)
 missiles=maxf(0,missiles-d)
 support=maxf(0,support-d)
 ops.update_aim(d)
 acquire_targets()
 ops.fix_lock()
 if field.weather:field.weather.position=player.position
 if campaign:
  if player.hp<=0.:
   finish(false)
   return
  var result=objective.step(self,d)
  if result!=0:
   finish(result>0)
   return
 elif remaining==0 and !practice.active:
  if boss_pending:boss_warning()
  elif next_wave<=0.:
   finish(true)
   return
  next_wave-=d
  if next_wave<=0.:
   next_wave=0.
   boss_arrives()
   acquire_targets()
 if mode=="demo":demonstrate(d)
 breakout.tick(self,d)
 pilot(d)
 if cut_actor!=null:return
 # Keep three boost echoes on H, but let the track spray and incoming shots read through.
 echoes.tick(player,d,(.35 if heavy else .5 if chassis=="s" else 1.) if w1_live else 1.)
 if (!practice.active or practice.index==3) and (ops.step<0 or ops.step==7):enemy_ai(d)
 if cut_actor!=null:return
 airstrike(d)
 if team.enabled or breakout.active(self):team.step(self,d)
 elif campaign:partner(d)
 else:escort(d)
 if cut_actor!=null:return
 for i in range(queue.size()-1,-1,-1):
  var q=queue[i]
  q.wait-=d
  if q.wait<=0:
   var aim=q.get("aim")
   if !is_instance_valid(aim) or !aim.alive or player.position.distance_squared_to(aim.position)>324.:aim=nearest(player.position)
   if aim:
    shoot(player,aim,true,true,q.air)
    if q.air:
     for later in queue:
      if later!=q and later.air and later.wait<=0:later.wait=.095
   elif q.air and clock<q.get("expires",0.):
    continue
   queue.remove_at(i)
 update_shots(d)
 update_fx(d)
 follow(d)
 if practice.active:practice.recover(self)
 elif player.hp<=0:finish(false)

func result_time():
 return objective.secured_at if campaign and objective.secured_at>=0. else clock

var sortie_grade=""
func finish(win):
 if win and ops.step==7:
  ops.prefs.trained=1
  ops.save()
 echoes.clear_trail()
 if campaign:
  var start_pts=career.checkpoint.get("pts",career.run.pts)
  var start_score=career.checkpoint.get("score",career.run.score)
  var refund=0
  if win and last_stage==Tables.LEVELS.size()-1:
   for n in career.run.up.values():refund+=n
  if win:
   objective.award(self)
   var health=objective.secured_ratio if objective.secured_at>=0. else player.hp/maxf(1.,player.max_hp)
   sortie_grade=career.assess(result_time(),health,rear_hits>0 or breakout.triggered>0,objective.bonus)
  career.settle(win,result_time())
  if win and !sorties.simulated:
   ops.prefs.best=maxi(ops.prefs.best,career.run.score)
   ops.save()
  points_earned=career.run.pts-start_pts-refund
  stage_score=career.run.score-start_score
 panel_age=0.
 hud.queue_redraw()
 mode="win" if win else "loss"
 release_inputs()
 mix.stop_fx()
 mix.play_fx("clear" if win else "down",player.position,-6.)
 if not win:
  stop_cut()
  player.visible=false

func demonstrate(d):
 demo_time+=d
 var phase=int(fmod(demo_time,12.))
 held.shoot=phase<4 or phase>=9
 held.guard=phase==5
 held.boost=phase==3
 held.missile=phase==7
 move_input=Vector2(cos(clock*.8),sin(clock*.8))*.52
 if !target or blocked(player.position,target.position) or target.position.distance_to(player.position)>8.:
  seek_sector()
 elif target and phase in [3,4]:
  var to=target.position-player.position
  move_input=Vector2(to.x,to.z).normalized() if to.length()>1.8 else Vector2.ZERO
 if phase==4 and phase!=last_phase:player.start_combo()
 if phase==10 and phase!=last_phase:call_support()
 last_phase=phase

func seek_sector():
 var near=null
 var dist=INF
 for e in foes:
  if !e.alive:continue
  var delta=e.position.distance_squared_to(player.position)
  if delta<dist:
   near=e
   dist=delta
 if !near:
  move_input=Vector2.ZERO
  return
 var dest=near.position
 if blocked(player.position,dest) or dist>64.:dest=field.waypoint(player.position,dest)
 var delta=dest-player.position
 move_input=Vector2(delta.x,delta.z).normalized()

const BASH_TIME=.63
func start_bash():
 kick_buffer=false
 hitstop=0.
 player.combo=BASH_TIME
 player.combo_next=0
 player.bashing=true
 player.dash_kick=false
 # Continue along the boost vector. Never teleport or snap through a wall.
 if rush<=0.:
  rush_dir=Vector3(move_input.x,0,move_input.y).normalized() if move_input.length()>.1 else player.velocity.normalized()
 player.rotation.y=atan2(rush_dir.x,rush_dir.z)
 rush=0.
 arc.hide()
 arc_life=0.
 player.pose(.04)
 mix.play_fx("boost",player.position,-11.)

func bash_step(d):
 player.combo=maxf(0.,player.combo-d)
 if player.combo_next==0:
  var foe=null
  var closest=2.56
  for e in foes:
   if !e.alive:continue
   var delta=e.position-player.position
   var distance=delta.length()
   if distance>closest or delta.dot(rush_dir)<.55*distance or blocked(player.position,e.position):continue
   closest=distance
   foe=e
  if foe:
   player.combo_next=1
   player.velocity=Vector3.ZERO
   var dir=(foe.position-player.position).normalized()
   hit(foe,40.,dir,3.15,true)
   foe.stagger=.22
   player.impulse-=dir*.48/player.mass
   strikes_landed+=1
   hitstop=.065
   kick=.11
   mix.play_fx("heavy",player.position,-6.)
  elif player.combo<=BASH_TIME-.27:
   player.combo_next=1
   player.velocity=Vector3.ZERO
 if player.combo_next==1 and kick_buffer and hitstop<=0.:
  player.bashing=false
  player.dash_kick=true
  player.combo=.67
  player.combo_next=3
  kick_buffer=false
 elif player.combo<=0.:
  player.bashing=false
  kick_buffer=false
 player.pose(d)

func start_flip():
 kick_follow_left=0.
 player.flip_dir=-player.global_basis.z.normalized()
 player.flip_left=SD.FLIP_TIME
 player.dash_kick=false
 player.combo=0.
 hitstop=0.
 player.pose(0.)

func cancel_combo(key):
 kick_follow_left=0.
 player.bashing=false
 player.dash_kick=false
 kick_buffer=false
 player.combo=0.
 player.combo_next=0
 hitstop=0.
 arc_life=0.
 arc.hide()
 player.blade.hide()
 player.gun.show()
 player.arm_r.rotation=Vector3(-.17,0,0)
 player.pose(0.)
 if key=="shoot":
  shot_buffer=maxf(.21,player.fire_clock+.001)
 elif key=="missile":
  prime_missile=true
 elif key=="boost":
  rush=.214
  energy-=12.
  rush_dir=Vector3(move_input.x,0,move_input.y).normalized() if move_input.length()>.1 else player.global_basis.z.normalized()
  player.velocity=rush_dir*frame_spec[3]*2.18
  player.boost=1.

func pilot(d):
 kick_follow_left=maxf(0.,kick_follow_left-d)
 if player.flip_left>0.:
  var dt=minf(d,player.flip_left)
  place(player,player.flip_dir*(1.74*dt/SD.FLIP_TIME),.79)
  player.flip_left=maxf(0.,player.flip_left-dt)
  if player.flip_left<=0.:
   player.landing=1.
   mix.play_fx("step",player.position,-14.)
 var v=move_input
 if mode=="battle" and joy_id<0 and !pad.active:
  v=Vector2(int(Input.is_key_pressed(KEY_D))-int(Input.is_key_pressed(KEY_A)),int(Input.is_key_pressed(KEY_S))-int(Input.is_key_pressed(KEY_W))).normalized()
 if rush>0.:
  v=Vector2(rush_dir.x,rush_dir.z)
  rush=maxf(0.,rush-d)
 var boost=(held.boost or rush>0.) and not burn and v.length()>.1 and player.combo<=0.
 player.guard=held.guard and not burn and player.combo<=0 and not boost
 if campaign:
  shield_wait=maxf(0.,shield_wait-d)
  shield_left=maxf(0.,shield_left-d)
  if player.guard and shield_wait<=0. and shield_left<=0.:
   parry_bonus_used=false
   shield_left=career.hull.shield.dur
   shield_wait=maxf(career.hull.shield.cd*career.stats.cd,shield_left+.25)
  player.guard=shield_left>0. and player.combo<=0 and !boost
 if !campaign and !player.guard:parry_bonus_used=false
 guard_time=guard_time+d if player.guard else 0.
 energy=clampf(energy+d*(-34 if boost else -23 if player.guard else 19),0,100)
 if energy<=0:burn=true
 if energy>32:burn=false
 if boost and not dash_was:mix.play_fx("boost",player.position)
 if not boost and dash_was:player.landing=1.
 dash_was=boost
 player.boost=move_toward(player.boost,float(boost),d*7)
 var speed=(career.stats.speed*.0528 if campaign else frame_spec[3]*1.13)*(2.1 if boost else .62 if player.guard else 1.)
 if ops.lab:speed*=1.+.25*ops.tuning.speed
 if campaign and chain>=60:speed*=1.1
 player.velocity=player.velocity.move_toward(Vector3(v.x,0,v.y)*speed,d*(56. if v.length()<.08 else 47.))
 if player.bashing:
  player.velocity=rush_dir*frame_spec[3]*2.85 if player.combo_next==0 else Vector3.ZERO
 drive(player,d,.79)
 for foe in foes:
  if not foe.alive or !foe.visible:continue
  contact(foe)
 if ops.free and !player.bashing and player.combo<=0.:
  player.rotation.y=atan2(ops.direction.x,ops.direction.y)
 elif target and !player.bashing:
  var dir=target.position-player.position
  player.rotation.y=lerp_angle(player.rotation.y,atan2(dir.x,dir.z),1.-exp(-d*15))
 elif !target and v.length_squared()>.01 and !player.bashing and player.combo<=0. and player.flip_left<=0. and rush<=0.:
  player.rotation.y=lerp_angle(player.rotation.y,atan2(v.x,v.y),1.-exp(-d*20.))
 if player.landed and !boost:mix.play_fx("step",player.position,-18. if heavy else -21.)
 if boost and Engine.get_process_frames()%4==0:
  if w1_live and heavy:
   # Split the same four pooled particles over two tracks. Keep the RNG draw count.
   var forward=player.velocity.normalized()
   var rear=player.position-forward*1.14+Vector3.UP*.12
   var track=forward.cross(Vector3.UP)*.56
   if Engine.get_process_frames()%8==0:track=-track
   burst(rear+track,Color("827b71"),2,.38,.139)
   burst(rear-track,Color("ff9423"),2,.24,.078)
  else:burst(player.position+Vector3.UP*.5,Color("66dfff"),4,.25)
 player.fire_clock-=d
 if shell_queued:
  if shell_cd<=0 and player.combo<=0 and !spare_shots.is_empty():
   var near=breach_left>0 and breach_foe and breach_foe.alive and player.position.distance_to(breach_foe.position)<3.9
   var aim=breach_foe if near else target
   shoot(player,aim,false,true)
   var round_shot=shots.back()
   round_shot.ammo="breach"
   round_shot.damage=32.4*Tables.HULLS[Career.TYPES[chassis]].breach if near else 24.
   round_shot.life=.88
   round_shot.power=9.5 if near else 3.
   round_shot.node.material_override=tracer_return
   if near:
    round_shot.node.position=player.position+Vector3.UP
    round_shot.dir=(aim.position-player.position).normalized()
    breach_left=0.
   player.fire()
   player.fire_clock=maxf(player.fire_clock,.22)
   shell_cd=3.6*(career.stats.cd if campaign else 1.)
   kick=.07
   mix.play_fx("twin",player.position,-10.,.68)
  shell_queued=false
 var automatic=ops.prefs.automatic and (!practice.active or practice.index==3) and ops.step<0 and target and !blocked(player.position,target.position) and mode=="battle"
 if (held.shoot or shot_buffer>0. or automatic) and player.fire_clock<=0 and player.combo<=0 and not player.guard:
  shot_buffer=0.
  player.fire_clock=frame_spec[5]*(career.stats.weapon if campaign else 1.)
  if campaign and chain>=60:player.fire_clock*=.87
  player.fire()
  if heavy:
   if w2:w2.pellet_id+=1
   for i in range(-4,5):shoot(player,target,false,true,false,PELLET_STEP*i)
   mix.play_fx("twin",player.position,-11.,.80)
  elif chassis=="s":
   shoot(player,target,false,true)
   shoot(player,second_target if second_target else target,false,true,false,0.,true)
   mix.play_fx("cannon",player.position,-18.,1.18)
  else:
   shoot(player,target,false,true)
   mix.play_fx("cannon",player.position,-15.)
  shot_count+=1
 shot_buffer=maxf(0.,shot_buffer-d)
 # A tap commits one full rack. Holding continues after the cooldown.
 if !target or player.combo>0:
  charge=0.
 elif missiles<=0. and (prime_missile or held.missile or charge>0.):
  if charge==0.:mix.play_fx("lock",player.position,-15.)
  charge+=d
  if charge+.000001>=launcher.chargeTime:
   queue_salvo(launcher.maxLocks,false)
   missiles=missile_delay()
   player.launch=.6
   charge=0.
 prime_missile=false
 if player.combo>0:
  if hitstop>0:
   hitstop=maxf(0.,hitstop-d)
   player.pose(0.)
   return
  if player.bashing:
   bash_step(d)
   return
  player.combo=maxf(0,player.combo-d)
  if player.combo<=0.:player.dash_kick=false
  var t=2.04-player.combo
  var stage=player.combo_next
  if target and stage<4:
   var gap=target.position-player.position
   var step=1.65 if player.dash_kick else [.34,.35,1.,1.2][stage]
   var until=[.345,.75,1.14,1.66][stage]-t
   if until>0. and until<.2 and gap.length()>1.91 and !blocked(player.position,target.position):
    place(player,gap.normalized()*minf(gap.length()-1.91,step*d*5.),.79)
  if stage<4 and t>=[.345,.75,1.14,1.66][stage]:
   var landed=false
   slash_fx(stage)
   for e in foes:
    if !e.alive:continue
    var to=e.position-player.position
    if to.length()>[3.19,3.26,3.52,2.66][stage] or player.global_basis.z.dot(to.normalized())<[.27,.11,.76,.61][stage] or blocked(player.position,e.position):continue
    landed=true
    hit(e,[32,29,42,59][stage],to,[.46,.64,1.19,11.][stage])
    e.stagger=[.13,.14,.19,.24][stage]
    e.fire_clock=maxf(e.fire_clock,e.stagger)
    if stage==3:player.impulse-=to.normalized()*.76/player.mass
   if landed:
    strikes_landed+=1
    hitstop=[.047,.052,.071,.102][stage]
    kick=[.043,.052,.073,.149][stage]
    mix.play_fx("heavy" if stage==3 else "cut",player.position,-6.,[.91,1.12,1.31,1.][stage])
   else:mix.play_fx("swing",player.position,-18.)
   player.combo_next+=1
   if stage==3 and landed:kick_follow_left=.46
 player.pose(d)

func blade_intercepts(a:Vector3,b:Vector3)->bool:
 # Test the projectile sweep against the active slash, never the windup or kick.
 if player.combo<=0. or arc_life<=0. or !arc.visible:return false
 var stage=player.combo_next-1
 if stage<0 or stage>2:return false
 var v=Geometry3D.get_closest_point_to_segment(arc.position,a,b)-arc.position
 if absf(v.y)>.94:return false
 v.y=0.
 var reach=3.19 if stage==0 else 3.26 if stage==1 else 3.52
 var facing=player.global_basis.z.normalized().dot(v)
 if facing<0. or v.length_squared()>reach*reach:return false
 if stage==2:return v.length_squared()-facing*facing<.48
 return facing>v.length()*(.27 if stage==0 else .11)

func parry_bonus():
 if parry_bonus_used:return
 parry_bonus_used=true
 missiles*=.5
 support*=.5
 shell_cd*=.5
 shield_wait*=.5
 announce("盾反成功   /   剩余冷却 -50%")

func queue_salvo(count,air):
 var list=ops.candidates(player.position)
 if list.is_empty():return
 if target in list:
  list.erase(target)
  list.push_front(target)
 for i in count:queue.append({"wait":.095*i,"index":i,"air":air,"aim":list[i%list.size()],"expires":clock+8.})
func call_support():
 if support>0:return
 if not nearest(player.position):
  announce("附近无目标    /    支援保留")
  return
 support=15.*(career.stats.cd if campaign else 1.)
 announce("母舰支援   /   覆盖射击")
 queue_salvo(10,true)

func waypoint_for(u,goal,radius,d):
 u.nav_clock-=d
 if u.nav_clock<=0. or u.position.distance_to(u.waypoint)<.24:
  u.nav_clock=.115
  u.waypoint=route(u.position,goal,radius)
 return u.waypoint

# Tutorial shots retain the original approach time.
func hostile_speed():
 return 8.6 if ops.step>=0 else 15.6 if campaign else 10.75

func enemy_ai(d):
 var live=ops.step<0
 if live:
  formation.plan(self,d)
  breakout.observe(self,d)
 var neighbors=foes+[player]
 var dueling=false
 for i in foes.size():
  var e=foes[i]
  if not e.alive:continue
  var ai=e.reaction
  var bait=live and team.enabled and team.decoy(self,e,i)
  var aim=wing if bait else player
  if ai.aim_wing!=bait:ai.switched+=1
  ai.aim_wing=bait
  var to=aim.position-e.position
  var length=to.length()
  e.visible=length<26.
  if campaign and objective.convoy_move(self,e,d):continue
  var assigned=live and formation.orders.has(e)
  var prior_velocity=e.velocity
  if !e.boss and length>12.8 and !assigned:
   if e.impulse.length_squared()>.09:
    e.velocity=Vector3.ZERO
    drive(e,d,.64)
   elif campaign and objective.pressure.has(e):
    var base=objective.center()
    e.velocity=(waypoint_for(e,base,.92,d)-e.position).normalized()*(3.47 if e.truck else 2.98)
    drive(e,d,.64)
    e.pose(d)
   elif e.position.distance_squared_to(e.home)>.15 and length<23.:
    e.velocity=(waypoint_for(e,e.home,.92,d)-e.position).normalized()*2.3
    drive(e,d,.64)
    e.pose(d)
   else:e.velocity=Vector3.ZERO
   continue
  if e.elite:dueling=true
  var dir=to.normalized()
  var side=Vector3(-dir.z,0,dir.x)*(1 if i%2==0 else -1)
  if !(w2 and e.boss and (w2.wind>0. or w2.open>0.)):
   e.rotation.y=lerp_angle(e.rotation.y,atan2(to.x,to.z),1.-exp(-d*7.))
  var cover=blocked(e.position,aim.position)
  e.velocity=dir*(1.95 if length>5 else -1. if length<3 else .1)+side*(1.25 if wave==2 else .47)*cos(clock*.72)
  if campaign:
   var dm=career.dm
   var speed=(95. if e.truck else 62.) if e.boss else (78. if e.truck else 44.)*1.15
   var lateral=cos(clock*.83+i)*dm.ai
   e.velocity=(dir*(1. if length>6. else -.72 if length<3. else .05)+side*lateral*.7).limit_length(1.)*speed*.0466
   if e.elite:
    e.charge_cd-=d
    if !live:e.guard=false
    e.velocity*=career.stats.speed*.8/50.
   if e.elite or (e.boss and !w2):
    if e.boss:e.charge_cd-=d
    if e.charge_cd<.54 and e.charge_cd>0. and !cover:e.velocity=Vector3.ZERO
    if e.charge_cd<=0. and !cover:
     e.ram=.56
     e.charge_cd=5.7
     e.ram_dir=dir
    if e.ram>0:
     e.ram-=d
     e.velocity=e.ram_dir*9.1
  # A short lateral acceleration opens a firing angle. Avoid moving a winding-up
  # or charging heavy, and never override physical impulses, stagger or collision.
  var braced=campaign and (e.elite or (e.boss and !w2)) and (e.ram>0. or (e.charge_cd<=.54 and !cover))
  if assigned and !braced:
   var speed=(4.78 if e.truck else 4.39 if e.elite else 3.24)*(1.+formation.level*.042)
   e.velocity=formation.steer(self,e,speed,d)
  elif cover:e.velocity=(waypoint_for(e,aim.position,.92,d)-e.position).normalized()*(3.94 if live else 2.7)
  elif live and !braced:
   var tempo=clock*1.95+i*2.4
   var lateral=sin(tempo)+.29*sin(tempo*2.81)
   var speed=4.09 if e.elite else 3.18 if !e.boss else 2.54
   if campaign:speed=(5.17 if e.truck else 3.19 if e.boss else 4.56 if e.elite else 3.31)*(.93+.09*career.dm.ai)
   var advance=clampf((length-4.82)*.57,-.79,1.)
   var cut_in=1. if length>8. else 1.31
   e.velocity=(dir*advance+side*lateral*(.45 if length>8. else 1.03)).limit_length(1.)*speed*cut_in
  var tactical=live and !e.boss and !braced and !practice.active
  var engaged=e==target and player.position.distance_squared_to(e.position)<13.33 and player.combo>0.
  if campaign and objective.pressure.has(e) and e.position.distance_squared_to(objective.center())>14. and e.stagger<=0.:
   var node=objective.center()
   var dest=waypoint_for(e,node,.92,d) if blocked(e.position,node) else node
   e.velocity=e.velocity.lerp((dest-e.position).normalized()*3.85,.79)
  if tactical and !engaged and ai.blade_clock<=0.:
   ai.think(self,e,d,side,cover,assigned)
   e.velocity=ai.motor(self,e,e.velocity)
  if !e.boss:e.guard=tactical and !engaged and clock<ai.brace_until and e.stagger<=0.
  if ai.blade_clock>0.:e.velocity*=.23
  if e.elite:e.boost=move_toward(e.boost,1. if (clock<ai.evade_until or clock<ai.press_until or e.ram>0.) and e.stagger<=0. else 0.,d*10.)
  # At grappling range, brace and pivot before accelerating out of a hit.
  # The wingman keeps circling. Impulse and safe separation are applied below.
  if live and !braced and !cover and engaged:
   e.velocity=side*(.74*cos(clock*2.05+i)) if e.stagger<=0. else Vector3.ZERO
  elif live and !braced:
   var accel=48. if tactical and clock<ai.evade_until else 25.5 if e.truck or e.elite else 20.5
   e.velocity=prior_velocity.move_toward(e.velocity,d*accel)
  for other in neighbors:
   if other==e or not other.alive:continue
   var sep=e.position-other.position
   var gap=2.57 if other is SD or e is SD else 2.23
   if sep.length()<gap:e.velocity+=sep.normalized()*(gap-sep.length())*5.
  if w2 and e.boss and (w2.wind>0. or w2.open>0.):
   e.velocity=Vector3.ZERO
   e.impulse=Vector3.ZERO
  drive(e,d,.64)
  contact(e)
  if !e.alive:continue
  if w2 and e.boss:
   w2.attack(self,e,d,cover)
   continue
  e.fire_clock-=d
  if tactical and e.elite and ai.close_attack(self,e,d,aim,length,cover):
   e.pose(d)
   continue
  # At trigger time the muzzle can already have moved past the edge of
  # the obstruction. Re-evaluate the real line and distance after impact.
  if tactical and e.fire_clock<=0.:
   cover=blocked(e.position,aim.position)
   length=aim.position.distance_to(e.position)
  var in_range=not cover and (e.boss or length<=12.8) and e.stagger<=0.
  if tactical and in_range:ai.record_window(d,e.fire_clock<=0.)
  var lane_ready=(!assigned or formation.ready(self,e,aim,length)) and !(breakout.leader==e and breakout.warning>0.)
  if e.fire_clock<=0. and in_range and lane_ready and (!w2 or w2.ready_first(self,e)) and (tactical or !blocked(e.position,aim.position)):
   if assigned and (!e.truck or e.volley==0):formation.note_shot(e)
   e.fire_clock=1.91 if e.commander else 3.05-wave*.14
   if campaign:
    var cd=(1. if e.truck else 1.3) if e.boss else (2. if e.truck else 2.6*(.9 if career.run.level>=4 else 1.))*.88
    e.fire_clock=cd/career.cfg.rate/career.dm.react
    if e.truck:
     e.volley=(e.volley+1)%3
     if e.volley!=0:e.fire_clock=.135
    if e.elite:e.fire_clock=.69*career.stats.weapon
   if tactical:
    e.fire_clock=.1134 if e.truck and e.volley!=0 else ai.rate(self,e)
    ai.fired+=1
    ai.held_over=0.
    ai.ready_time=maxf(0.,ai.ready_time-d)
    ai.fire_budget+=e.fire_clock
    if bait:team.lured+=1
   elif live:e.fire_clock*=.84 if campaign else .71
   if e is SD:e.fire()
   e.shoot=.2
   var spread=(.12 if e.truck else .09)/career.dm.acc if campaign else 0.
   if tactical and assigned:spread*=.88 if e.truck else .75
   shoot(e,aim,false,false,false,randf_range(-spread,spread))
   if tactical and e.elite and e.unit_type=="type_s" and e.left_muzzle and !e.guard:
    # Both weapons use their own actual muzzle. Predict the second lane
    # a little wider when the target changes direction.
    var sweep=clampf(aim.velocity.dot(side)*.021,-.11,.11)
    shoot(e,aim,false,false,false,(.036 if i%2 else -.036)+sweep,true)
    ai.pairs+=1
   if e is SD and e.heavy:
    var cone=clampf(1.04/maxf(length,2.),.10,.24) if tactical else .18
    shoot(e,aim,false,false,false,-cone)
    shoot(e,aim,false,false,false,cone)
   mix.play_fx("hostile",e.position,-13.)
  e.pose(d)
 update_duel(dueling)

func escort(d):
 if !wing or duel:return
 var wanted=player.position+Vector3(-1.95,0,1.54)
 if wing_index!=2:
  for rect in field.clearance(.58):
   if rect.has_point(Vector2(wanted.x,wanted.z)):wanted=player.position+Vector3(1.6,0,-1.3)
 if wing_index==2:wanted=player.position+Vector3(cos(clock)*2.4,0,sin(clock)*2.4)
 wing.velocity=(wanted-wing.position)*4
 if wing_index==2:wing.position=wing.position.lerp(wanted,d*4)
 else:
  if blocked(wing.position,wanted):
   var path=route(wing.position,wanted,.61)
   wing.velocity=(path-wing.position).normalized()*6.6
  place(wing,wing.velocity.limit_length(10.)*d,.47)
 wing.rotation.y=player.rotation.y
 wing.pose(d)
 wing.fire_clock-=d
 if target and wing.fire_clock<=0:
  if wing is SD:wing.fire()
  wing.fire_clock=[1.18,1.67,2.8][wing_index]
  wing.shoot=.16
  shoot(wing,target,wing_index==2,true)

func shoot(source,aim,rocket,ally,air=false,angle=0.,offhand=false):
 var wing_fire=source==wing and team.mech
 var pellet=(source==player and heavy) or (wing_fire and team.code=="h")
 var pool=carrier_rockets if air and rocket else idle_rockets if rocket else spare_shots
 if pool.is_empty():return
 var n=pool.pop_back()
 n.transform=Transform3D.IDENTITY
 if !rocket:n.material_override=tracer_blue if ally else tracer_red
 n.show()
 n.position=source.position+Vector3.UP*1.06
 if source is SD and not rocket:
  n.position=source.left_muzzle.global_position if offhand else source.muzzle.global_position
  if aim and source.position.distance_to(aim.position)<2.45:n.position=source.position+Vector3.UP
 elif source is Tank:n.position=source.position+source.global_basis.z*1.34+Vector3.UP*.78
 if rocket:
  n.position+=Vector3.UP*.79
  if air:n.position=aim.position+Vector3(randf_range(-3.,3.),7.,4.)
  mix.play_fx("rocket",n.position,-19. if wing_fire else -12.)
  if wing_fire:team.rockets+=1
  else:launched+=1
 var dir=source.global_basis.z.normalized()
 if aim and !(source==player and !rocket and ops.free):dir=(aim.position+Vector3.UP*(.69 if aim is Tank else 1.03)-n.position).normalized()
 if source==player and !rocket and ops.free:
  n.position.y=1.
  dir=Vector3(ops.direction.x,0,ops.direction.y)
 if !ally:
  if (campaign or (!source.boss and ops.step<0 and !practice.active)) and aim:
   var lead=(.8 if source.boss else .42 if source.truck else .66)*career.dm.ai if campaign else .43
   var travel=minf(.68,n.position.distance_to(aim.position)/hostile_speed())
   dir=(aim.position+Vector3.UP+aim.velocity*travel*lead-n.position).normalized()
 if angle!=0.:dir=dir.rotated(Vector3.UP,angle)
 if rocket and not air:
  var serial=team.rockets if wing_fire else launched
  var fan=Vector3(-dir.z,0,dir.x)*(-1. if serial%2 else 1.)
  n.position+=fan*.46
  dir=(dir*.38+fan*(.39+.11*(serial%3))+Vector3.UP*.81).normalized()
 var damage=frame_spec[4] if source==player else 7. if source==wing else 10. if source.commander else 6.
 if rocket:damage=16. if air else 19.
 if campaign:
  if source==player and !rocket:damage=frame_spec[4]*.71
  elif source==wing and !wing_fire:damage=3.*team.legacy(self).fire*(1.+.1*career.run.up.firepower)
  elif !ally:
   damage=((4. if source.truck else 16.) if source.boss else 3. if source.truck else 12.)*career.cfg.dmg*(1.+.35*career.run.cycle)
   if source.elite:damage=8.*career.stats.atk*.8
  elif rocket and !air:damage*=career.hull.missile.blast*.8
 if wing_fire:damage=team.gain(self,rocket)
 if not rocket and blocked(source.position,n.position):n.position=source.position+Vector3.UP
 var power=4.6 if rocket else 3.5 if source.boss or source.elite else .34 if pellet else .16
 var shot:Shot=records[n]
 shot.launch(aim,dir,ally,air,power,damage)
 shot.shooter=source if !ally else null
 shot.player_shot=source==player
 shot.wing_shot=source==wing
 if w2 and source==player and heavy and !rocket:shot.volley_id=w2.pellet_id
 shot.ammo="carrier" if air else "warhead" if rocket else "shell" if !ally else "light" if source==wing or chassis=="s" else "buck" if heavy else "ball"
 if wing_fire and !rocket:shot.ammo="buck" if team.code=="h" else "light" if team.code=="s" else "ball"
 if pellet and !rocket:
  # The new muzzle is further forward. Retain the original reach from the chassis.
  shot.life=(PELLET_RANGE-maxf(0.,(n.position-source.position).dot(dir)-1.40))/26.
 shots.append(shot)

var critical_time=0.
var critical_pos=Vector3.ZERO
var rear_hits=0
func rear(e,dir):
 dir.y=0.
 var facing=Vector3(sin(e.heading),0,cos(e.heading)) if e is Tank else e.global_basis.z.normalized()
 return dir.length_squared()>.0001 and facing.dot(dir.normalized())>=.5
func hit(e,damage,direction=Vector3.ZERO,power=0.,special=false,cause="direct",depth=0,projectile=null):
 if !e.alive:return
 if ops.step>=0 and ops.step<7:e.hp=e.max_hp
 var own_hit=cause not in ["lightning","collision","escort"] and (projectile==null or (!projectile.wing_shot and (projectile.player_shot or projectile.reflected)))
 if breakout.vulnerable(self,e):damage*=1.45
 var back=rear(e,direction)
 if back or (w2 and e==ace and w2.open>0.):damage*=1.5
 if back:
  if own_hit:
   critical_time=.55
   critical_pos=e.position+Vector3.UP*1.7
   rear_hits+=1
  power=maxf(1.5,power)
 if campaign:
  if own_hit and cause!="return":damage*=career.stats.atk
  if e.elite:
   damage*=1.-minf(.65,career.stats.armor*.8)
 # A visible frontal brace protects the windup. Rear strikes, heavy attacks
 # and actual reflected rounds still counter it from the very first frame.
 if campaign and projectile!=null and !back and power<2.8 and cause!="return":
  if breakout.leader==e and breakout.warning>0.:
   damage*=.285
  elif !e.truck and !e.boss and !e.elite and !breakout.vulnerable(self,e):
   # Late patrols field heavier frontal plates. Flank and heavy attacks bypass them.
   var front=Vector3(sin(e.heading),0.,cos(e.heading)) if e is Tank else e.global_basis.z.normalized()
   var plate=clampf(-front.dot(direction.normalized())*1.65,0.,1.)
   damage*=1.-.34*smoothstep(6.,15.,float(career.run.level))*plate
 if clock<e.reaction.brace_until:
  damage*=e.reaction.guard_hit(self,e,direction,back,power,cause,projectile)
 if ops.lab:damage*=1.+ops.tuning.attack
 if power>=2.8 or cause in ["direct","return","breach","escort"]:
  e.reaction.break_guard(self)
  e.guard=false
 # Ambient lightning can soften a moving key carrier but cannot itself
 # meet the half-HP objective. Player attacks and released trucks are unchanged.
 if cause=="lightning" and campaign and objective.index==12 and objective.carrying(e):
  damage=minf(damage,e.hp-e.max_hp*.5-.5)
  if damage<=0.:return
 if power>0.:impact(e,direction,power)
 e.hp-=damage
 if campaign:objective.struck(self,e,power,cause,projectile)
 # Only the direct hit of a support round contributes to suppression.
 # It cannot claim an automatic heavy/back break. Physical damage is unchanged.
 if own_hit and cause!="blast":
  if cause=="carrier":breakout.hit(self,e,damage*.65,false,0.)
  else:breakout.hit(self,e,damage,back,power)
 if w2 and e==ace and e.hp>0.:
  if !w2.phase and e.hp<=e.max_hp*.5:w2.phase_pending=true
  # Splash carries the pilot flag for the readout but is never a direct W2 counter.
  var precise=cause!="blast" and projectile!=null and !projectile.wing_shot and projectile.perfect_return and projectile.reflected and projectile.shooter==e and projectile.cannon_id==w2.serial and projectile.cannon_id>0
  var own=cause!="blast" and projectile.player_shot if projectile!=null else cause=="direct"
  w2.interrupt(self,e,back and own,precise)
 var tier=int(chain/10)
 chain+=3 if special else 2 if cause in ["warhead","carrier"] else 1
 if own_hit:
  hits+=1
  streak+=1
  streak_left=5. if campaign else 3.
  hit_mark=clock
  var milestone=streak%10==0
  if milestone or (power>=2.8 and clock-hit_burst>.28):
   hit_burst=clock
   hit_peak=milestone
  if milestone:mix.play_fx("chain",player.position,-14.)
 if int(chain/10)>tier and tier<6:
  burst(player.position+Vector3.UP,aqua,10+tier*2,.29)
 if practice.active:
  practice.record(self)
  if cause=="return":practice.returns+=1
 chain_time=5. if campaign else 3.
 if e is SD:e.flash=.38 if power>=2.8 else .15
 if e.hp<=0:
  kills+=1
  e.alive=false
  if practice.active:practice.down(self,e)
  else:mark_kill(e)
  if campaign:
   if e.boss:chain+=4
   career.reward(e,chain,special)
  if e.boss or e.elite:start_cut(e)
  else:
   e.visible=false
   floor_scars.stamp(field,e.position,1.89,.73)
   explosion(e.position+Vector3.UP*.65,.84,3)
  burst(e.position+Vector3.UP,Color("ff9324"),34,.73)
  mix.play_fx("blast",e.position,-6.)
  if (special or cause=="collision") and !cut_actor and depth<3:
   for other in foes:
    if other.alive and other.position.distance_squared_to(e.position)<8.41 and !blocked(e.position,other.position):
     hit(other,12.,other.position-e.position,2.,false,"collision",depth+1)
     if cut_actor:break
 elif power<2.8 and cause=="direct":
  burst(e.position+Vector3.UP,Color("ffc368"),6 if back else 3,.16)
  mix.play_fx("armor",e.position,-12. if back else -17.)
func wound(damage):
 if campaign and objective.secured_at>=0.:return
 if mode=="demo" or ops.step>=0:return
 if practice.active:practice.taken+=1
 if ops.lab:
  if ops.tuning.invulnerable:return
  damage*=1.-.2*ops.tuning.defense
 if campaign:
  damage*=career.hull.taken*(1.-career.stats.armor)
  objective.hit_player(damage)
 player.hp=maxf(0.,player.hp-damage)

# Reflect the existing projectile. Intercept the shooter's current course once,
# without homing through a turn or bypassing intervening cover.
func return_fire(s:Shot,at:Vector3):
 s.ally=true
 s.reflected=true
 s.orient=true
 s.dir=-s.dir
 s.target=null
 if !is_instance_valid(s.shooter) or !s.shooter.alive:return
 s.target=s.shooter
 var r:Vector3=s.target.position+Vector3.UP-at
 var velocity:Vector3=s.target.velocity
 var speed=19. if s.rocket else 26.
 var a=speed*speed-velocity.length_squared()
 var b=r.dot(velocity)
 var time=clampf((b+sqrt(b*b+a*r.length_squared()))/a,0.,.7) if a>.001 else 0.
 var forward=r+velocity*time
 if forward.length_squared()>.00001:s.dir=forward.normalized()

func update_shots(d):
 for i in range(shots.size()-1,-1,-1):
  var s:Shot=shots[i]
  var n=s.node
  var flight_dt=minf(d,s.life)
  s.life-=d
  s.age+=d
  s.trail-=d
  if s.rocket:
   if not is_instance_valid(s.target) or not s.target.alive:s.target=nearest(n.position)
   n.jet(s.age)
   if s.target and (s.air or s.age>.105):
    var aim=s.target.position+Vector3.UP+s.target.velocity*.04
    s.dir=s.dir.lerp((aim-n.position).normalized(),minf(1.,d*(12. if s.age<.28 else 22.))).normalized()
   if s.trail<=0:
    s.trail=.048
    burst(n.position-s.dir*(.96 if s.air else .53),Color("c5d5de"),3,.24)
  var before=n.position
  n.position+=s.dir*(lerpf(7.,19.,smoothstep(0.,.38,s.age)) if s.rocket else 26. if s.ally else hostile_speed())*flight_dt
  # Only homing missiles change heading in flight. Parrying reorients on the next tick.
  if s.rocket or s.orient:
   if !s.rocket:n.scale=Vector3(2.1,2.1,5.) if s.ammo=="breach" else Vector3(.98,.98,4.5) if s.ally else Vector3(1.95,1.95,3.4)
   if w1_live and !s.rocket and s.ammo!="breach":
    n.scale=Vector3(1.45,1.45,6.8) if s.ally else Vector3(2.3,2.3,5.6)
   if s.reflected and !s.rocket:n.scale=Vector3(2.1,2.1,7.6)
   if absf(s.dir.y)<.999:n.look_at(n.position+s.dir)
   s.orient=false
  var dead=s.life<=0
  var surface=field.surface(before,n.position)
  var blade=surface==null and !s.ally and !s.rocket and blade_intercepts(before,n.position)
  var screen=0
  if surface==null and !s.ally and !blade and team.enabled:
   var own_guard=player.guard and Geometry3D.get_closest_point_to_segment(player.position+Vector3.UP,before,n.position).distance_squared_to(player.position+Vector3.UP)<1.1025
   if !own_guard:screen=team.screen(self,s,before,n.position)
  if surface!=null:
   detonate(s,surface,true)
   dead=true
  elif screen!=0:dead=screen==1
  elif s.ally:
   for e in foes:
    if not e.alive:continue
    var center=e.position+Vector3.UP
    if Geometry3D.get_closest_point_to_segment(center,before,n.position).distance_to(center)<(.98 if e is SD else .81):
     ops.scored(s)
     if w2 and s.ammo=="buck" and s.player_shot and s.volley_id==w2.pellet_id and e.position.distance_to(player.position)<=4.5:
      w2.accent(self,n.position,false)
     hit(e,s.damage,s.dir,s.power,s.reflected or (s.ammo=="breach" and s.power>5.),"return" if s.reflected else s.ammo,0,s)
     if s.ammo=="breach" and s.power>5.:
      e.stagger=1.5 if e.boss else .44
      if e.boss:e.impulse=Vector3.ZERO
     detonate(s,n.position,false,e)
     dead=true
     break
  elif blade:
   deflections+=1
   burst(n.position,Color("98faff"),7,.24)
   mix.play_fx("cut",n.position,-13.,1.15)
   dead=true
  elif campaign and !team.enabled and wing and wing.visible and n.position.distance_to(wing.position+Vector3.UP*.71)<.61:
   detonate(s,n.position)
   wing.hp-=s.damage
   if wing.hp<=0:
    wing.hide()
    wing.respawn=8.
    announce("僚机离线  /  8 秒后重返")
   dead=true
  elif (Geometry3D.get_closest_point_to_segment(player.position+Vector3.UP,before,n.position) if player.guard else n.position).distance_squared_to(player.position+Vector3.UP)<1.1025:
   if player.guard:
    var entry=Geometry3D.segment_intersects_sphere(before,n.position,player.position+Vector3.UP,1.05)
    if !entry.is_empty():n.position=entry[0]
    var perfect=guard_time<=(career.hull.shield.perfect if campaign else .39)
    parries+=1
    if campaign:objective.on_parry(self)
    breakout.crack(self,s.shooter,true)
    if perfect:
     parry_bonus()
     s.perfect_return=true
     if practice.active:practice.perfect+=1
     if w2:w2.accent(self,n.position,true)
    if campaign:career.run.score+=30
    return_fire(s,n.position)
    s.damage=42. if perfect else s.damage*(.75 if heavy else 2.)
    s.power=4.6
    s.life=2.
    if !s.rocket:n.material_override=tracer_return
    burst(n.position,Color("62edff"),16,.43)
    mix.play_fx("parry",player.position,-6.)
   else:
    if grace<=0.:
     wound(s.damage)
     impact(player,s.dir,s.power)
     player.flash=.39 if s.power>2. else .18
     hurt=1.
     grace=.19
     mix.play_fx("damage",player.position,-6.)
    detonate(s,n.position)
    dead=true
  if dead:
   recycle_shot(n)
   shots.remove_at(i)
   if cut_actor!=null:break


func airstrike(dt):
 if w2 and w2.open>0.:return
 var live_boss=is_instance_valid(ace) and ace.alive
 if !live_boss and !(campaign and objective.index==7 and !danger.is_empty()):
  danger.clear()
  return
 bombard-=dt
 if live_boss and bombard<=0. and (!w2 or (w2.wind<=0. and w2.waiting>1.42)):
  bombard=3.7 if ace.hp>ace.max_hp*.5 else 2.75
  var at=player.position
  danger.append({"at":at,"life":1.4,"radius":2.32})
  if ace.hp<ace.max_hp*.5:
   var axis=Vector3.RIGHT if int(clock)%2==0 else Vector3.BACK
   for sign_x in [-1.,1.]:
    danger.append({"at":at+axis*3.85*sign_x,"life":1.4,"radius":1.76})
  mix.play_fx("alarm",player.position,-9.)
  announce("重炮预警    /    离开红圈")
 for i in range(danger.size()-1,-1,-1):
  var q=danger[i]
  q.life-=dt
  if q.life>0:continue
  floor_scars.stamp(field,q.at,2.55,.72)
  explosion(q.at+Vector3.UP*.43,1.32,4)
  burst(q.at+Vector3.UP*.2,Color("ff742b"),48,.85)
  mix.play_fx("blast",q.at,-3.)
  if q.at.distance_to(player.position)<q.radius:
   hurt=1.
   player.flash=1.
   wound(18. if !live_boss else 54.)
   impact(player,player.position-q.at,6.2)
  danger.remove_at(i)

var shutting_down=false
func _notification(what):
 if what==NOTIFICATION_WM_CLOSE_REQUEST or what==NOTIFICATION_WM_GO_BACK_REQUEST:
  if shutting_down:return
  if what==NOTIFICATION_WM_GO_BACK_REQUEST and mode=="atlas":
   sorties.back(self)
   return
  if what==NOTIFICATION_WM_GO_BACK_REQUEST and mode in ["guide","assist","slots","map","lab"]:
   ops.back()
   return
  if what==NOTIFICATION_WM_GO_BACK_REQUEST and pad.setup:
   pad.select("close")
   return
  if what==NOTIFICATION_WM_GO_BACK_REQUEST and mode!="hangar":
   if mode in ["battle","demo"]:operate("pause",true)
   else:hangar()
   return
  shutting_down=true
  set_process(false)
  set_process_input(false)
  hud.visible=false
  mix.queue_free()
  await get_tree().create_timer(.14).timeout
  get_tree().quit()

# Short pooled flashes. One sound per material/round gate even when nine
# pellets land together. Reserve large fire sprites for lethal hits/cut-ins.
const AMMO={
 "light":[.105,3,.105,"b2edff",-18.,.072],
 "ball":[.153,5,.148,"ffd584",-16.,.086],
 "buck":[.121,4,.164,"ffad5d",-13.,.155],
 "warhead":[.38,13,.29,"ff9946",-13.,.105],
 "carrier":[.59,18,.37,"ffe28a",-11.,.178],
 "return":[.235,10,.24,"58eeff",-13.,.113],
 "breach":[.33,11,.265,"ffb842",-14.,.16],
 "shell":[.202,7,.19,"ff8352",-16.,.11]}
var last_impacts={}
var impact_total=0
var last_impact=""
func detonate(s,at,terrain=false,victim=null):
 var key="return" if s.reflected else s.ammo
 var q=AMMO[key]
 var pos=at-s.dir*.075
 var stamp=last_impacts.get(key,-10.)
 var sound=clock-stamp>=q[5]
 impact_total+=1
 last_impact=key+("_wall" if terrain else "_armor")
 if sound:
  last_impacts[key]=clock
  mix.play_fx("tap_"+key,pos,q[4]-(2. if terrain else 0.),.88 if terrain else 1.)
  if terrain:mix.play_fx("tap_wall",pos,-19.,1.05)
 if sound and terrain and (s.rocket or key=="breach"):
  floor_scars.stamp(field,pos,1.95 if s.air else 1.17,.56)
 if !sound and key=="buck" and effects.size()>18:return
 if fire_pool.size()>8 and (key!="buck" or sound or fire_pool.size()>13):
  explosion(pos,q[0]*(.87 if terrain else 1.),2 if s.rocket else 1)
 burst(pos,Color("d6be99") if terrain and !s.rocket and !s.reflected else Color(q[3]),q[1],q[2])
 if (s.rocket or key=="breach") and !cut_actor:
  var reach=2.65 if s.air else 2.38*Tables.HULLS[Career.TYPES[chassis]].blast if key=="breach" else 1.98
  for e in foes:
   if !e.alive or e==victim:continue
   var delta=e.position+Vector3.UP-pos
   var dist=delta.length()
   if dist>=reach or blocked(pos,e.position):continue
   hit(e,s.damage*(1.-dist/reach)*.68,delta,1.2,false,"blast",0,s)
   if cut_actor:break

