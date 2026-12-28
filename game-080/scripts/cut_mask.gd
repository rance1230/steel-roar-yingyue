extends MeshInstance3D
# Submit depth only under the opaque 19-unit letterbox strips. The existing
# progress bar belongs to exactly the same HUD branch as those two strips.
# A hidden ancestor, a pause, a resize or the end of the cut closes the mask.
func attach(cam:Camera3D,hud:Control,progress_strip:Control):
 name="CutMask"
 hide()
 var positions=PackedVector3Array()
 for side in [-1.,1.]:
  var a=Vector3(-1.,side,1.)
  var b=Vector3(-1.,side,0.)
  var c=Vector3(1.,side,0.)
  var d=Vector3(1.,side,1.)
  positions.append_array(PackedVector3Array([a,b,c,c,d,a]))
 var arrays=[]
 arrays.resize(Mesh.ARRAY_MAX)
 arrays[Mesh.ARRAY_VERTEX]=positions
 mesh=ArrayMesh.new()
 mesh.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES,arrays)
 cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
 var paint=ShaderMaterial.new()
 paint.shader=preload("res://shaders/cut_mask.gdshader")
 paint.render_priority=-128
 material_override=paint
 position=Vector3(0.,0.,-1.)
 extra_cull_margin=8.
 cam.add_child(self)
 hud.resized.connect(hide)
 progress_strip.visibility_changed.connect(sync_strip.bind(hud,progress_strip))

func sync_strip(hud:Control,progress_strip:Control):
 if progress_strip.is_visible_in_tree():
  under_cover(hud)
 else:
  hide()

func under_cover(hud:Control):
 # Keep a guard band for raster rounding and MSAA. Fall back to drawing the
 # whole image for tiny windows, a cropped canvas or a hidden HUD.
 var size=hud.get_viewport_rect().size
 if !hud.is_visible_in_tree() or hud.position!=Vector2.ZERO or !size.is_equal_approx(hud.size) or size.y<128. or get_viewport().get_window().size.y<384:
  hide()
  return
 material_override.set_shader_parameter("inset",35./size.y)
 show()
