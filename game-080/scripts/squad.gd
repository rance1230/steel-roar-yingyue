extends RefCounted
# Only local contacts and a bounded number of reinforcements receive orders.
# The rest of the map remains on guard. Re-plan on a timer, not per actor/frame.
const HP=[.80,1.05,1.90,3.60,5.60]
const CAP=[0,2,3,4,5]
const REACH=[12.8,13.5,15.5,18.,21.]
const INTERVAL=[.6,.56,.39,.27,.18]
const LABELS=["单独警戒","双机掩护","两翼夹击","四机合围","五机围猎"]
const ARC=[0.,1.14,1.42,1.68,1.86]
const LEAD=[0.,.08,.24,.44,.68]
const STAGGER=[0.,.34,.28,.235,.21]
const MARKS=["F","L","R","X","S"]
var orders={}
var goals={}
var captain
var axis=Vector3.BACK
var think=0.
var next_shot=0.
var peak=0
var level=0
var last_gunner
var active=false
const SPLIT=0
const PIN=1
const CUT=2
const SCREEN=3
var plan_id=SPLIT
var changes=0
var reliefs=0
var map_reads=0
var screen_until=0.
var exposed_side=1.
var lane_mask=0
var fire_order=0
var pin_until=0.
var plan_counts=[0,0,0,0]
func relieve(e,now):
 screen_until=now+1.35
 if captain==e:captain=null
 for ally in orders:
  if ally==e or !ally.alive or ally.reaction.withdraw_until>now:continue
  ally.reaction.press_until=now+.57
  reliefs+=1
  break
 think=0.
func lane(g,p,v):
 var a=p+v
 if !g.field.open(Vector2(a.x,a.z),.93):return false
 if g.blocked(p,a):return false
 var middle=p+v*.5
 return g.field.open(Vector2(middle.x,middle.z),.79)
func select_plan(g,p,side,prediction):
 # Check both traversable lanes and the firing corridor. Narrow decks do
 # not invite a symmetric split. Keep one swing side for an entire push.
 map_reads+=1
 var a=lane(g,p,side*5.4+axis*1.5)
 var b=lane(g,p,-side*5.4+axis*1.5)
 lane_mask=(1 if a else 0)+(2 if b else 0)
 var new_plan=SPLIT
 if g.clock<screen_until:new_plan=SCREEN
 elif !a or !b:new_plan=PIN
 elif prediction.length_squared()>1.55 and level>=2:new_plan=CUT
 if plan_id!=new_plan:changes+=1
 plan_id=new_plan
 plan_counts[plan_id]+=1
 if a!=b:exposed_side=1. if a else -1.
 elif g.clock>=pin_until:
  exposed_side=-exposed_side
  pin_until=g.clock+3.18
func feasible(g,p,wanted,side):
 if g.field.open(Vector2(wanted.x,wanted.z),.91) and !g.blocked(wanted,p):return wanted
 var v=wanted-p
 # Search for a usable firing position along this lane. Do not fallback
 # to the player's centre when a wall crosses the nominal slot.
 for j in 6:
  var q=p+v*(.76 if j<2 else 1.04 if j<4 else .57)+side*(1.65 if j%2==0 else -1.65)
  if (q-p).dot(side)*v.dot(side)<-.15:continue
  if g.field.open(Vector2(q.x,q.z),.91) and !g.blocked(q,p):return q
 var shortened=p+v*.57
 if g.field.open(Vector2(shortened.x,shortened.z),.91):return shortened
 return captain.position
func reset(difficulty):
 level=difficulty
 plan_id=SPLIT
 map_reads=0
 changes=0
 reliefs=0
 screen_until=0.
 pin_until=0.
 exposed_side=1.
 fire_order=0
 for i in 4:plan_counts[i]=0
 captain=null
 orders.clear()
 goals.clear()
 think=0.
 next_shot=0.
 peak=0
 active=false
 last_gunner=null
func plan(g,d):
 next_shot=maxf(0.,next_shot-d)
 if level==0 or g.ace or g.remaining<2 or g.breakout.lockout>0.:
  if active:
   orders.clear()
   goals.clear()
   active=false
  return
 think-=d
 if think>0:return
 think=INTERVAL[level]
 var p=g.player.position
 var nearby=[]
 var closest=INF
 var lead_cost=INF
 var lead=null
 for e in g.foes:
  if !e.alive or e.boss:continue
  if g.campaign and g.objective.index==12 and g.objective.carrying(e):continue
  var dist=p.distance_squared_to(e.position)
  if dist>REACH[level]*REACH[level]:continue
  if g.campaign and e==g.objective.device:continue
  nearby.append(e)
  # Command from a second line rather than the nearest gun under fire.
  var band=absf(sqrt(dist)-8.5) if g.campaign else sqrt(dist)
  var cost=band*band+(49. if e.hp<e.max_hp*.46 else 0.)+(170. if e.reaction.withdraw_until>g.clock else 0.)
  closest=minf(closest,dist)
  if !lead or cost<lead_cost:
   lead_cost=cost
   lead=e
 orders.clear()
 goals.clear()
 active=false
 if closest>12.8*12.8 or nearby.size()<2:
  captain=null
  return
 # Keep a stable line of attack even as the two flanks exchange distances.
 if g.breakout.warning>0. and nearby.has(g.breakout.leader):
  captain=g.breakout.leader
 elif !captain or !captain.alive or captain.position.distance_squared_to(p)>144. or captain.reaction.withdraw_until>g.clock or (captain.hp<.35*captain.max_hp and lead!=captain and lead.hp>.52*lead.max_hp):
  captain=lead
  axis=(captain.position-p).normalized()
 elif captain.position.distance_squared_to(p)>4.:
  axis=axis.lerp((captain.position-p).normalized(),.21).normalized()
 if axis.length_squared()<.1:axis=Vector3.BACK
 nearby.erase(captain)
 var side=Vector3(-axis.z,0,axis.x)
 var prediction=(g.player.velocity*LEAD[level]).limit_length(3.8)
 var base=p+prediction*.48
 # Frontal pressure, crossfire pair, intercept the escape vector, reserve gun.
 var front=axis*5.7
 var intercept=-axis*5.3+prediction
 if prediction.length()>1. and prediction.normalized().dot(axis)<.35:
  intercept=prediction.normalized()*6.2+prediction*.55
 select_plan(g,p,side,prediction)
 var left=axis.rotated(Vector3.UP,ARC[level])*5.35
 var right=axis.rotated(Vector3.UP,-ARC[level])*5.35
 if plan_id==PIN:
  front=axis*6.56
  left=side*exposed_side*5.5+axis*.3
  right=axis*4.1-side*exposed_side*3.94
  if level>=3:
   # If the opening is blocked, keep the reserve on the opposite
   # shoulder. The rotation for the far slot stays behind the pilot.
   right=axis*2.9-side*exposed_side*5.02
   intercept=-axis*4.8-side*exposed_side*2.44
  if level==1:front-=side*exposed_side*2.66
 elif plan_id==CUT:
  left=intercept
  intercept=-axis*4.7+side*2.05
  right=axis.rotated(Vector3.UP,ARC[level] if left.dot(side)>0. else -ARC[level])*5.5
 elif plan_id==SCREEN:
  front=axis*4.2
  left=side*exposed_side*3.6+axis*2.77
  right=-side*exposed_side*4.51+axis*1.2
 elif level==1:
  front=axis*5.25+side*2.72
 # Keep a lane open for the leader's telegraph. Flankers take point
 # instead of sending their captain across the closest gun's line.
 if g.campaign and !g.practice.active and !g.ops.lab and g.ops.step<0:
  front+=axis*1.95
 var spare=axis*5.75+side*(3.92 if plan_id!=PIN else -4.36*exposed_side)
 var slots=[front,left,right,intercept,spare]
 orders[captain]=0
 goals[captain]=feasible(g,p,base+front,side)
 for role in range(1,mini(CAP[level],nearby.size()+1)):
  var desired=feasible(g,p,base+slots[role],side)
  var pick=null
  var best=INF
  for e in nearby:
   var cost=e.position.distance_squared_to(desired)
   if e.truck and role in [1,2,3]:cost*=.68
   if e.reaction.withdraw_until>g.clock:cost+=38.
   if g.blocked(e.position,desired):cost+=6.
   if level>=3 and (e.position-p).dot(side)*(desired-p).dot(side)<-2.:cost+=32.
   if e.elite and role==3:cost*=.6
   if cost<best:
    best=cost
    pick=e
  orders[pick]=role
  goals[pick]=desired
  nearby.erase(pick)
 active=true
 peak=maxi(peak,orders.size())
func steer(g,e,speed,d):
 var goal=goals[e]
 var dest=goal
 if g.blocked(e.position,goal):dest=g.waypoint_for(e,goal,.92,d)
 var offset=dest-e.position
 var role=orders[e]
 var motion=offset*1.8
 # The last shooter crosses to fresh cover, leaving a lane for the next unit.
 # Stagger phases by role and keep steering deterministic between planning ticks.
 var phase=g.clock*(1.86+level*.10)+role*2.1
 var moving=e==last_gunner and next_shot>0.
 if dest==goal:
  var tangent=Vector3(-goal.z+g.player.position.z,0.,goal.x-g.player.position.x).normalized()
  var shift=sin(phase)*(.68 if role==0 else .88)
  if moving:shift=1.17 if shift>0. else -1.17
  motion+=tangent*speed*shift
 var boost=1.29 if moving else 1.07 if role==0 else 1.15+level*.077
 return motion.limit_length(speed*boost)
func ready(g,e,aim,distance):
 if next_shot<=0. or (e.truck and e.volley>0):return true
 # A shared firing rhythm is useful against a stationary target. If the
 # targets split, a hit breaks the line, or a fast target is leaving a lane,
 # take the clear shot. The W2 first-shot and heavy windups still apply.
 var r=e.reaction
 if last_gunner and r.aim_wing!=last_gunner.reaction.aim_wing:return true
 if r.brace_until>g.clock or r.evade_until>g.clock or r.withdraw_until>g.clock:return true
 if e.hp<e.max_hp*.60 or distance<3.5:return true
 # The first clear shot belongs to the individual gun. Bank one beat
 # of coordinated delay per five beats of actual cycling. A newly opened
 # firing lane can close before the next team slot, especially in alleys.
 if r.ready_time>(r.active_time-r.ready_time)*.20:return true
 if aim.velocity.length_squared()>3.24:
  if r.fired==0 or distance>9.8 or r.held_over>.068:return true
 if e.elite and r.held_over>.062:return true
 # Do not let the first two guns in the iteration order starve another.
 # On fierce settings a second lane can fire after a staggered beat.
 if level<3 or orders.size()<3:return false
 var late=e.reaction.held_over
 return late>=(.105 if level==4 else .15) and next_shot<=STAGGER[level]-(.078 if level==4 else .11)
func note_shot(e):
 if last_gunner and last_gunner!=e:fire_order+=1
 last_gunner=e
 next_shot=STAGGER[level]

