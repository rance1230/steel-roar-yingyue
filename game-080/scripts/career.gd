extends RefCounted
const T=preload("res://scripts/tables.gd")
const KEYS=["hp","spd","atk","def","cdr","firepower","health","rate","intercept"]
const NAMES=["装甲","机动","攻击","防御","冷却","僚机火力","僚机装甲","僚机射速","拦截范围"]
const TYPES={"b":"balanced","s":"assault","h":"heavy"}
const PARTNERS=["flex","guard","assault","none"]
const CALLS=["自适应","护航","突击","单机"]
var path="user://yingyue-01.json"
var writable=true
var saved=true
var run={"level":0,"cycle":0,"score":0,"kills":0,"time":0.,"pts":0,"diff":1,"wing":0,"hull":"b","up":{},"eq":{}}
var checkpoint={}
var bonus=0
var cfg
var dm
var hull
var stats
var wing
var drops=[]
var field_parts=0
var best=0
var grades={}
const RANKS=["C","B","A","S"]
func assess(seconds,life,tech,bonus_won):
 var key=str(run.level)
 var par=[24.,25.,20.,38.,42.,26.,48.,29.,21.,31.,34.,34.,30.,35.,28.,52.][run.level]
 var points=int(seconds<=par)+int(life>=.6)+int(tech)+int(bonus_won)
 var grade=RANKS[clampi(points-1,0,3)]
 if RANKS.find(grade)>RANKS.find(grades.get(key,"")):grades[key]=grade
 return grade
var previous=""
func _init():
 for key in KEYS:run.up[key]=0
 for key in T.eqNames:run.eq[key]=0
func read_save():
 if !writable:return
 for file in [path,path+".bak"]:
  if !FileAccess.file_exists(file):continue
  var parser=JSON.new()
  if parser.parse(FileAccess.get_file_as_string(file))!=OK:continue
  var data=parser.data
  if typeof(data)!=TYPE_DICTIONARY or !data.get("hull","") in TYPES:continue
  if typeof(data.get("eq"))!=TYPE_DICTIONARY or typeof(data.get("up"))!=TYPE_DICTIONARY:continue
  var valid=true
  for key in run:
   if key in ["eq","up","hull"]:continue
   if typeof(data.get(key)) not in [TYPE_INT,TYPE_FLOAT] or data[key]<0:valid=false
  for group in ["eq","up"]:
   for key in run[group]:
    if typeof(data[group].get(key)) not in [TYPE_INT,TYPE_FLOAT] or data[group][key]<0:valid=false
  if !valid or data.level>=T.LEVELS.size() or float(data.level)!=floorf(float(data.level)) or data.diff>4 or data.wing>3:continue
  for key in run:
   if key in ["eq","up"]:
    for k in run[key]:run[key][k]=int(data[key][k])
   else:run[key]=data[key] if key in ["hull","time"] else int(data[key])
  grades.clear()
  if typeof(data.get("grades"))==TYPE_DICTIONARY:
   for level in T.LEVELS.size():
    var rank=data.grades.get(str(level),"")
    if rank in RANKS:grades[str(level)]=rank
  previous=file
  return
func save():
 if !writable:return
 saved=false
 var f=FileAccess.open(path+".new",FileAccess.WRITE)
 if !f:return
 var payload=run.duplicate(true)
 if !grades.is_empty():payload.grades=grades
 f.store_string(JSON.stringify(payload))
 f.flush()
 if f.get_error()!=OK:return
 f.close()
 if previous==path and FileAccess.file_exists(path):
  if DirAccess.copy_absolute(path,path+".bak")!=OK:return
 saved=DirAccess.rename_absolute(path+".new",path)==OK
 if saved:previous=path
func cap(key):
 if key=="def":return 20
 return 21 if key=="cdr" else 30
func defense(points,plates):
 var raw=6.*points+4.*plates
 return minf(.70,raw/(raw+75.))
func can_add(key):
 return run.pts>0 and run.up[key]<cap(key) and (key!="def" or defense(run.up.def,run.eq.comp)<.70)
func adjust(key,n):
 if n==1 and can_add(key) or n==-1 and run.up[key]>0:
  run.up[key]+=n
  run.pts-=n
  save()
func refund():
 for k in KEYS:
  run.pts+=run.up[k]
  run.up[k]=0
 save()
# Difficulty only changes the return on refundable HP points.
# Base chassis, owned equipment, repairs and incoming damage stay independent.
func hp_gain():
 return 17-run.diff
func hull_hp(spec):
 return roundi((100+hp_gain()*run.up.hp+10*run.eq.armor)*spec.hp)
func configure():
 cfg=T.LEVELS[run.level]
 dm=T.DIFFS[run.diff]
 hull=T.HULLS[TYPES[run.hull]]
 wing=T.WINGS.get(PARTNERS[run.wing],{})
 var u=run.up
 var e=run.eq
 var cd=clampf(1./(1.+.04*u.cdr),.55,1.)
 stats={"hp":hull_hp(hull),"speed":88*(1+.05*u.spd+.03*e.track)*hull.spd,"atk":(1+.08*u.atk+.05*e.fire)*hull.cannon,"armor":defense(u.def,e.comp),"cd":cd,"weapon":.65+.35*cd}
func deploy():
 configure()
 save()
 field_parts=0
 checkpoint=run.duplicate(true)
 drops.clear()
func settle(win,seconds):
 if checkpoint.is_empty():return
 if win:
  for drop in drops:collect(drop)
  # A permanent HP plate is a chapter reward, independent of kill speed
  # and difficulty. The checkpoint makes retry and duplicate settles safe.
  if (run.level+1)%4==0:run.eq.armor+=1
  bonus=200+maxi(0,roundi(90.-seconds)*10)
  run.score+=bonus
  run.time+=seconds
  run.level+=1
  if run.level==T.LEVELS.size():
   run.level=0
   run.cycle+=1
   for k in KEYS:
    run.pts+=run.up[k]
    run.up[k]=0
  save()
 else:run=checkpoint
 checkpoint={}
 drops.clear()
func collect(drop):
 if drop.kind=="part":
  # Four salvage points per sortie plus the separate honor. Excess goes to score.
  var credit=mini(4-field_parts,drop.n)
  field_parts+=credit
  run.pts+=credit
  run.score+=roundi((drop.n-credit)*100*dm.reward)
 elif drop.kind!="heal":
  run.eq[drop.kind]+=1
  configure()
func drop_at(at,kind,n=1):
 if drops.size()>=13:drops.pop_front()
 drops.append({"at":at+Vector3(randf_range(-.55,.55),0,randf_range(-.55,.55)),"kind":kind,"n":n,"life":16.})
# Pick among the least supplied items. Include salvage still on the field
# so a burst of kills cannot roll a whole stack of the same equipment.
func next_gear():
 var owned=run.eq.duplicate()
 owned.erase("armor")
 for drop in drops:
  if owned.has(drop.kind):owned[drop.kind]+=1
 var low=owned.values().min()
 var choices=[]
 for key in owned:
  if owned[key]==low:choices.append(key)
 return choices.pick_random()

func reward(e,chain,special):
 var score=800 if e.boss else 450+run.level*60 if e.elite else 80 if e.truck else 100
 run.score+=roundi(score*dm.reward*(1+.3*run.cycle))
 run.kills+=1
 var at=e.position
 if e.elite:
  drop_at(at,"part",1)
  drop_at(at,"heal")
 elif e.boss:
  drop_at(at,"part",floori(mini(4,2+run.cycle)*(1.5 if special else 1.)))
  drop_at(at,next_gear())
  if randf()<.5:drop_at(at,"heal")
 else:
  var mul=dm.drop*(3.2 if special else 1.)*[1.,1.1,1.2,1.35,1.5][mini(4,int(chain/10))]
  if randf()<.16*mul:drop_at(at,"heal")
  var kills=run.kills-checkpoint.get("kills",0)
  if randf()<.14*mul or (kills in [4,9] and field_parts<int(kills/4)):drop_at(at,"part",1)
  if randf()<.045*(1.5 if special or chain>=40 else 1.):drop_at(at,next_gear())
