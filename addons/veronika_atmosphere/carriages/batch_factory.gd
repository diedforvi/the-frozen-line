extends RefCounted

var _mesh_library: Dictionary = {}

func _init() -> void:
	var mat := StandardMaterial3D.new()
	mat.vertex_color_use_as_albedo = true
	mat.vertex_color_is_srgb = true
	mat.roughness = 0.84
	mat.metallic = 0.16
	var box := BoxMesh.new()
	box.material = mat
	var rod := CylinderMesh.new()
	rod.height = 1.0
	rod.top_radius = 0.5
	rod.bottom_radius = 0.5
	rod.radial_segments = 8
	rod.rings = 0
	rod.material = mat
	var plate := _chamfered_sheet()
	plate.surface_set_material(0,mat)
	_mesh_library = {&"box":box,&"rod":rod,&"plate":plate}

func populate(container: Node3D, parts: Array) -> void:
	var grouped := {}
	for item in parts:
		var shape: StringName = item[0]
		if not grouped.has(shape):
			grouped[shape] = []
		grouped[shape].append(item)
	for shape: StringName in grouped:
		var items: Array = grouped[shape]
		var mesh_out := MultiMesh.new()
		mesh_out.transform_format = MultiMesh.TRANSFORM_3D
		mesh_out.use_colors = true
		mesh_out.mesh = _mesh_library[shape]
		mesh_out.instance_count = items.size()
		for i in range(items.size()):
			mesh_out.set_instance_transform(i,items[i][1])
			mesh_out.set_instance_color(i,items[i][2])
		var draw := MultiMeshInstance3D.new()
		draw.name = "Parts_" + str(shape)
		draw.multimesh = mesh_out
		draw.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		draw.gi_mode = GeometryInstance3D.GI_MODE_DISABLED
		container.add_child(draw)

static func _add_tri(s: SurfaceTool, a: Vector3, b: Vector3, c: Vector3, n: Vector3) -> void:
	var vs: Array[Vector3] = [a,b,c]
	# Godot's front face is clockwise.
	if (b-a).cross(c-a).dot(n)>0.0:
		vs = [a,c,b]
	for v in vs:
		s.set_normal(n)
		s.add_vertex(v)

static func _chamfered_sheet() -> ArrayMesh:
	# A shallow octagonal sheet with folded edges, final thickness from instance.
	var ring := PackedVector2Array([Vector2(-0.5,-0.41),Vector2(-0.38,-0.5),
		Vector2(0.38,-0.5),Vector2(0.5,-0.41),Vector2(0.5,0.41),
		Vector2(0.38,0.5),Vector2(-0.38,0.5),Vector2(-0.5,0.41)])
	var s := SurfaceTool.new()
	s.begin(Mesh.PRIMITIVE_TRIANGLES)
	for i in range(ring.size()):
		var p := ring[i]
		var q := ring[(i+1)%ring.size()]
		var a := Vector3(0.5,p.x,p.y)
		var b := Vector3(0.5,q.x,q.y)
		var c := Vector3(-0.5,p.x,p.y)
		var d := Vector3(-0.5,q.x,q.y)
		_add_tri(s,Vector3(0.5,0,0),a,b,Vector3.RIGHT)
		_add_tri(s,Vector3(-0.5,0,0),c,d,Vector3.LEFT)
		var n := Vector3(0,q.y-p.y,-(q.x-p.x)).normalized()
		_add_tri(s,a,c,b,n)
		_add_tri(s,c,d,b,n)
	s.index()
	return s.commit()
