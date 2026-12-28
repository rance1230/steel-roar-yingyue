extends "res://scripts/stage.gd"
# Keep static scenery in its own batch. No rebuilding scenery at wave boundaries.
const PALETTE=[
 ["8f6642","9e683e","be8b54","ffdaa0"],["3f5e45","283d2c","6c8a52","b8d4a4"],
 ["445764","374654","6c92a4","b8d2e2"],["665a52","55423a","d48248","ffbe7d"],
 ["6a8093","5e7588","96adc0","c9dff5"],["3f4b5e","536278","4cb8cc","89abeb"],
 ["2c3037","525866","d96c36","ffa678"]]
const LAYOUT=[
 [[-5,-2,3,2],[5,3,3,2],[10,-3,2,2],[-10,4,2,2]],
 [[-6,3,2,3],[3,-3,3,1.7],[-10,-3,2,2],[9,1,2,4],[0,-1,2,1.5]],
 [[-7,3,5,1.5],[6,-3,4,1.5],[-9,-3,1.6,2],[9,4,1.7,2]],
 [[-10,2,2,4],[-5,-3,4,1.6],[4,3,3,2],[9,-2,2,5],[-4,4,2,1],[0,-2,1.5,3]],
 [[-7,-4,4,1.4],[7,4,4,1.4],[3,-3,2,2],[-5,3,2,2]],
 [[-10,0,2,5],[10,0,2,5],[-5,-4,4,1.4],[5,-4,4,1.4],[0,0,3,1.6]],
 [[-8,3,3,2],[8,-3,3,2],[-4,-3,2,2],[4,3,2,2]]]
const Routes=preload("res://scripts/routes.gd")
var route=-1
func sector_id():return route if route>=7 else zone
var zone=-1
var slow=[]
var weather
var flash_clock=0.
const Workshop=preload("res://scripts/workshop.gd")
var offline_props=false
var site_coating:ShaderMaterial
func build(index,sector=-1):
 zone=index
 route=sector if sector>=7 else -1
 offline_props=ResourceLoader.exists(Workshop.sector_path(sector_id())) and ResourceLoader.exists("res://assets/finish/sites/supply.scn")
 define_outline()
 if zone<0:
  harbor_scene(offline_props)
  outer_cover()
  if !offline_props:perimeter()
 else:
  landscape()
  if !offline_props:
   detail()
   if route>=7:preload("res://scripts/landmarks.gd").assemble(self)
  outer_cover()
  if !offline_props:perimeter()
 if offline_props:site_coating=Workshop.mount(self)
 else:preload("res://scripts/batch.gd").merge(self,true)
 for rect in obstacles:
  var height=1.54
  if zone<0 and rect.size.x==3.5:height=4.4 if rect.position.x< -12. else 2.19
  hulls.append(AABB(Vector3(rect.position.x,-1,rect.position.y),Vector3(rect.size.x,height+1.,rect.size.y)))
  blockers.append(AABB(Vector3(rect.position.x,-1,rect.position.y),Vector3(rect.size.x,2,rect.size.y)))
func drag_at(pos):
 var p=Vector2(pos.x,pos.z)
 for r in slow:
  if r.has_point(p):return .43 if zone==3 else .66
 return 1.
func patch(x,z,w,h,color):
 slow.append(Rect2(x-w/2.,z-h/2.,w,h))
 var floor_tile=box(Vector3(x,.017,z),Vector3(w,.016,h),color)
 var mat=ShaderMaterial.new()
 mat.shader=preload("res://shaders/zone.gdshader")
 mat.set_shader_parameter("zone",2 if route==9 else zone)
 mat.set_shader_parameter("terrain",load("res://assets/finish/ground/ground_%d.png"%(zone+1)))
 mat.set_shader_parameter("tint",Color(color))
 floor_tile.material_override=mat
 if offline_props:return
 for edge in [-1,1]:
  box(Vector3(x,.029,z+edge*(h/2.-.04)),Vector3(w,.012,.065),PALETTE[zone][2])
  if zone==6 and route<7:
   for i in 52:
    var rock=cylinder(Vector3(i*.58-14.8,.041,edge*(.91+.11*sin(i*3.5))),.24+.21*absf(sin(i*54.)),.11+.13*absf(cos(i)),PALETTE[zone][1])
    rock.mesh.radial_segments=5
    rock.mesh.top_radius=.12
func pine(x,z,s):
 cylinder(Vector3(x,s*.62,z),.16,s*1.24,"5b4532")
 for i in 3:
  var crown=cylinder(Vector3(x,s*(1.43+i*.58),z),s*(1.22-i*.23),s*1.87,"9eb9c9" if zone==4 and i>0 else ["1b3b34","27523d","3f6c42"][i])
  crown.mesh.top_radius=.04
# One fixed terrain per mission. Use the same equations in all seven programs.
const GROUND_BY_ZONE=[
 preload("res://shaders/ground.gdshader"),
 preload("res://shaders/ground_forest.gdshader"),
 preload("res://shaders/ground_rain.gdshader"),
 preload("res://shaders/ground_works.gdshader"),
 preload("res://shaders/ground_snow.gdshader"),
 preload("res://shaders/ground_night.gdshader"),
 preload("res://shaders/ground_lava.gdshader")
]
func landscape():
 var c=PALETTE[zone]
 var base=box(Vector3(0,-.12,0),Vector3(130,.24,120),c[0])
 base.material_override=ShaderMaterial.new()
 base.layers|=PLATE_GROUND
 base.material_override.render_priority=110
 base.material_override.shader=GROUND_BY_ZONE[zone]
 base.material_override.set_shader_parameter("base",Color("796bb5") if route==14 else Color(c[0]))
 base.material_override.set_shader_parameter("terrain",load("res://assets/finish/ground/ground_%d.png"%(zone+1)))
 var tex=["sand_01","concrete_debris","asphalt_02","concrete_floor_damaged_01","snow_02","metal_plate_02","concrete_debris"][zone]
 base.material_override.set_shader_parameter("gravel",load("res://assets/kit/"+tex+"_diff.jpg"))
 base.material_override.set_shader_parameter("relief",load("res://assets/kit/"+tex+"_nor_gl.jpg"))
 if !offline_props:
  for i in 28:
   var x=(i-13.5)*bounds.x/14.
   var back=-bounds.y-4.-i%3
   if zone in [1,4]:pine(x,back,.73+.13*(i%4))
   elif zone in [0,6]:
    var stone=cylinder(Vector3(x,0,back),1.8,1.7+i%4,c[1])
    stone.mesh.top_radius=.94
    stone.rotation.x=.18
   elif i%2==0:prop("city_kit_industrial/building-"+["a","g","q","k"][i/2%4],Vector3(x,0,back),Vector3(4.28,3.5+(i*7)%5,5.))
 if route>=7:
  if route==9:patch(0,0,bounds.x*1.76,6.6,"388892")
  var color=["997750","366852","397f96","262934","70b8da","1a5578","e64c19"][zone]
  for a in Routes.PATCHES[route-7]:patch(a[0],a[1],a[2],a[3],color)
 elif zone in [2,4,6]:
  patch(0,0,bounds.x*2.,2.,["397f96","70b8da","e64c19"][[2,4,6].find(zone)])
 elif zone in [3,5]:
  for side in [-1,1]:patch(5.5*side,-1.*side,4.,2.5,"262934" if zone==3 else "1a5578")
 var layout=Routes.COVER[route-7] if route>=7 else LAYOUT[zone]
 for r in layout:
  var pos=Vector3(r[0],0,r[1])
  var w=r[2]
  var h=r[3]
  obstacles.append(Rect2(pos.x-w*.5,pos.z-h*.5,w,h))
  if offline_props:continue
  if zone in [0,1,4,6]:
   for i in 3:
    var rock=cylinder(pos+Vector3(w*(i-1)*.24,.52,0),minf(w*.32,h*.53),1.11+.41*(i%2),c[2] if i==1 else c[1])
    rock.mesh.top_radius=rock.mesh.bottom_radius*.76
    rock.mesh.radial_segments=6
    rock.rotation.z=(i-1)*.21
   if zone==1:pine(pos.x,pos.z,.64)
  else:
   box(pos+Vector3.UP*.12,Vector3(w,.24,h),c[1])
 if zone in [2,4,5]:
  weather=MultiMeshInstance3D.new()
  var mm=MultiMesh.new()
  mm.transform_format=MultiMesh.TRANSFORM_3D
  mm.instance_count=420
  mm.mesh=BoxMesh.new()
  mm.mesh.size=Vector3(.02,.045 if zone==4 else .37,.02)
  weather.multimesh=mm
  weather.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
  weather.material_override=ShaderMaterial.new()
  weather.material_override.shader=preload("res://shaders/weather.gdshader")
  weather.material_override.set_shader_parameter("snow",zone==4)
  for i in 420:mm.set_instance_transform(i,Transform3D(Basis.IDENTITY,Vector3(sin(i*12.31)*17,fmod(i*7.3,10.),cos(i*42.93)*14)))
  weather.custom_aabb=AABB(Vector3(-21,-1,-15),Vector3(42,13,30))
  add_child(weather)

func girder(a,b,width,color):
 var beam=box((a+b)*.5,Vector3(width,width,a.distance_to(b)),color)
 beam.look_at(b,Vector3.RIGHT if absf((b-a).normalized().y)>.99999 else Vector3.UP)
func tower(p,c):
 for x in [-.81,.81]:
  for z in [-.81,.81]:
   box(p+Vector3(x,1.74,z),Vector3(.15,3.48,.15),"354758")
  girder(p+Vector3(x,.22,-.8),p+Vector3(x,2.43,.8),.086,c)
  girder(p+Vector3(x,.22,.8),p+Vector3(x,2.43,-.8),.086,c)
 girder(p+Vector3(-.8,.2,.8),p+Vector3(.8,2.47,.8),.086,c)
 box(p+Vector3.UP*2.51,Vector3(2.46,.19,2.43),c)
 box(p+Vector3.UP*2.95,Vector3(1.78,.93,1.78),"33485a")
 box(p+Vector3.UP*3.12,Vector3(1.81,.36,1.81),"88c8da")
 box(p+Vector3.UP*3.54,Vector3(2.21,.18,2.13),c)
 cylinder(p+Vector3(.56,4.,.52),.041,.93,"293843")
 cylinder(p+Vector3(.56,4.49,.52),.093,.11,"ff4929")
func detail():
 var c=PALETTE[zone]
 var rng=RandomNumberGenerator.new()
 rng.seed=1627+zone
 for side in [-1,1]:
  var x=side*(bounds.x+3.5)
  var p=Vector3(x,0,-9.)
  if zone in [2,3,5,6]:
   prop("city_kit_industrial/chimney-large",Vector3(side*(bounds.x+4.),0,-16.),Vector3(1.82,6.52,1.82))
   prop("city_kit_roads/electricity-pole",Vector3(side*(bounds.x+1.),0,-5.),Vector3(1.74,3.71,.65))
  if zone in [0,4,5]:
   tower(p,c[2])
   for i in 3:
    var q=p+Vector3(-side*(i+1)*1.21,0,-1.51)
    prop("factory_kit/box-wide",q,Vector3(1.16,.83,1.16))
  elif zone in [3,6]:
   for i in 3:
    var q=p+Vector3(1.21*side*i,0,.54*i)
    prop("city_kit_industrial/detail-tank",q,Vector3(2.,3.64,2.))
    for r in [.26,1.7,3.53]:cylinder(q+Vector3.UP*r,1.11,.17,c[2])
    cylinder(q+Vector3.UP*3.94,.12,.66,"293644")
   for j in 3:
    box(p+Vector3(-side*2.,.31,j*.47),Vector3(3.69,.43,.41),c[1])
  elif zone==2:
   for z in [-6.,1.,7.]:prop("city_kit_roads/light-curved",Vector3((bounds.x+1.)*side,0,z),Vector3(.54,3.1,1.43))
  if zone==1:
   for i in 14:pine(side*(bounds.x+1.+rng.randf()*3.),rng.randf_range(-10.,10.),rng.randf_range(.54,.96))
 if zone in [0,1,4,6]:
  for r in obstacles:
   var center=Vector3(r.get_center().x,0,r.get_center().y)
   for i in 19:
    var delta=Vector3(cos(i*2.4),0,sin(i*2.4))*rng.randf_range(.81,1.82)
    var rad=rng.randf_range(.075,.33)
    var stone=cylinder(center+delta,rad,rad*1.65,["4e534f",c[1],c[2]][i%3])
    stone.mesh.radial_segments=5
    stone.mesh.top_radius=rad*.58
    stone.rotation=Vector3(rng.randf()*.63,i*.45,.26)
   if zone in [1,4]:
    for j in 6:
     var sprig=cylinder(center+Vector3(cos(j)*1.36,.28,sin(j)*1.36),.47,.67,"356455" if j%2 else "688467")
     sprig.mesh.top_radius=.24
   if zone==6:
    for j in 4:
     var cap=cylinder(center+Vector3(cos(j)*.52,.7,sin(j)*.58),.37,1.31+j*.23,"565164")
     cap.mesh.radial_segments=6
     cap.rotation.x=sin(j)*.31
  for i in 160:
   var q=Vector3(rng.randf_range(-bounds.x,bounds.x),.031,rng.randf_range(-bounds.y,bounds.y))
   var chunk=box(q,Vector3(rng.randf_range(.052,.22),rng.randf_range(.054,.126),.078),c[1] if i%3 else c[2])
   chunk.rotation.y=i*1.56
 else:
  for r in obstacles:
   var center=Vector3(r.get_center().x,1.41,r.get_center().y)
   var asset="machine-connection-pipe" if zone==3 else "box-wide" if zone==2 else "machine-fortified"
   var base_pos=center-Vector3.UP*1.41
   var length=maxf(r.size.x,r.size.y)
   var n=maxi(1,roundi(length/minf(r.size.x,r.size.y)))
   var axis=Vector3.RIGHT if r.size.x>=r.size.y else Vector3.BACK
   for k in n:
    var offset=axis*((k+.5)/n-.5)*length
    var dims=Vector3(r.size.x/n,1.41,r.size.y) if axis==Vector3.RIGHT else Vector3(r.size.x,1.41,r.size.y/n)
    prop("factory_kit/"+asset,base_pos+offset,dims)
   prop("city_kit_roads/construction-barrier",base_pos+Vector3(0,0,r.size.y*.47),Vector3(r.size.x*.93,.77,.24))
   if zone==3:prop("factory_kit/pipe-large-valve",base_pos+Vector3(0,1.09,0),Vector3(1.16,.76,.71))
  for side in [-1,1]:
   for i in 11:
    box(Vector3(side*11.37,.026,i*1.95-10.),Vector3(.18,.023,.83),c[2])
   for z in [-7,7]:
    var point=Vector3(side*7.62,.022,z)
    cylinder(point,.74,.043,"324451")
    cylinder(point+Vector3.UP*.033,.59,.036,"64747b")
    for i in 7:box(point+Vector3(0,.061,(i-3)*.13),Vector3(.8,.024,.068),"253741")

var kit_materials={}
func prop(asset,at,dims):
 if offline_props:
  # Static kits are already inside their culled sector meshes. The movable
  # supply case must keep its own node and the original unshifted anchor.
  if !site_coating:return null
  if asset=="factory_kit/box-wide" and dims==Vector3(2.5,1.28,1.7):
   var supply=load("res://assets/finish/sites/supply.scn").instantiate()
   supply.position+=at
   supply.material_override=site_coating
   add_child(supply)
   return supply
 var obj=load("res://assets/kit/"+asset+".glb").instantiate()
 add_child(obj)
 var bounds=AABB()
 for m in obj.find_children("*","MeshInstance3D",true,false):
  if m.mesh:
   for s in m.mesh.get_surface_count():
    var src=m.get_active_material(s)
    if src is StandardMaterial3D:
     var key=[zone,src.get_instance_id()]
     if !kit_materials.has(key):
      var dup=src.duplicate()
      dup.roughness=maxf(dup.roughness,.72)
      match zone:
       2:dup.albedo_color*=Color(.42,.48,.56)
       3:dup.albedo_color*=Color(.56,.46,.42)
       5:dup.albedo_color*=Color(.30,.33,.40)
       6:dup.albedo_color*=Color(.66,.64,.68)
       _:dup.albedo_color*=Color(.92,.92,.92)
      kit_materials[key]=dup
     m.set_surface_override_material(s,kit_materials[key])
  var ext=m.global_transform*m.get_aabb()
  bounds=bounds.merge(ext) if bounds.has_volume() else ext
 if bounds.has_volume():
  obj.scale=dims/bounds.size
  obj.position=at-Vector3(bounds.get_center().x,bounds.position.y,bounds.get_center().z)*obj.scale
 return obj

# Static cover does not change during a battle. Keep original traversal order
# so equally short routes resolve identically at every difficulty.
var grown_rects={}
func clearance(radius:float)->Array:
 if !grown_rects.has(radius):
  var walls=[]
  for rect in obstacles:walls.append(rect.grow(radius))
  grown_rects[radius]=walls
 return grown_rects[radius]
# Ordered NW, NE, SE, SW cuts. The same convex hull drives fences, movement,
# swept projectile tests and both scales of the tactical map.
const FRONTIERS=[
 [34,26,0,0,0,0],[40,25,4,15,9,1],[34,31,18,9,18,9],
 [44,23,1,1,13,13],[36,29,7,17,2,9],[33,34,14,14,14,14],
 [42,26,19,3,19,3],[38,31,20,20,8,8]]
var bounds=Vector2.ZERO
var outline=PackedVector2Array()
var normals=PackedVector2Array()
var limits=PackedFloat32Array()
var grid:AStarGrid2D
func define_outline():
 var a=Routes.PERIMETERS[route-7] if route>=7 else FRONTIERS[zone+1]
 var x=a[0]
 var y=a[1]
 bounds=Vector2(x,y)
 for p in [Vector2(-x+a[2],-y),Vector2(x-a[3],-y),Vector2(x,-y+a[3]),Vector2(x,y-a[4]),Vector2(x-a[4],y),Vector2(-x+a[5],y),Vector2(-x,y-a[5]),Vector2(-x,-y+a[2])]:
  if !outline.has(p):outline.append(p)
 for i in outline.size():
  var normal=(outline[i]-outline[i-1]).orthogonal().normalized()
  normals.append(normal)
  limits.append(normal.dot(outline[i]))
func inside(p:Vector2,r:float=0.)->bool:
 for i in limits.size():
  if p.dot(normals[i])+r>limits[i]:return false
 return true
func open(p:Vector2,r:float)->bool:
 if !inside(p,r):return false
 for rect in clearance(r):
  if rect.has_point(p):return false
 return true
func perimeter():
 var color="ecad45" if zone<0 else PALETTE[zone][2]
 for i in outline.size():
  var a=outline[i-1]
  var b=outline[i]
  var n=ceili(a.distance_to(b)/2.6)
  var yaw=-(b-a).angle()
  for j in n:
   var p=a.lerp(b,(j+.5)/n)
   var length=a.distance_to(b)/n
   var at=Vector3(p.x,.17,p.y)
   box(at,Vector3(length-.09,.37,.36),"344656").rotation.y=yaw
   box(at+Vector3.UP*.2,Vector3(length*.59,.045,.23),color).rotation.y=yaw
   if j%5==0:
    cylinder(at+Vector3.UP*.39,.085,1.1,"273949")
    cylinder(at+Vector3.UP*.96,.11,.19,"ff7a39")
# Leave a clear radial approach to each garrison. Seeded, theme-specific
# satellite cover is built once, outside the simulation loop.
# Reserve the swept footprint of the actual ferry, lift and spreaders.
# Original biomes and the shuffle algorithm keep their exact rules.
func transit_lane(rect):
 if route==9:return Rect2(-26.4,-2.34,52.8,4.68).intersects(rect)
 if route==13:
  var outer=Rect2(-18.85,-18.85,37.7,37.7)
  return outer.intersects(rect) and !Rect2(-13.,-13.,26.,26.).encloses(rect)
 if route==7:
  return Rect2(-18.8,-13.,3.6,23.).intersects(rect) or Rect2(14.2,-12.,3.6,26.).intersects(rect)
 return false
func outer_cover():
 var rng=RandomNumberGenerator.new()
 rng.seed=475+zone
 for i in 16:
  var angle=TAU*(i+.46+.071*(route-6 if route>=7 else 0))/16.
  var v=Vector2.from_angle(angle)*bounds*(.51 if i%2==0 else .84)
  var p=v.round()
  var dims=Vector2(4.2,1.85) if (i+zone)%3 else Vector2(1.85,4.2)
  var rect=Rect2(p-dims*.5,dims)
  if !inside(p,3.5) or transit_lane(rect):continue
  var clear=true
  for other in obstacles:
   if rect.grow(3.1).intersects(other):clear=false
  if !clear:continue
  obstacles.append(rect)
  var at=Vector3(p.x,0,p.y)
  var base="314657" if zone<0 else PALETTE[zone][1]
  if !offline_props:
   var trim="d4882e" if zone<0 else PALETTE[zone][2]
   var axis=Vector3.RIGHT if dims.x>dims.y else Vector3.BACK
   if zone in [0,1,4,6]:
    for j in 3:
     var rock=cylinder(at+axis*(j-1)*1.24,.99,rng.randf_range(1.9,3.4),trim if j==1 else base)
     rock.mesh.radial_segments=6
     rock.mesh.top_radius=.55
     rock.rotation.z=rng.randf_range(-.17,.17)
    if zone in [1,4]:pine(p.x,p.y,.73)
   else:
    var col=["8f4026","205360","9e7837","526778"][i%4] if zone<0 else base
    box(at+Vector3.UP*.74,Vector3(dims.x,1.48,dims.y),col)
    for side in [-1,1]:
     box(at+Vector3.UP*1.51+axis*side*1.85,Vector3(.13,.06,1.78) if axis==Vector3.RIGHT else Vector3(1.78,.06,.13),trim)
    for j in 11:
     box(at+Vector3.UP*.76+axis*(j-5)*.365,Vector3(.09,1.35,1.91) if axis==Vector3.RIGHT else Vector3(1.91,1.35,.09),Color(col).lightened(.13).to_html(false))
  if zone in [3,5] and i%4==0:patch(p.x*.79,p.y*.79,5.,3.,base)

func build_grid():
 grid=AStarGrid2D.new()
 grid.region=Rect2i(-Vector2i(bounds),Vector2i(bounds)*2+Vector2i.ONE)
 grid.diagonal_mode=AStarGrid2D.DIAGONAL_MODE_ONLY_IF_NO_OBSTACLES
 grid.update()
 for z in range(-int(bounds.y),int(bounds.y)+1):
  for x in range(-int(bounds.x),int(bounds.x)+1):
   if !open(Vector2(x,z),.89):grid.set_point_solid(Vector2i(x,z))
func cell(v:Vector3):
 var p=Vector2i(roundi(v.x),roundi(v.z))
 for r in 4:
  for x in range(-r,r+1):
   for z in range(-r,r+1):
    var q=p+Vector2i(x,z)
    if grid.is_in_boundsv(q) and !grid.is_point_solid(q):return q
 return p
func waypoint(a:Vector3,b:Vector3):
 if !grid:build_grid()
 var path=grid.get_point_path(cell(a),cell(b))
 if path.size()<2:return b
 var p=path[0]
 if Vector2(a.x,a.z).distance_to(p)<.74:p=path[1]
 return Vector3(p.x,0,p.y)


# Return the first surface on the swept segment. Missiles clear cover while
# climbing, but their descent can clip a container or a ridge.
var hulls=[]
func surface(a:Vector3,b:Vector3):
 var at=null
 var best=INF
 if b.y<=.02 and a.y>b.y:
  best=clampf((a.y-.02)/(a.y-b.y),0.,1.)
  at=a.lerp(b,best)
 if !inside(Vector2(b.x,b.z)):
  var start=Vector2(a.x,a.z)
  var delta=Vector2(b.x-a.x,b.z-a.z)
  for i in normals.size():
   var dot=normals[i].dot(delta)
   if dot<=0.:continue
   var t=(limits[i]-normals[i].dot(start))/dot
   if t>=0 and t<=1. and t<best:
    best=t
    at=a.lerp(b,t)
  if at==null:at=b
 if minf(a.y,b.y)>4.4:return at
 var len2=maxf(.000001,a.distance_squared_to(b))
 var limit=best*best*len2
 for hull in hulls:
  var p=hull.intersects_segment(a,b)
  if p!=null and p.distance_squared_to(a)<limit:
   limit=p.distance_squared_to(a)
   at=p
 return at


# Only three pallets change slots on deployment. The ground, textures and
# large structures stay baked. Every candidate has a walkable ring around it.
var pallets=[]
var sites=[]
var site_cells=[]
var assigned=[]
func prepare_sites():
 var rng=RandomNumberGenerator.new()
 rng.seed=7881+sector_id()
 for i in 250:
  var p=Vector2(rng.randi_range(-int(bounds.x)+5,int(bounds.x)-5),rng.randi_range(-int(bounds.y)+5,int(bounds.y)-5))
  if p.length()<14. or !open(p,4.6):continue
  var clear=true
  for r in sites:
   if r.get_center().distance_squared_to(p)<64.:clear=false
  if !clear:continue
  var rect=Rect2(p-Vector2(1.25,.85),Vector2(2.5,1.7))
  if transit_lane(rect):continue
  sites.append(rect)
  var cells=[]
  for x in range(int(p.x)-2,int(p.x)+3):
   for z in range(int(p.y)-1,int(p.y)+2):cells.append(Vector2i(x,z))
  site_cells.append(cells)
  if sites.size()==10:break
 for j in mini(3,sites.size()):
  var obj=prop("factory_kit/box-wide",Vector3.ZERO,Vector3(2.5,1.28,1.7))
  obj.hide()
  pallets.append(obj)
  obstacles.append(Rect2())
  blockers.append(AABB())
  hulls.append(AABB())
func shuffle_cover():
 if sites.is_empty():prepare_sites()
 for idx in assigned:
  for cell_id in site_cells[idx]:grid.set_point_solid(cell_id,false)
 assigned.clear()
 var choices=range(sites.size())
 choices.shuffle()
 for j in pallets.size():
  var idx=choices[j]
  assigned.append(idx)
  var rect=sites[idx]
  for cell_id in site_cells[idx]:grid.set_point_solid(cell_id,true)
  var obj=pallets[j]
  if !obj.has_meta("anchor"):obj.set_meta("anchor",obj.position)
  obj.position=obj.get_meta("anchor")+Vector3(rect.get_center().x,0,rect.get_center().y)
  obj.show()
  var k=obstacles.size()-pallets.size()+j
  obstacles[k]=rect
  blockers[k]=AABB(Vector3(rect.position.x,-1.,rect.position.y),Vector3(2.5,2.,1.7))
  hulls[k]=AABB(blockers[k].position,Vector3(2.5,2.28,1.7))
 grown_rects.clear()

