extends "res://scripts/interface.gd"
const Field=preload("res://scripts/field.gd")
const Collision=preload("res://scripts/collision.gd")
const Rocket=preload("res://scripts/ordnance.gd")
const Truck=preload("res://scripts/truck.gd")
var dock
var field
var sunlight
var idle_rockets=[]
var carrier_rockets=[]
var scan=0.
var threat=0.
var kick=0.
var last_contact=-100.
var last_stage=-1
var last_pick=""
var pickup_time=0.
var dust_timer=0.
func init_world():
 environment_scene()
 for n in get_children():
  if n is DirectionalLight3D and n.shadow_enabled:sunlight=n
 dock=Field.new()
 add_child(dock)
 dock.build(-1)
 dock.build_grid()
 dock.shuffle_cover()
 field=dock
 set_field(-1)
 for i in 36:
  var rocket=Rocket.new()
  add_child(rocket)
  rocket.build(self,i>=24)
  rocket.hide()
  if rocket.carrier:carrier_rockets.append(rocket)
  else:idle_rockets.append(rocket)
var fields={}
func set_field(index,display=false,route=-1):
 var id=route if route>=7 else index
 if field.sector_id()!=id:
  field.hide()
  if index<0:field=dock
  else:
   if !fields.has(id):
    # Seven original maps are prewarmed. Keep just one expansion mesh resident.
    if id>=7:
     for old in fields.keys():
      if old>=7:
       fields[old].queue_free()
       fields.erase(old)
    var scene=Field.new()
    add_child(scene)
    scene.build(index,route)
    scene.build_grid()
    scene.shuffle_cover()
    fields[id]=scene
   field=fields[id]
  field.show()
 obstacles=field.obstacles
 blockers=field.blockers
 apply_atmosphere(index,display)

# Harbor, then seven campaign skies. Flash energy derives from the same table.
# Zenith, horizon, key, power, Euler, fill, power, ambient, power, fog, density, cloud, halo, prop_dark, combat_rim, rim_tint.
const WEATHER_LIGHT=[
 ["2569b8","a4cde2","fff0d4",1.06,Vector3(-49,-38,0),"96ccf0",.44,"a8cee2",.42,"9fc7d9",.0020,.56,.24,.94,.18,"cceaff"],
 ["3d7ab5","d8b88e","ffdaa0",1.14,Vector3(-34,-52,0),"92bddc",.40,"ccb79a",.40,"d6b68c",.0046,.38,.28,.94,.20,"ffe6c4"],
 ["2e6b9e","a2bea9","fff1d4",.98,Vector3(-50,-32,0),"8ec2a8",.42,"96b8a4",.38,"9ebaa8",.0026,.54,.20,.90,.20,"d4eedc"],
 ["2d4052","788d9e","c6d8e8",.88,Vector3(-56,-25,0),"7594b0",.46,"7a90a2",.44,"788d9e",.0044,.80,.08,.76,.32,"c2def5"],
 ["364266","c99474","ffbe7d",1.08,Vector3(-28,-60,0),"86a4cf",.42,"b59a8c",.38,"c89474",.0042,.52,.34,.82,.34,"ffd9b0"],
 ["4976a4","bed3e3","eef5ff",.94,Vector3(-44,-40,0),"8fb8df",.44,"b0c9df",.40,"bdd2e2",.0036,.48,.18,.90,.22,"ddeeff"],
 ["0d1729","2a4164","9cc0f5",1.04,Vector3(-48,-34,0),"8eaad0",.70,"8898b2",.82,"283d5a",.0040,.46,.14,.90,.72,"a8d4ff"],
 ["241c24","683d33","ffa870",1.10,Vector3(-40,-45,0),"9ab8d4",.68,"94888e",.58,"5e3830",.0042,.58,.24,.92,.74,"b5d8f0"]]
var cur_hangar_rim:float=0.
var cur_combat_rim:float=0.
var cur_rim_tint:Color=Color("cceaff")
func sync_weapon_rim():
 var wp=preload("res://scripts/batch.gd").hard_paint
 if wp:
  wp.set_shader_parameter("hangar_rim",cur_hangar_rim)
  wp.set_shader_parameter("combat_rim",cur_combat_rim)
  wp.set_shader_parameter("rim_tint",cur_rim_tint)
func sync_unit_rim(u):
 if !is_instance_valid(u):return
 if u.has_method("apply_rim"):
  var reflection=Vector3.ZERO
  if field:
   match field.zone:
    4:reflection=Vector3(.036,.065,.105)
    5:reflection=Vector3(.016,.041,.09)
    6:reflection=Vector3(.15,.041,.009)
  if u.get_script()==preload("res://scripts/sd.gd"):u.apply_rim(cur_hangar_rim,cur_combat_rim,cur_rim_tint,reflection)
  else:u.apply_rim(cur_hangar_rim,cur_combat_rim,cur_rim_tint)
# Local to this world. Only two immutable harbor skies plus the normal campaign sky.
var harbor_skies:Dictionary={}
var mission_sky:Sky
func select_sky(index:int,display:bool)->bool:
 var env=world_env.environment
 if mission_sky==null:mission_sky=env.sky
 var chosen:Sky=mission_sky
 var configure=true
 if index<0:
  if harbor_skies.has(display):
   chosen=harbor_skies[display]
   configure=false
  else:
   chosen=Sky.new()
   chosen.radiance_size=mission_sky.radiance_size
   chosen.sky_material=ShaderMaterial.new()
   chosen.sky_material.shader=mission_sky.sky_material.shader
   harbor_skies[display]=chosen
 if env.sky!=chosen:env.sky=chosen
 sky_mat=chosen.sky_material
 return configure

func apply_atmosphere(index,display):
 var t=WEATHER_LIGHT[index+1]
 var env=world_env.environment
 var horizon=Color(t[1])
 var key=Color(t[2])
 sunlight.light_color=key
 sunlight.rotation_degrees=Vector3(-42,-32,0) if display else t[4]
 sunlight.light_energy=1.12 if display else t[3]
 fill_light.light_color=Color(t[5])
 fill_light.light_energy=.44 if display else t[6]
 env.ambient_light_color=Color(t[7])
 env.ambient_light_energy=t[8]
 env.fog_light_color=Color(t[9])
 env.fog_density=.0013 if display else t[10]
 # A stable sky per harbor lighting setup keeps the same radiance on re-entry.
 if select_sky(index,display):
  sky_mat.set_shader_parameter("zenith_color",Color(t[0]))
  sky_mat.set_shader_parameter("horizon_color",horizon)
  sky_mat.set_shader_parameter("ground_color",horizon.darkened(.60))
  sky_mat.set_shader_parameter("cloud_shadow_color",horizon.lerp(Color(t[0]),.38))
  sky_mat.set_shader_parameter("cloud_color",horizon.lerp(key,.16 if index==5 else .37 if index in [2,6] else .66))
  sky_mat.set_shader_parameter("sun_color",key)
  sky_mat.set_shader_parameter("sun_dir",sunlight.global_basis.z.normalized())
  sky_mat.set_shader_parameter("cloud_density",t[11])
  sky_mat.set_shader_parameter("sun_glow_strength",t[12])
 dock.deck_paint.set_shader_parameter("hangar_polish",1. if display else 0.)
 cur_hangar_rim=1. if display else 0.
 cur_combat_rim=0. if display else t[14]
 cur_rim_tint=Color("d8efff") if display else Color(t[15])
 sync_weapon_rim()
 var units=[player,wing]+foes
 var sr=get("showroom")
 if sr is Dictionary:units.append_array(sr.values())
 for u in units:sync_unit_rim(u)
 var prop_tint=Color("c4d6f5") if index==5 else Color("e0d4d8") if index==6 else Color("f5e0cc") if index==3 else Color("cedbe6") if index==2 else Color.WHITE
 for pm in field.prop_materials:
  pm.set_shader_parameter("scene_dark_scale",t[13])
  pm.set_shader_parameter("scene_tint",prop_tint)
func drive(u,delta,radius):
 var rate=6.4
 u.stagger=maxf(0.,u.stagger-delta)
 u.contact_lock=maxf(0.,u.contact_lock-delta)
 var decay=exp(-rate*delta)
 var motor=u.velocity*(.23 if u.stagger>0 else 1.)
 var move=motor*delta*field.drag_at(u.position)+u.impulse*(1.-decay)/rate
 var before=u.position
 var incoming=u.impulse.length()
 game.place(u,move,radius)
 u.impulse*=decay
 for axis in [0,2]:
  if absf(u.position[axis]-before[axis]-move[axis])>.001:
   if u!=player and u.alive and incoming>5. and absf(u.impulse[axis])>3.4 and !game.cut_actor:
    game.hit(u,8.,Vector3.ZERO,0.,false,"collision")
    incoming=0.
   u.impulse[axis]=0.
func impact(u,dir,power):
 dir.y=0.
 var braced=.32 if u.guard else 1.
 u.impulse=(u.impulse+dir.normalized()*power*braced/u.mass).limit_length(11.)
 if power>=2.8 and u.contact_lock<=0.:
  u.contact_lock=.23
  u.stagger=.068*braced
  if u==player:kick=.105*braced
  mix.play_fx("heavy",u.position,-9.)
  burst(u.position+Vector3.UP,Color("ffae53"),15,.37)
func contact(e):
 var n=e.position-player.position
 var gap=1.93 if e.commander else 1.71
 if e.boss:gap=2.26
 var d=n.length()
 if d>=gap:return
 n=n/d if d>.0001 else Vector3.RIGHT
 var j=Collision.resolve(player,e,n)
 # Resolve overlap in inverse mass proportions. Transfer any blocked correction.
 var a=player.position
 game.place(player,-n*(gap-d)*e.mass/(e.mass+player.mass),.79)
 game.place(e,n*(gap-d-(a-player.position).dot(n)),.64)
 game.place(player,-n*maxf(0.,gap-(e.position-player.position).dot(n)),.79)
 if j>1.54 and e.contact_lock<=0 and player.contact_lock<=0:
  player.contact_lock=.22
  e.contact_lock=.32
  var pushing=player.velocity.dot(n)>-e.velocity.dot(n)
  if pushing:e.stagger=.09
  else:player.stagger=.075 if not player.guard else .026
  kick=clampf(j*.018,.043,.145)
  mix.play_fx("heavy",player.position,-7.)
  burst((player.position+e.position)*.5+Vector3.UP*.78,Color("ffd476"),15,.36)
  if pushing and player.boost>.2 and !player.bashing:
   game.hit(e,minf(58.,j*6.),Vector3.ZERO,0.,true)
   if e.alive and game.shell_cd<=0.:
    game.breach_left=.34
    game.breach_foe=e
    e.stagger=.42
  elif !pushing and !player.guard and game.grace<=0:
   game.wound(minf(17.,j*2.3))
   game.grace=.24
func new_campaign(show_briefing=false):
 career.run.hull=chassis
 career.deploy()
 last_stage=career.run.level
 game.begin(false,true)
 if show_briefing:
  panel_age=0.
  mode="briefing"
  sync_actions()
  hud.queue_redraw()
func prepare_campaign():
 player.max_hp=career.stats.hp
 player.hp=player.max_hp
 scan=0.
 threat=0.
 pickup_time=0.
 strike_flash=0.
 if wing:
  wing.max_hp=team.health(game)
  wing.hp=wing.max_hp
 
var remaining=0
var sector_count=0
var sectors=[]
var live_by_sector=[]
var boss_pending=false
var duel=false
var rally=Vector3.ZERO
var patrol_seed=0
var strike_flash=0.
var bolt=Vector3.ZERO
var patrol_rng=RandomNumberGenerator.new()
const ANCHORS=[Vector2(0,-.14),Vector2(-.63,-.54),Vector2(0,-.72),Vector2(.64,-.52),Vector2(.72,.09),Vector2(.55,.62),Vector2(-.02,.72),Vector2(-.62,.52),Vector2(-.73,-.03)]
func station(at:Vector2,avoid:float,boss=false):
 for i in 240:
  var p=at+Vector2.from_angle(i*2.4)*sqrt(i)*.87
  if !field.open(p,1.65 if boss else 1.24):continue
  var v=Vector3(p.x,0,p.y)
  if v.distance_to(player.position)<avoid:continue
  if boss and (v.distance_to(player.position)>13. or game.blocked(v,player.position)):continue
  var free=true
  for other in foes:
   if other.alive and other.position.distance_squared_to(v)<7.84:
    free=false
    break
  if free:return v
 # A legal central cell always exists. Boss can arrive behind cover near a corner.
 for i in 360:
  var p=Vector2(player.position.x,player.position.z)+Vector2.from_angle(i*2.4)*(8.+i%8)
  if field.open(p,1.65):return Vector3(p.x,0,p.y)
 return Vector3(-1,0,3)
func deploy_unit(kind,at,index,elite=false,boss=false):
 var u=game.unit(kind,false,at,1.53 if boss and campaign and kind!="type_h" else 1.16 if boss else 1.08 if elite else .94,false)
 game.reserves.append(u)
 u.home=at
 u.reaction.arm(foes.size())
 u.elite=elite
 u.boss=boss
 u.mass=2.9 if boss else career.hull.move.mass if elite and campaign else .69 if u.truck else 1.18
 if campaign:
  var level=career.cfg
  # Keep the original default-difficulty mirror duel. Use the same relative
  # difficulty ramp as tanks and bosses, without multiplying pilot upgrades twice.
  if elite:
   var difficulty_ratio=career.dm.hp/Tables.DIFFS[1].hp
   u.max_hp=roundi(career.stats.hp*.8*difficulty_ratio)
  else:
   u.max_hp=(level.bossHp if boss else (38 if u.truck else 62)*level.hp)*career.dm.hp*(1.+.65*career.run.cycle)
 else:u.max_hp=725. if boss else 236. if elite else 127.+index*3.
 u.hp=u.max_hp
 u.volley=0
 u.rotation.y=atan2(player.position.x-at.x,player.position.z-at.z)
 if u.unit_type=="red_tank":u.heading=u.rotation.y
 u.fire_clock=1.35 if boss or elite else .75+foes.size()%4*.19
 u.visible=at.distance_squared_to(player.position)<625.
 foes.append(u)
 sectors.append(index)
 remaining+=1
 return u
func deploy_sectors():
 remaining=0
 duel=false
 boss_pending=true
 sectors.clear()
 live_by_sector.clear()
 patrol_seed=randi()
 patrol_rng.seed=patrol_seed
 var count=career.cfg.quota-1 if campaign else 9
 sector_count=9 if campaign else 5
 var order=[0,1,3,5,7,2,4,6,8]
 live_by_sector.resize(sector_count)
 live_by_sector.fill(0)
 var positions=[]
 for i in sector_count:
  var point=ANCHORS[order[i]]*field.bounds
  if i>0:point+=Vector2(patrol_rng.randf_range(-2.,2.),patrol_rng.randf_range(-2.,2.))
  positions.append(point)
 for i in count:
  var k=i%sector_count
  var rank=int(i/sector_count)
  var goal=positions[k]
  if rank>0:
   var flank=1 if rank%2 else -1
   var offset=Vector2(flank*3.4,1.9 if k%3==0 else 0.) if rank<3 else Vector2(0,-3.8)
   if k%3==2:offset=Vector2(flank*3.3,flank*2.2) if rank<3 else Vector2(-3.3,2.2)
   goal+=offset.rotated((positions[k]-Vector2(0,3)).angle()+PI*.5)
  var at=station(goal,5.8)
  var elite=i==sector_count-1
  var kind=(frame_spec[0] if campaign else "type_s") if elite else "truck" if campaign and i%3==2 else "red_tank"
  deploy_unit(kind,at,k,elite)
  live_by_sector[k]+=1
 wave=1
 if !campaign:game.announce("分区清扫    /    首领最后入场")
 mix.play_fx("alarm",player.position,-15.)
func boss_warning():
 boss_pending=false
 game.next_wave=2.15
 var pivot=Vector2(player.position.x,player.position.z)
 var goal=pivot+pivot.direction_to(Vector2(0,-5))*9.
 rally=station(goal,7.,true)
 game.announce("首领接近    /    注意雷达警标")
 mix.play_fx("alarm",player.position,-10.)
 for shot in game.shots:game.recycle_shot(shot.node)
 game.shots.clear()
 game.queue.clear()
 team.salvo=0
 team.charge=0.
func boss_arrives():
 var kind=("truck" if career.cfg.boss=="truck" else "red_tank") if campaign else "type_h"
 if player.position.distance_to(rally)<5. or player.position.distance_to(rally)>15.:
  rally=station(Vector2(player.position.x,player.position.z)*.7,7.,true)
 if campaign and objective.index in [6,15] and w2_enabled:
  kind="type_h"
  w2=preload("res://scripts/week2.gd").new()
  w2.schedule(game)
  mix.duel_audio=true
 game.ace=deploy_unit(kind,rally,-1,false,true)
 game.bombard=2.4
 wave=3
 game.announce("首领    /    "+boss_name())
 mix.play_fx("alarm",player.position,-12.)
func mark_kill(e):
 remaining-=1
 if e.boss:return
 var k=sectors[foes.find(e)]
 live_by_sector[k]-=1
 if live_by_sector[k]==0:
  if !campaign:player.hp=minf(player.max_hp,player.hp+15.)
  game.announce("区域肃清   %02d / %02d"%[live_by_sector.count(0),sector_count])
 if wave<3 and kills>=int((career.cfg.quota if campaign else 10)/2):wave=2
func update_duel(on):
 if duel==on:return
 duel=on
 if wing:wing.visible=!duel and wing.respawn<=0.
 if on:game.announce("精英接战    /    僚机撤离")
 elif wing:game.announce("僚机归队")
func boss_name():
 if w2:return "赤潮重装"
 return ("突袭指挥车" if career.cfg.boss=="truck" else "要塞重坦") if campaign else "赤潮重装"
func field_tick(d):
 if field.zone in [2,5]:
  strike_flash=maxf(0.,strike_flash-d)
  var phase=fmod(game.clock,9.35)
  if objective.index!=10 and phase>=9.18 and phase-d<9.18 and target and target.alive:
   strike_flash=.21
   bolt=target.position
   mix.play_fx("blast",bolt,-14.,.58)
   burst(bolt+Vector3.UP,aqua,13,.22)
   if !target.boss and randf()<.6:game.hit(target,25.,Vector3.ZERO,0.,false,"lightning")
  sunlight.light_energy=WEATHER_LIGHT[field.zone+1][3]+(.75 if phase>9.18 and phase<9.28 else 0.)
 if field.zone==0 and player.velocity.length()>2.:
  dust_timer-=d
  if dust_timer<=0.:
   burst(player.position,Color("bb9564"),4,.27)
   dust_timer=.12
 pickup_time-=d
 for i in range(career.drops.size()-1,-1,-1):
  var q=career.drops[i]
  q.life-=d
  var dist=q.at.distance_to(player.position)
  if dist<3.8 or game.next_wave>0:q.at=q.at.move_toward(player.position,d*16.)
  if dist<1.25:
   career.collect(q)
   player.max_hp=career.stats.hp
   if q.kind=="heal":player.hp=minf(player.hp+16.,player.max_hp)
   last_pick="修理包 +16" if q.kind=="heal" else "强化部件 +%d"%q.n if q.kind=="part" else Tables.eqNames[q.kind]+" +1"
   pickup_time=1.3
   mix.play_fx("lock",player.position,-17.)
   career.drops.remove_at(i)
  elif q.life<=0:career.drops.remove_at(i)
func partner(d):
 if !wing or duel:return
 if wing.respawn>0:
  wing.respawn-=d
  if wing.respawn<=0:
   wing.show()
   wing.hp=roundi(wing.max_hp*.5)
   wing.position=player.position
  return
 var u=career.run.up
 threat-=d
 scan-=d
 for i in range(game.shots.size()-1,-1,-1):
  var s=game.shots[i]
  if s.ally:continue
  var at=s.node.position
  var dist=at.distance_to(player.position)
  if dist<5.13:threat=.8
  if career.run.wing!=2 and scan<=0. and dist<4.2 and at.distance_to(wing.position)<(70+4*u.intercept)*.0466:
   burst(at,aqua,6,.19)
   game.recycle_shot(s.node)
   game.shots.remove_at(i)
   scan=.4
 var wanted=player.position+Vector3(-1.72,0,1.35)
 if target and (career.run.wing==2 or (career.run.wing==0 and threat<=0.)):
  wanted=target.position+(player.position-target.position).normalized()*3.3
 if game.blocked(wing.position,wanted):wanted=game.waypoint_for(wing,wanted,.61,d)
 wing.velocity=((wanted-wing.position)*5).limit_length(7.)
 game.place(wing,wing.velocity*d,.47)
 wing.rotation.y=player.rotation.y
 wing.pose(d)
 wing.fire_clock-=d
 if target and wing.fire_clock<=0 and wing.position.distance_to(target.position)<11.2 and !game.blocked(wing.position,target.position):
  wing.fire_clock=.16/(1.+.08*u.rate)
  if wing.has_method("fire"):wing.fire()
  game.shoot(wing,target,false,true)
