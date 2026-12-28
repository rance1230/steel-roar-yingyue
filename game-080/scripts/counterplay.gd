extends RefCounted
# Reactive combat state of one pooled opponent. No Node references. All
# deadlines use simulation time, including reload and the gap after a dodge.
var scan=0.
var evade_until=0.
var dodge_ready=0.
var brace_until=0.
var brace_ready=0.
var exposed_until=0.
var withdraw_until=0.
var rest_until=0.
var press_until=0.
var move=Vector3.ZERO
var shelter=Vector3.ZERO
var protected_side=Vector3.ZERO
var patrol=0
var shift=1.
var pairs=0
var slashes=0
var escapes=0
var blocks=0
var braces=0
var shelters=0
var drives=0
var fired=0
var ready_time=0.
var active_time=0.
var fire_budget=0.
var switched=0
var aim_wing=false
var flank_until=0.
var blade_axis=Vector3.ZERO
var blade_clock=0.
var blade_ready=0.
var sword_landed=false
var followups=0
var held_over=0.
func arm(index):
 scan=.045+.013*(index%7)
 evade_until=0.
 dodge_ready=0.
 brace_until=0.
 brace_ready=0.
 exposed_until=0.
 withdraw_until=0.
 rest_until=0.
 press_until=0.
 move=Vector3.ZERO
 shelter=Vector3.ZERO
 protected_side=Vector3.ZERO
 patrol=index
 shift=1. if index%2 else -1.
 pairs=0
 slashes=0
 escapes=0
 blocks=0
 braces=0
 shelters=0
 drives=0
 fired=0
 ready_time=0.
 active_time=0.
 fire_budget=0.
 switched=0
 aim_wing=false
 flank_until=0.
 blade_axis=Vector3.ZERO
 blade_clock=0.
 blade_ready=0.
 sword_landed=false
 followups=0
 held_over=0.
# Decide from visible projectiles, never from pending taps or the player's
# aim state. A late/heavy projectile calls for a brace, not an instant dodge.
func room(g,p,v):
 var q=p+v
 return g.field.open(Vector2(q.x,q.z),.74) and !g.blocked(p,q)
func incoming(g,e,side):
 var pos=e.position+Vector3.UP
 var best=INF
 var from=Vector3.ZERO
 var heavy=false
 for s in g.shots:
  if !s.ally or s.reflected:continue
  var gap=pos-s.node.position
  var u=gap.dot(s.dir)
  if u<.18 or u>10.8:continue
  var offset=gap-s.dir*u
  if offset.length_squared()>1.65:continue
  var eta=u/(19. if s.rocket else 26.)
  if eta>=best or eta>s.life or g.blocked(s.node.position,e.position):continue
  best=eta
  from=Vector3(-s.dir.x,0.,-s.dir.z).normalized()
  heavy=s.rocket or s.ammo=="breach" or s.ammo=="buck"
 if best==INF:return
 var now=g.clock
 var skill=g.formation.level
 var tangent=Vector3(-from.z,0.,from.x)
 if tangent.dot(side)<0.:tangent=-tangent
 var sign_dir=shift
 if absf(e.velocity.dot(tangent))>1.3:sign_dir=signf(e.velocity.dot(tangent))
 var dodge=now>=dodge_ready and best>.19-.018*skill and (!heavy or e.truck or e.elite or skill>=3)
 if dodge:
  var delta=tangent*sign_dir
  if !room(g,e.position,delta*2.42):delta=-delta
  if room(g,e.position,delta*2.42):
   move=delta*(5.25+skill*.59+(1.6 if e.truck or e.unit_type=="type_s" else .0))
   evade_until=now+.34
   dodge_ready=evade_until+2.43-.34*skill
   shift=-sign_dir
   escapes+=1
   return
 if now<brace_ready or from.dot(e.global_basis.z.normalized())<.36:return
 brace_until=now+(.29 if e.truck else .38)+.024*skill
 brace_ready=brace_until+2.51-.34*skill
 protected_side=from
 braces+=1
# A short move behind a nearby real obstacle during reload. Give the firing
# lane to another actor. No healing, teleport, invulnerability or hidden shots.
func shelter_at(g,e):
 var best=5.8*5.8
 var spot=Vector3.ZERO
 var p=e.position
 var origin=g.player.position
 for rect in g.field.clearance(.89):
  var edge=rect.get_center()
  if Vector2(p.x,p.z).distance_squared_to(edge)>100.:continue
  for i in 4:
   var v=Vector3(rect.position.x if (i&1)==0 else rect.end.x,0.,rect.position.y if i<2 else rect.end.y)
   var q=p.distance_squared_to(v)
   if q>=best or q<1.21 or v.distance_squared_to(origin)<10.:continue
   if !g.field.open(Vector2(v.x,v.z),.77) or !g.blocked(v,origin):continue
   if g.blocked(p,v):continue
   best=q
   spot=v
 if best>=5.8*5.8:return false
 shelter=spot
 shelters+=1
 return true
func think(g,e,dt,side,covered,assigned):
 var now=g.clock
 var skill=g.formation.level
 if now<exposed_until or e.stagger>0. or e.impulse.length_squared()>7.84:
  evade_until=0.
  brace_until=0.
  withdraw_until=0.
  press_until=0.
  return
 if now<evade_until or now<brace_until:return
 scan-=dt
 if scan>0.:return
 scan=.145-.021*skill+.006*(patrol%4)
 if now>=dodge_ready or now>=brace_ready:
  if !g.shots.is_empty():incoming(g,e,side)
 if now<evade_until or now<brace_until:return
 if assigned and e.hp<e.max_hp*.52 and now>=rest_until and !covered and e.fire_clock>.39:
  rest_until=now+3.7
  if shelter_at(g,e):
   withdraw_until=now+minf(1.34,e.fire_clock+.12)
   g.formation.relieve(e,now)
   return
 # Alternate pressure with the last shooter. A flanker must keep the
 # route chosen by formation.steer, including when the leader is occluded.
 if assigned and now>=withdraw_until and now>=flank_until and g.formation.last_gunner!=e and g.formation.next_shot>0.:
  press_until=now+.47
  flank_until=now+1.24
  drives+=1
func motor(g,e,base):
 var now=g.clock
 if now<evade_until:return move
 if now<brace_until:return base*.40
 if now<withdraw_until:return ((shelter-e.position)*5.2).limit_length(5.5)
 if now<press_until:return base*1.44
 return base
func guard_hit(g,e,dir,back,power,cause,projectile):
 if back or g.clock>=brace_until or e.stagger>0.:return 1.
 if cause in ["return","direct","escort","collision","lightning","breach","blast","warhead","carrier"] or power>=2.8 or (projectile and projectile.reflected):
  brace_until=0.
  exposed_until=g.clock+.43
  return 1.
 if dir.length_squared()<.001 or protected_side.dot(-dir.normalized())<.55:return 1.
 blocks+=1
 return .53 if !e.truck else .68
func rate(g,e):
 var skill=g.formation.level
 if e.elite:
  if e.unit_type=="type_s":return .67 if !g.campaign else .54*g.career.stats.weapon
  if e.unit_type=="type_h":return 1.34 if !g.campaign else .85*g.career.stats.weapon
  return .86 if !g.campaign else .65*g.career.stats.weapon
 if g.campaign:
  var base=(1. if e.truck else 1.3) if e.boss else (2. if e.truck else 2.6*(.9 if g.career.run.level>=4 else 1.))*.88
  return base/g.career.cfg.rate/g.career.dm.react*(.84 if e.boss else .83-.037*skill)
 return (1.91 if e.commander else 3.05-g.wave*.14)*(.71 if e.boss else .59)
func record_window(dt,firing):
 # Only record after the first armed opportunity. Ineligible time spent
 # behind a wall, out of range or staggered is kept out of both terms.
 if fired==0 and !firing:return
 active_time+=dt
 if firing:
  ready_time+=dt
  held_over+=dt
 else:held_over=0.
func close_attack(g,e,d,aim,dist,covered):
 # One visible diagonal cut. The line is locked at windup, so stepping
 # out, raising the shield, or staggering the attacker all work.
 if blade_clock<=0.:
  if covered or dist>2.85 or dist<.1 or g.clock<blade_ready or e.stagger>0. or e.guard or e.ram>0. or e.impulse.length_squared()>5.:return false
  if e.global_basis.z.normalized().dot((aim.position-e.position).normalized())<.7:return false
  blade_axis=e.global_basis.z.normalized()
  blade_clock=.65
  sword_landed=false
  blade_ready=g.clock+3.25
  slashes+=1
  e.start_combo()
 if e.stagger>0. or e.impulse.length_squared()>6.8 or e.ram>0.:
  e.combo=0.
  blade_clock=0.
  return false
 blade_clock=maxf(0.,blade_clock-d)
 e.combo=1.39+blade_clock if blade_clock>0. else 0.
 e.rotation.y=atan2(blade_axis.x,blade_axis.z)
 if !sword_landed and blade_clock<=.302:
  sword_landed=true
  var delta=aim.position-e.position
  if delta.length_squared()>9.8 or blade_axis.dot(delta.normalized())<.55 or g.blocked(e.position,aim.position):return true
  g.burst(aim.position+Vector3.UP,g.aqua if aim.guard else g.amber,7,.20)
  if aim.guard:
   e.stagger=.34
   e.combo=0.
   blade_clock=0.
   g.mix.play_fx("parry",aim.position,-11.)
  elif g.grace<=0.:
   g.wound(9. if !g.campaign else 7.*g.career.cfg.dmg)
   g.impact(aim,delta,3.1)
   g.grace=.25
   g.hurt=1.
   g.mix.play_fx("damage",aim.position,-10.)
 return true
func break_guard(g):
 brace_until=0.
 evade_until=0.
 exposed_until=g.clock+.32
