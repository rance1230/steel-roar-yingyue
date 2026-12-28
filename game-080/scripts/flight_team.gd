extends RefCounted
# One independent pilot. Never keep a reference back to the game or reuse the
# player's input buffer, hit counter, missile queue, hitstop or ability clocks.
const FRONT=0
const COVER=1
const ADAPT=2
const MODE_NAMES=[["前锋","防守","均衡"],["Vanguard","Cover","Auto"],["先鋒","護衛","均衡"]]
const HULL_NAMES=[["机兵","装甲车","支援战机","单机","影月 SD","影月 H","影月 S"],["Scout","Tank","Fighter","Solo","SD","H","S"],["機兵","装甲車","支援機","単機","影月 SD","影月 H","影月 S"]]
const ROSTER=[0,4,5,6,1,2,3]
const KINDS=["type_s","blue_tank","wing-fighter","","type_b","type_h","type_s"]
const CODES=["","","","","b","h","s"]
const DEFAULTS=[ADAPT,COVER,FRONT,ADAPT,ADAPT,ADAPT,ADAPT]
const HUD_COLOR=[Color("ffaf64"),Color("62dafe"),Color("95fbc2")]
const STRIKE_TIME=[.345,.75,1.14,1.66]
const REACH=[3.19,3.26,3.52,2.66]
const ARC=[.27,.11,.76,.61]
const FORCE=[.46,.64,1.19,11.]
const DAMAGE=[32.,29.,42.,59.]
const HOLD=[.047,.052,.071,.102]
const STAGGER=[.13,.14,.19,.24]
var config_path="user://sd-escort.cfg"
var choice=-1
var command=-1
var slot=0
var call=ADAPT
var role=COVER
var enabled=false
var mech=false
var code=""
var spec=[]
var kit={}
var patrol=0.
var evaluate=0.
var sense=0.
var pursuit=0.
var incoming=0.
var shield_left=0.
var shield_wait=0.
var shield_age=0.
var counter=0.
var charge=0.
var cooldown=0.
var salvo=0
var gap=0.
var fuel=100.
var boosting=false
var sword_wait=0.
var stop=0.
var roll=0.
var point=Vector3.ZERO
var threat_line=Vector3.ZERO
var priority
var mark
var second
var shots=0
var rockets=0
var deflected=0
var guarded=0
var lured=0
var strikes=0
var rushes=0
var bash_axis=Vector3.ZERO
var recovers=0
var order_changes=0
var role_changes=0
func read_prefs(g):
 if !g.career.writable or !FileAccess.file_exists(config_path):return
 var cf=ConfigFile.new()
 if cf.load(config_path)!=OK:return
 var hull=cf.get_value("wing","hull",-1)
 var order=cf.get_value("wing","order",-1)
 if typeof(hull)==TYPE_INT and hull>=-1 and hull<KINDS.size():choice=hull
 if typeof(order)==TYPE_INT and order>=-1 and order<=ADAPT:command=order
func remember(g):
 if !g.career.writable:return
 var cf=ConfigFile.new()
 cf.set_value("wing","hull",choice)
 cf.set_value("wing","order",command)
 if cf.save(config_path+".new")==OK:DirAccess.rename_absolute(config_path+".new",config_path)
func selected(g,mission):
 if choice>=0:return choice
 return g.career.run.wing if mission else g.wing_index
func name_for(g,k):return HULL_NAMES[g.ops.prefs.language][k]
func order_name(g):return MODE_NAMES[g.ops.prefs.language][call]
func select(g,id):
 if id<0 or id>=KINDS.size():return
 choice=id
 remember(g)
 g.mix.play_fx("lock",g.player.position,-14.)
 g.hud.queue_redraw()
func cycle_hull(g,mission):
 var i=ROSTER.find(selected(g,mission))
 select(g,ROSTER[(i+1)%ROSTER.size()])
func issue(g):
 if !g.wing or g.practice.active or g.ops.step>=0:return
 call=(call+1)%3
 command=call
 enabled=true
 evaluate=0.
 pursuit=0.
 sense=0.
 order_changes+=1
 choose_role(g)
 remember(g)
 g.mix.play_fx("lock",g.player.position,-15.,[1.13,.92,1.02][call])
 g.announce([["前锋  /  突入牵制","防守  /  拦截反击","均衡  /  自主应变"],["VANGUARD   /   Draw fire","COVER   /   Intercept","AUTO   /   Adapt"],["先鋒  /  前進","護衛  /  迎撃","均衡  /  自動"]][g.ops.prefs.language][call])
func reset():
 enabled=false
 mech=false
 slot=0
 role=COVER
 code=""
 spec=[]
 kit={}
 mark=null
 second=null
 priority=null

 patrol=0.
 evaluate=0.
 sense=0.
 pursuit=0.
 incoming=0.
 counter=0.
 shield_left=0.
 shield_wait=0.
 shield_age=0.
 cooldown=0.
 charge=0.
 salvo=0
 gap=0.
 sword_wait=0.
 stop=0.
 roll=0.
 fuel=100.
 boosting=false
 point=Vector3.ZERO
 threat_line=Vector3.ZERO
 shots=0
 rockets=0
 deflected=0
 guarded=0
 lured=0
 strikes=0
 rushes=0
 bash_axis=Vector3.ZERO
 recovers=0
 order_changes=0
 role_changes=0
func deploy(g):
 reset()
 slot=selected(g,g.campaign)
 if slot==3:return
 mech=slot>=4
 call=command if command>=0 else DEFAULTS[slot]
 enabled=mech or command>=0 or choice>=0
 role=FRONT if call==FRONT else COVER
 code=CODES[slot]
 var w=g.unit(KINDS[slot],true,g.player.position,.78 if mech else .55 if slot==0 else .73)
 g.wing=w
 if mech:
  spec=g.FRAMES[code]
  kit=g.Tables.HULLS[g.Career.TYPES[code]]
  w.mass=kit.move.mass
  w.max_hp=spec[2]
  w.hp=w.max_hp
  w.flight=0.
  w.axis=Vector3.BACK
  w.pose(0.)
 g.place(w,Vector3(-1.85,0,1.35),.59 if mech else .47)
 point=w.position
func health(g):
 if mech:return roundi(100.*kit.hp*(1.+.08*g.career.run.up.health))
 return roundi(g.player.max_hp*legacy(g).hp*(1.+.08*g.career.run.up.health))
func legacy(g):
 return g.Tables.WINGS[g.Career.PARTNERS[slot]] if slot<3 else g.career.wing
func power(g):
 return 1.+.1*g.career.run.up.firepower if g.campaign else 1.
func rate(g):
 return 1.+.08*g.career.run.up.rate if g.campaign else 1.
func gain(g,rocket):
 if !g.campaign:return 19. if rocket else spec[4]
 return (19.*kit.missile.blast*.8 if rocket else spec[4]*.71)*power(g)
func valid(e):
 return is_instance_valid(e) and e.alive
func available(g):
 return enabled and g.wing!=null and g.wing.visible and g.wing.respawn<=0. and !g.duel
func pick(g):
 if g.breakout.active(g):
  mark=g.breakout.mark
  second=null
  return
 var w=g.wing
 mark=null
 second=null
 var a=INF
 var b=INF
 for e in g.foes:
  if !e.alive:continue
  var d=w.position.distance_squared_to(e.position)
  if d>256. or (d>=b and e!=priority):continue
  if g.blocked(w.position,e.position):continue
  var score=d
  if e==priority and counter>0. and code!="s":score=-1.
  if score<a:
   second=mark
   b=a
   a=score
   mark=e
  elif score<b:
   b=score
   second=e
func choose_role(g):
 var next=call
 if call==ADAPT:
  var hurt=g.player.hp<=.44*g.player.max_hp or g.wing.hp<.27*g.wing.max_hp
  var sprint=valid(g.target) and g.player.position.distance_squared_to(g.target.position)>11.
  next=COVER if hurt or incoming>0. or !sprint else FRONT
 if role!=next:
  role=next
  role_changes+=1
  pursuit=0.
func decoy(g,e,i):
 if !available(g) or role!=FRONT or e.boss or e.elite or i%3==2:return false
 var delta=g.wing.position-g.player.position
 var lane=e.position-g.player.position
 if delta.length_squared()<.85 or delta.dot(lane)<=0.:return false
 var gap=e.position.distance_squared_to(g.wing.position)
 return gap<=12.8*12.8 and gap<lane.length_squared() and !g.blocked(e.position,g.wing.position)
func watch(g):
 var w=g.wing
 var urgency=INF
 var who=null
 var where=Vector3.ZERO
 var speed=g.hostile_speed()
 for s in g.shots:
  if s.ally:continue
  var at=s.node.position
  var p=g.player.position+Vector3.UP-at
  var delta=w.position+Vector3.UP*.82-at
  var dp=p.dot(s.dir)
  var dw=delta.dot(s.dir)
  var on_p=dp>0. and dp<8.4 and (p-s.dir*dp).length_squared()<2.5
  var on_w=dw>0. and dw<6.5 and (delta-s.dir*dw).length_squared()<1.8
  if !on_p and !on_w:continue
  var left=minf(dp if on_p else INF,dw if on_w else INF)/speed
  if left<urgency:
   urgency=left
   who=s.shooter
   where=Vector3(-s.dir.x,0.,-s.dir.z).normalized()
 if urgency==INF:return
 threat_line=where
 incoming=1.18
 if valid(who):priority=who
 if call==ADAPT and role!=COVER:choose_role(g)
 if shield_wait<=0. and (urgency<.25 if role==COVER else urgency<.13) and w.combo<=0. and roll<=0.:
  shield_left=kit.shield.dur if mech else .36
  shield_wait=shield_left+(kit.shield.cd if mech else .95)
  shield_age=0.
func follow(g,d):
 var w=g.wing
 var leader=g.player.position
 var contact=mark if valid(mark) else g.target
 patrol=fmod(patrol+d*(1.84 if role==COVER else 1.21),TAU)
 pursuit-=d
 if pursuit<=0.:
  pursuit=.045 if g.breakout.active(g) else .072
  var wanted=leader+Vector3(cos(patrol),0.,sin(patrol))*2.05
  if g.breakout.active(g):
   wanted=g.breakout.flank_point(g)
  elif g.breakout.warning>0. and g.breakout.valid(g.breakout.leader) and role!=COVER:
   wanted=g.breakout.flank_point(g,g.breakout.leader)
  elif g.campaign and g.objective.index in [10,13] and role!=COVER and valid(contact):
   # Patrol a clear side of the moving lift, instead of trailing the pilot.
   var axis=leader.direction_to(contact.position)
   var side=Vector3(-axis.z,0,axis.x)
   if side.dot(w.position-leader)<0.:side=-side
   wanted=leader+side*3.65+axis*2.1
  elif role==FRONT and valid(contact):
   var v=contact.position-leader
   var dist=v.length()
   var dir=v.normalized()
   var lateral=Vector3(-dir.z,0.,dir.x)
   var gap_to_target=2.02 if mech and sword_wait<=0. else 3.76 if code=="h" else 4.52
   wanted=leader+dir*clampf(dist-gap_to_target,1.05,7.8)+lateral*(.72 if dist<5. else 1.32)*sin(patrol)
  elif role==COVER and incoming>.62:
   wanted=leader+threat_line*1.7
  elif role==COVER and valid(contact):
   var front=(contact.position-leader).normalized()
   wanted=leader+front.rotated(Vector3.UP,sin(patrol)*1.24)*2.02
  if !g.field.open(Vector2(wanted.x,wanted.z),.65):
   wanted=leader+(wanted-leader).normalized()*1.31
   if !g.field.open(Vector2(wanted.x,wanted.z),.59):wanted=leader
  point=wanted
 var dest=point
 if g.blocked(w.position,dest):dest=g.waypoint_for(w,dest,.64,d)
 var v=dest-w.position
 var walking=spec[3]*1.13 if mech else 5.6
 var gap_to_leader=leader.distance_squared_to(w.position)
 var pursuing=g.breakout.active(g)
 if pursuing:
  boosting=fuel>1. and v.length_squared()>1.
 elif boosting:
  boosting=fuel>4. and (v.length_squared()>2.4 or gap_to_leader>76.)
 else:
  boosting=fuel>25. and (v.length_squared()>12. or gap_to_leader>80.)
 boosting=boosting and !w.guard and w.combo<=0. and roll<=0.
 fuel=clampf(fuel+((-17. if pursuing else -34.) if boosting else 19.)*d,0.,100.)
 w.boost=move_toward(w.boost,1. if boosting else 0.,d*8.)
 var speed=walking*(2.96 if boosting and pursuing else 2.1 if boosting else .62 if w.guard else 1.)
 var motor=(v*5.).limit_length(speed)
 var away=w.position-leader
 if away.length_squared()<2.15:motor+=away.normalized()*(1.5-away.length())*5.
 if w.combo>0.:motor*=.18
 if roll>0.:motor=w.flip_dir*(1.74/w.FLIP_TIME)
 if mech and w.bashing:motor=bash_axis*5.4 if w.combo_next==0 else Vector3.ZERO
 w.velocity=w.velocity.move_toward(motor,d*(56. if pursuing else 32.))
 if slot==2:w.position+=(dest-w.position).limit_length(8.*d)
 else:g.drive(w,d,.59 if mech else .47)
 var dir=w.velocity
 if valid(contact):dir=contact.position-w.position
 if w.guard and incoming>.51:dir=threat_line
 if dir.length_squared()>.001 and roll<=0. and !(mech and w.bashing):
  w.rotation.y=lerp_angle(w.rotation.y,atan2(dir.x,dir.z),1.-exp(-d*15.))
func rack(g,d):
 var w=g.wing
 if salvo>0:
  gap-=d
  if gap>0.:return
  if !valid(mark):
   pick(g)
   if !valid(mark):
    salvo=0
    return
  if g.idle_rockets.size()<=g.launcher.maxLocks:return
  var dest=second if valid(second) and salvo%2==0 else mark
  g.shoot(w,dest,true,true)
  salvo-=1
  gap=.095
  return
 if cooldown>0. or !valid(mark):
  charge=0.
  return
 if w.combo>0. or w.guard or w.position.distance_squared_to(mark.position)<10.:return
 charge+=d
 if charge+.000001>=kit.missile.chargeTime:
  salvo=kit.missile.maxLocks
  cooldown=kit.missile.cd
  charge=0.
  gap=0.
  w.launch=.6
func fire(g):
 var w=g.wing
 if w.fire_clock>0. or !valid(mark) or w.guard or w.combo>0.:return
 var dist=w.position.distance_to(mark.position)
 if dist>(g.PELLET_RANGE if code=="h" else 12.8) or g.blocked(w.position,mark.position):return
 if (mark.position-w.position).normalized().dot(w.global_basis.z.normalized())<.56:return
 if g.spare_shots.size()<14:return
 w.fire_clock=(spec[5] if mech else .23 if g.campaign else [1.18,1.67,2.8][slot])/rate(g)
 if w.has_method("fire"):w.fire()
 w.shoot=.16
 shots+=1
 if code=="h":
  for i in range(-4,5):g.shoot(w,mark,false,true,false,g.PELLET_STEP*i)
  g.mix.play_fx("twin",w.position,-18.,.8)
 elif code=="s":
  g.shoot(w,mark,false,true)
  var next=second if valid(second) and !g.blocked(w.position,second.position) and w.position.distance_squared_to(second.position)<164. else mark
  g.shoot(w,next,false,true,false,0.,true)
  g.mix.play_fx("cannon",w.position,-24.,1.18)
 else:
  g.shoot(w,mark,slot==2,true)
  if mech:g.mix.play_fx("cannon",w.position,-22.)
func rush_step(g,w,d):
 if stop>0.:
  stop=maxf(0.,stop-d)
  return
 w.combo=maxf(0.,w.combo-d)
 if w.combo_next==0 and valid(mark):
  var v=mark.position-w.position
  if v.length_squared()<6.55 and v.normalized().dot(bash_axis)>.55 and !g.blocked(w.position,mark.position):
   w.combo_next=1
   w.velocity=Vector3.ZERO
   g.hit(mark,40.*power(g),v,3.15,true,"escort")
   mark.stagger=.22
   w.impulse-=bash_axis*.48/w.mass
   stop=.065
   strikes+=1
   g.mix.play_fx("heavy",w.position,-13.)
   return
 if w.combo_next==1:
  w.bashing=false
  w.dash_kick=true
  w.combo=.67
  w.combo_next=3
 elif w.combo<g.BASH_TIME-.27:
  w.bashing=false
  w.combo=0.
func melee(g,d):
 var w=g.wing
 if roll>0.:
  roll=maxf(0.,roll-d)
  w.flip_left=roll
  return
 if w.bashing:
  rush_step(g,w,d)
  return
 if w.combo<=0.:
  w.dash_kick=false
  # Keep firing on the move. Starting a melee combo now would brake the crossfire run.
  if g.breakout.active(g) and !g.breakout.support_open:return
  if sword_wait>0. or w.guard or !valid(mark) or w.stagger>0.:return
  var gap=w.position.distance_squared_to(mark.position)
  if role==FRONT and w.boost>.51 and gap<9.9 and w.velocity.dot((mark.position-w.position).normalized())>2. and !g.blocked(w.position,mark.position):
   bash_axis=w.velocity.normalized()
   w.bashing=true
   w.combo=g.BASH_TIME
   w.combo_next=0
   sword_wait=4.6
   rushes+=1
   g.mix.play_fx("boost",w.position,-17.)
   return
  if gap>5.55 or g.blocked(w.position,mark.position):return
  if w.global_basis.z.normalized().dot((mark.position-w.position).normalized())<.68:return
  w.start_combo()
  sword_wait=4.6
  return
 if stop>0.:
  stop-=d
  return
 w.combo=maxf(w.combo-d,0.)
 var i=w.combo_next
 if i>=4 or 2.04-w.combo<STRIKE_TIME[i]:return
 w.combo_next+=1
 var landed=false
 for e in g.foes:
  if !e.alive:continue
  var v=e.position-w.position
  if v.length()>REACH[i] or w.global_basis.z.normalized().dot(v.normalized())<ARC[i] or g.blocked(w.position,e.position):continue
  landed=true
  strikes+=1
  g.hit(e,DAMAGE[i]*power(g),v,FORCE[i],false,"escort")
  e.stagger=STAGGER[i]
  e.fire_clock=maxf(e.fire_clock,e.stagger)
  if g.cut_actor:break
 if landed:
  stop=HOLD[i]
  g.burst(w.position+w.global_basis.z.normalized()*1.23+Vector3.UP,g.aqua,5,.16)
  g.mix.play_fx("heavy" if i==3 else "cut",w.position,-14.)
  if i==3:
   w.combo=0.
   w.dash_kick=false
   w.flip_dir=-w.global_basis.z.normalized()
   roll=w.FLIP_TIME
   w.flip_left=roll
# 0 missed, 1 consumed, 2 returned. A reflected round must not strike the
# player on the same tick and must not receive player hit or perfect credit.
func screen(g,s,a,b):
 var w=g.wing
 if !available(g):return 0
 var at=w.position+Vector3.UP*.82
 var near=Geometry3D.get_closest_point_to_segment(at,a,b)
 var r=.72 if mech else .59
 var escorting=role==COVER and g.player.position.distance_squared_to(w.position)<15.
 var radius=(1.81 if escorting else 1.09)+(.052*g.career.run.up.intercept if g.campaign else 0.)
 var blade=mech and w.combo>0. and w.combo_next>0 and w.combo_next<=3 and absf(2.04-w.combo-STRIKE_TIME[w.combo_next-1])<.14
 var shield=w.guard or blade or (mech and w.bashing)
 var reach=radius if shield else r
 if near.distance_squared_to(at)>reach*reach:return 0
 if shield and g.blocked(w.position,near):return 0
 s.node.position=near
 if shield:
  guarded+=1
  counter=.65
  sense=0.
  if valid(s.shooter):priority=s.shooter
  w.fire_clock=minf(w.fire_clock,.025)
  g.burst(near,g.aqua,6,.17)
  if blade or !mech or w.bashing or !valid(s.shooter):return 1
  g.return_fire(s,near)
  s.wing_shot=true
  s.damage=42. if shield_age<kit.shield.perfect else s.damage*1.5
  s.power=4.6
  s.life=2.
  if !s.rocket:s.node.material_override=g.tracer_return
  if shield_age<kit.shield.perfect:
   cooldown*=.5
   shield_wait*=.5
   sword_wait*=.5
  deflected+=1
  g.mix.play_fx("parry",w.position,-14.)
  return 2
 g.detonate(s,near)
 w.hp=maxf(0.,w.hp-s.damage)
 if mech:w.flash=.37
 if w.hp<=0.:
  w.visible=false
  w.respawn=8.
  w.combo=0.
  w.guard=false
  w.boost=0.
  w.velocity=Vector3.ZERO
  if mech:
   w.flip_left=0.
   w.bashing=false
   w.dash_kick=false
  shield_left=0.
  charge=0.
  salvo=0
  roll=0.
 
  g.announce("僚机离线  /  8 秒后重返")
 return 1
func step(g,d):
 var w=g.wing
 if !w or g.duel:return
 if w.respawn>0.:
  w.respawn=maxf(0.,w.respawn-d)
  if w.respawn<=0.:
   w.show()
   w.hp=ceilf(w.max_hp*.5)
   w.position=g.player.position
   g.place(w,Vector3(-1.65,0.,1.3),.59 if mech else .47)
   recovers+=1
   evaluate=0.
   sense=0.
  return
 if !w.visible:return
 cooldown=maxf(0.,cooldown-d)
 shield_left=maxf(0.,shield_left-d)
 shield_wait=maxf(0.,shield_wait-d)
 shield_age+=d
 sword_wait=maxf(0.,sword_wait-d)
 counter=maxf(0.,counter-d)
 incoming=maxf(0.,incoming-d)
 w.fire_clock=maxf(0.,w.fire_clock-d)
 sense-=d
 evaluate-=d
 if sense<=0.:
  sense=.043
  watch(g)
  pick(g)
 if evaluate<=0.:
  evaluate=.23
  choose_role(g)
 w.guard=shield_left>0. and w.combo<=0. and roll<=0.
 follow(g,d)
 if mech:
  if !g.breakout.active(g) or g.breakout.support_open:rack(g,d)
  melee(g,d)
  if g.cut_actor:return
 if !g.breakout.active(g) or g.breakout.support_open:fire(g)
 w.pose(d)
