extends Node3D
# An extra visibility bit, shared by the campaign ground and the cover camera.
# Normal views keep the original bit and the full scene.
const PLATE_GROUND=1<<18
const PLATE_SITE=1<<17
var materials={}
var game_font:Font
var blockers=[]
var obstacles=[]
func material(color: String, emission: float=0.0) -> StandardMaterial3D:
 var key=color+str(emission)
 if materials.has(key):return materials[key]
 var m=StandardMaterial3D.new();m.albedo_color=Color(color);m.roughness=.65
 if emission>0:m.emission_enabled=true;m.emission=Color(color);m.emission_energy_multiplier=emission
 materials[key]=m;return m
func box(pos: Vector3, size: Vector3, color: String) -> MeshInstance3D:
 var n=MeshInstance3D.new();var mesh=BoxMesh.new();mesh.size=size;n.mesh=mesh;n.position=pos;n.material_override=material(color);add_child(n);return n
func cylinder(pos: Vector3, radius: float, height: float, color: String) -> MeshInstance3D:
 var n=MeshInstance3D.new();var mesh=CylinderMesh.new();mesh.top_radius=radius;mesh.bottom_radius=radius;mesh.height=height;mesh.radial_segments=12;n.mesh=mesh;n.position=pos;n.material_override=material(color);add_child(n);return n
var world_env:WorldEnvironment
var sky_mat:ShaderMaterial
var fill_light:DirectionalLight3D
var deck_paint:ShaderMaterial
var deck_tile:MeshInstance3D
var deck_live:ShaderMaterial
var deck_polished:ShaderMaterial

# Prebuilt variants share all three textures. Carry the active stripe gain
# across the mode switch, including warm-up, tutorial and demo transitions.
func select_deck_finish(display:bool):
 var next:ShaderMaterial=deck_polished if display else deck_live
 if next==deck_paint:return
 var gain=deck_paint.get_shader_parameter("lane_gain")
 if gain!=null:next.set_shader_parameter("lane_gain",gain)
 deck_paint=next
 deck_tile.material_override=next

var prop_materials:Array=[]
func environment_scene():
 world_env=WorldEnvironment.new()
 var res=Environment.new()
 res.background_mode=Environment.BG_SKY
 res.ambient_light_source=Environment.AMBIENT_SOURCE_COLOR
 res.tonemap_mode=Environment.TONE_MAPPER_ACES
 res.tonemap_white=1.8
 if RenderingServer.get_current_rendering_method()=="gl_compatibility":
  res.tonemap_exposure=.86
  res.glow_enabled=false
 else:
  res.tonemap_exposure=.88
  res.glow_enabled=true
  res.glow_bloom=.03
  res.glow_intensity=.16
  res.glow_strength=.78
  res.glow_hdr_threshold=1.45
  res.glow_blend_mode=Environment.GLOW_BLEND_MODE_SCREEN
  for level in 7:res.set_glow_level(level,[.55,.25,.10,0.,0.,0.,0.][level])
 res.fog_enabled=true
 res.fog_sky_affect=.12
 res.sky=Sky.new()
 sky_mat=ShaderMaterial.new()
 sky_mat.shader=preload("res://shaders/horizon.gdshader")
 res.sky.sky_material=sky_mat
 res.reflected_light_source=Environment.REFLECTION_SOURCE_SKY
 res.sky.radiance_size=Sky.RADIANCE_SIZE_128
 world_env.environment=res
 add_child(world_env)
 var sun=DirectionalLight3D.new()
 sun.shadow_enabled=true
 sun.directional_shadow_mode=DirectionalLight3D.SHADOW_ORTHOGONAL
 sun.directional_shadow_max_distance=41
 sun.shadow_bias=.04
 sun.layers|=PLATE_GROUND
 add_child(sun)
 fill_light=DirectionalLight3D.new()
 fill_light.rotation_degrees=Vector3(-25,145,0)
 fill_light.shadow_enabled=false
 fill_light.layers|=PLATE_GROUND
 add_child(fill_light)
# The solid deck overlaps the slab top by 0.025 m vertically. Keep the lip,
# side walls and underside. Do not shade a second full slab under the deck.
func quay_shell():
 var slab=box(Vector3(0,-.32,0),Vector3(72,.55,54),"b7c2c0")
 var a=slab.mesh.surface_get_arrays(0)
 var v=a[Mesh.ARRAY_VERTEX]
 var normals=a[Mesh.ARRAY_NORMAL]
 var idx=a[Mesh.ARRAY_INDEX]
 var kept=PackedInt32Array()
 for i in range(0,idx.size(),3):
  if normals[idx[i]].y<.99:kept.append_array(idx.slice(i,i+3))
 var first=v.size()
 # Inset the opening 5 cm from the deck edge to cover raster precision.
 for q in [Vector2(-1,-1),Vector2(1,-1),Vector2(1,1),Vector2(-1,1)]:
  v.append(Vector3(q.x*36.,.275,q.y*27.))
  v.append(Vector3(q.x*35.70,.275,q.y*26.70))
  normals.append(Vector3.UP)
  normals.append(Vector3.UP)
 for j in 4:
  var b=first+2*j
  var c=first+2*((j+1)%4)
  kept.append_array(PackedInt32Array([b,c,c+1,b,c+1,b+1]))
 var surface=[]
 surface.resize(Mesh.ARRAY_MAX)
 surface[Mesh.ARRAY_VERTEX]=v
 surface[Mesh.ARRAY_NORMAL]=normals
 surface[Mesh.ARRAY_INDEX]=kept
 var mesh=ArrayMesh.new()
 mesh.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES,surface)
 slab.mesh=mesh


# The entire harbor deck and all paint samples fit inside this lattice.
# Interpolate the same noise corners in hardware instead of hashing them per pixel.
func deck_lattice():
 var img=Image.create(160,160,false,Image.FORMAT_RH)
 var axis=Vector2(.06711,.00583)
 for y in 160:
  for x in 160:
   var a=Vector2(x-80,y-80).dot(axis)
   var h=52.982*(a-floorf(a))
   img.set_pixel(x,y,Color(h-floorf(h),0.,0.))
 return ImageTexture.create_from_image(img)

func harbor_scene(packed=false):
 # Original triangles split into four independently culled sea strips.
 # The two tower rows are already in world space, including the wharf offset.
 add_child(preload("res://assets/kit/port_horizon.scn").instantiate())
 if !packed:quay_shell()
 var deck=box(Vector3(0,-.03,0),Vector3(71.5,.08,53.5),"909f9e")
 deck.material_override=ShaderMaterial.new()
 deck.material_override.shader=preload("res://shaders/deck.gdshader")
 deck_paint=deck.material_override
 # Opaque subjects first. Keep all lighting, depth writes and shadows.
 deck_paint.render_priority=110
 deck_paint.set_shader_parameter("wear_lut",deck_lattice())
 deck_paint.set_shader_parameter("terrain",preload("res://assets/finish/ground/ground_0.png"))
 deck_paint.set_shader_parameter("relief",preload("res://assets/kit/concrete_floor_damaged_01_nor_gl.jpg"))
 deck_tile=deck
 deck_live=deck_paint
 deck_polished=ShaderMaterial.new()
 deck_polished.shader=preload("res://shaders/deck_stand.gdshader")
 deck_polished.render_priority=deck_live.render_priority
 for channel in ["terrain","relief","wear_lut"]:
  deck_polished.set_shader_parameter(channel,deck_live.get_shader_parameter(channel))
 if !packed:
  for x in [-34,34]:
   box(Vector3(x,.04,0),Vector3(.12,.01,52),"c99c35")
   for z in range(-25,27,2):
    box(Vector3(x+(-.9 if x<0 else .9),.30,z),Vector3(.14,.65,.14),"425b64")
   box(Vector3(x+(-.9 if x<0 else .9),.65,0),Vector3(.07,.07,52),"526c74")
  for i in 9:
   var x=-12+i*3
   box(Vector3(x,.04,9.2),Vector3(1.4,.012,.13),"cf9c32")
  for data in [[Vector3(-12,1.1,-9),"2b5f72"],[Vector3(-8,1.1,-9),"a85b34"],[Vector3(-12,3.3,-9),"b59c52"],[Vector3(11,1.1,9),"39787b"],[Vector3(7,1.1,9),"ae5637"]]:
   var p:Vector3=data[0];box(p,Vector3(3.5,2.15,2.3),data[1]);for j in 9:box(p+Vector3(-1.5+j*.37,0,1.17),Vector3(.04,1.95,.035),"e0c59d" if data[1]=="ae5637" else "537681")
 for x in [-9,9]:
  obstacles.append(Rect2(x-.55,-1.55,1.1,1.1))
  if packed:continue
  cylinder(Vector3(x,.3,-1),.40,.6,"536873");cylinder(Vector3(x,.62,-1),.43,.07,"e3bf55")
  box(Vector3(x,.1,-1),Vector3(1.1,.12,1.1),"a7b2ad")
 var wharf=get_child_count()
 if !packed:
  for x in [-11,11]:
   box(Vector3(x,3,-16),Vector3(.6,6,.7),"bf8c2f");box(Vector3(x,6,-14),Vector3(.45,.5,9),"c7993c");box(Vector3(x,3,-11),Vector3(.045,6,.045),"4c6671");box(Vector3(x,1.6,-11),Vector3(.5,.25,.35),"354d5b")
  box(Vector3(0,.5,-24),Vector3(16,1.3,4),"455e70");box(Vector3(2,2,-24),Vector3(4,2,2.7),"e3e5d5");box(Vector3(2,3.7,-24),Vector3(.14,2.1,.14),"526f7c")
  for i in 6:
   box(Vector3(-20-i*4,2+i%3,-35),Vector3(3,4+i%3*2,4),"89adb8")
  for i in range(wharf,get_child_count()):get_child(i).position.z-=14.
  for x in [-35,35]:
   cylinder(Vector3(x,1.3,6),.12,2.6,"867855")
   for j in 5:
    var leaf=box(Vector3(x,2.7,6),Vector3(2.2,.10,.45),"639666");leaf.rotation.y=j*TAU/5;leaf.rotation.z=.20
  for i in 14:
   var stripe=box(Vector3(-10+i*1.5,.042,7.6),Vector3(.65,.015,.28),"c9a043");stripe.rotation.y=-.55
 var label=Label3D.new();label.text="07    /    HARBOR";label.font=game_font;label.font_size=100;label.pixel_size=.009;label.modulate=Color("dbe7dc");label.position=Vector3(1,.08,5);label.rotation.x=-PI/2;label.no_depth_test=false;add_child(label)
 if !packed:
  for i in 5:
   box(Vector3(-3+i*1.2,.045,-8),Vector3(.65,.015,.65),"f5efe0")
 for p in [Vector3(-12,0,-9),Vector3(-8,0,-9),Vector3(11,0,9),Vector3(7,0,9)]:
  obstacles.append(Rect2(p.x-1.75,p.z-1.15,3.5,2.3))
 for p in [Vector3(-4.8,0,-2.85),Vector3(4.8,0,2.85)]:
  obstacles.append(Rect2(p.x-1.25,p.z-.54,2.5,1.08))
  if packed:continue
  box(p+Vector3.UP*.67,Vector3(2.5,1.34,1.08),"304650")
  box(p+Vector3.UP*1.36,Vector3(2.52,.08,1.09),"8ea8ae")
  for sign_x in [-1,1]:
   box(p+Vector3(sign_x*1.06,.66,0),Vector3(.17,1.39,1.14),"d48a28")
  for j in 5:box(p+Vector3(-.7+.35*j,.72,.55),Vector3(.24,.92,.04),"536778")
 if packed:return
 wharf=get_child_count()
 for x in [-11,11]:
  box(Vector3(x,5.6,-16),Vector3(1.45,1.48,1.3),"cc7e1f")
  box(Vector3(x,5.82,-15.31),Vector3(1.24,.57,.1),"22516a")
  box(Vector3(x,7.1,-16),Vector3(.26,2.3,.26),"c27c1c")
  for i in 2:
   var brace=box(Vector3(x,7,-13.86-i*4.2),Vector3(.08,.09,4.68),"323e51")
   brace.rotation.x=.45 if i==0 else -.45
 for i in 13:
  var x=-33+i*5.6
  var h=4.+sin(i*3.73)*2.8
  box(Vector3(x,h+.25,-45),Vector3(2.,.5,3.),"84a4bd")
 for i in 6:
  box(Vector3(i*2.-6.,1.44,-23.4),Vector3(1.93,.97,1.12),["993f28","216278","b8852e"][i%3])
 for i in 2:
  box(Vector3(2.,2.55,-22.6-i*.07),Vector3(3.5,.4,.08),"1b3e51")
 for i in 8:
  box(Vector3(-14.+i*4,.19,-12.7),Vector3(1.94,.36,.32),"ecb643")
  box(Vector3(-12.+i*4,.19,-12.7),Vector3(1.94,.36,.32),"243e52")
 # The waterline, bridge, windows and hatch coamings share the cargo hull.
 box(Vector3(0,-.17,-24),Vector3(16.05,.32,4.03),"933629")
 box(Vector3(0,1.13,-24),Vector3(16.05,.11,4.03),"d9e5e1")
 box(Vector3(2,3.03,-24),Vector3(4.32,.18,2.93),"24374b")
 box(Vector3(2,1.83,-22.59),Vector3(4.1,.14,.15),"cf6336")
 box(Vector3(2,4.21,-24),Vector3(1.47,.085,.15),"4e6876")
 for i in 6:
  box(Vector3(2.9+i*.24,2.12,-22.57),Vector3(.11,.17,.15),"283d55")
 for i in 16:
  box(Vector3(-7.55+i,.79,-21.985),Vector3(.29,.15,.05),"192f49")
 for x in [-7.5,6.8]:
  box(Vector3(x,.5,-21.89),Vector3(.22,1.1,.16),"879da8")
  box(Vector3(x,1.46,-22.3),Vector3(.23,.56,.26),"d9e4dd")
 for i in 4:
  box(Vector3(-6.+i*1.94,2.33,-23.6),Vector3(1.9,.85,1.75),["8f412a","1d667b","b59445","b05638"][i])
 for i in range(0,8,2):
  var x=-16.+i*4.7
  var h=4.+3.8*absf(sin(1.8*i))
  var tower_center=Vector3(x,h*.5,-54.-i%3*4.)
  box(tower_center+Vector3(0,h*.5+.92,0),Vector3(.11,1.84,.11),"597288")
 for i in range(wharf,get_child_count()):get_child(i).position.z-=14.
 for x in [-4.8,4.8]:
  var z=-2.85 if x<0 else 2.85
  for j in 4:
   var marker=box(Vector3(x-.47+j*.31,1.416,z),Vector3(.16,.026,.68),"f2aa39")
   marker.rotation.y=-.49
  for sign_z in [-1,1]:
   box(Vector3(x,.32,z+sign_z*.55),Vector3(1.87,.095,.05),"f3a436")
