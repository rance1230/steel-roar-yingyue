extends Node
var music_on=true
var effects_on=true
var layers=[]
var voices=[]
var bank={}
var gate={}
var music_trim=0.
var effects_trim=0.
var variant=0
var intensity=0.
var duck=0.
var duel_audio=false
var cue_life=0.
var cue_db=0.
const CUES={"alarm":18,"parry":17,"damage":16}
var listener=Vector3.ZERO
var lanes=[]
var limiter_slot=0

func _ready():
 var limiter=AudioEffectHardLimiter.new()
 limiter.ceiling_db=-1.2
 limiter_slot=AudioServer.get_bus_effect_count(0)
 AudioServer.add_bus_effect(0,limiter)
 for i in 5:
  AudioServer.add_bus()
  var idx=AudioServer.bus_count-1
  var lane="Dock"+str(i)
  AudioServer.set_bus_name(idx,lane)
  var pan=AudioEffectPanner.new()
  pan.pan=(i-2)*.31
  AudioServer.add_bus_effect(idx,pan)
  lanes.append(lane)
 for name in ["breakwater","overdrive"]:
  var layer=AudioStreamPlayer.new()
  layer.stream=load("res://assets/sd_audio/"+name+".ogg")
  layer.stream.loop=true
  layer.volume_db=-60
  add_child(layer)
  layers.append(layer)
 for name in ["chain","swing","heavy","twin","blast","armor","boost","parry","rocket","damage","step","cut","alarm","clear","down","lock","hostile","cannon0","cannon1","cannon2"]:
  bank[name]=load("res://assets/sd_audio/"+name+".wav")
 for suffix in ["light","ball","buck","warhead","carrier","return","shell","wall","breach"]:
  bank["tap_"+suffix]=load("res://assets/sd_audio/tap_"+suffix+".wav")
 for i in 19:
  var voice=AudioStreamPlayer.new()
  add_child(voice)
  voices.append(voice)
 for layer in layers:layer.play()

func mix(dt,level,quiet):
 if cue_life>0.:
  cue_life=maxf(0.,cue_life-dt)
  var cue=voices[18]
  cue.volume_db=cue_db-36.*(1.-smoothstep(0.,.072,cue_life))
  if cue_life==0.:cue.stop()
 intensity=move_toward(intensity,level,dt*.75)
 duck=move_toward(duck,0.,dt*20)
 var base=(-17. if quiet else -16.)-duck-2.4*intensity+music_trim
 layers[0].volume_db=base if music_on else -80.
 layers[1].volume_db=base+linear_to_db(maxf(.001,intensity)) if music_on else -80.
 for name in gate:gate[name]=maxf(0.,gate[name]-dt)

const correction={"alarm":-4.,"lock":-4.,"clear":-3.,"cannon0":7.5,"cannon1":7.5,"cannon2":7.5,"twin":6.,"hostile":5.,"blast":-5.,"rocket":-3.,"heavy":-2.,"armor":-2.,"step":-5.,"cut":-4.,"damage":-4.,"boost":-5.,"parry":-2.}
func play_fx(name,at,db=-9.,pitch=1.):
 if not effects_on or gate.get(name,0.)>0:return
 gate[name]={"armor":.118,"rocket":.175,"blast":.18,"heavy":.17,"damage":.13}.get(name,.04)
 var important=name in ["heavy","parry","clear","alarm","down","damage","blast"]
 if important:
  var depth=2. if name=="blast" else 4.
  duck=maxf(duck,depth)
 elif name in ["cannon","twin","rocket","cut","chain"]:
  duck=maxf(duck,1.55 if name=="cannon" else 2.15)
 if name=="cannon":
  variant=(variant+1+randi()%2)%3
  name+=str(variant)
 var cue=CUES.get(name,-1)
 var last=cue if cue>=0 else 15 if important else 14
 for i in range(last, cue-1 if cue>=0 else -1,-1):
  var p=voices[i]
  if p.playing:
   if cue<0:continue
   p.stop()
  p.bus=lanes[clampi(2+roundi((at.x-listener.x)/2.65),0,4)]
  p.stream=bank[name]
  p.pitch_scale=1. if name in ["alarm","clear","down","lock","chain"] else pitch*randf_range(.945,1.055)
  p.volume_db=effects_trim+clampf(db+correction.get(name,0.),-40.,-4.)-minf(10.,at.distance_to(listener)*.74)
  p.play()
  return
func warn(locked):
 if !duel_audio or !effects_on:return
 play_fx("alarm",listener,-6. if locked else -9.)
 var cue=voices[18]
 cue.pitch_scale=1.30 if locked else 1.06
 cue_db=cue.volume_db
 cue_life=.225 if locked else .165
func stop_fx():
 cue_life=0.
 for p in voices:p.stop()
 gate.clear()
func _exit_tree():
 for p in layers+voices:
  p.stop()
  p.stream=null
 AudioServer.remove_bus_effect(0,limiter_slot)
 for lane in lanes:AudioServer.remove_bus(AudioServer.get_bus_index(lane))
