## Геометрия бытовых композиций: создаётся один раз для каждого сочетания.
## Глухие цвета без свечения, эти предметы не являются подсказками.
extends RefCounted

const STYLES := [&"tea_break", &"drying_mittens", &"brush_rack"]
const WOOD := Color("#6a4b39")
const END_GRAIN := Color("#997451")
const IRON := Color("#46575b")
const ENAMEL := Color("#729290")
const CREAM := Color("#d0bd9b")
const WOOL := Color("#875554")
const STRAW := Color("#ad8d58")
var _meshes: Dictionary = {}
var _mats: Dictionary = {}
var _primitives: Dictionary = {}
var _parts: Dictionary = {}

func _mat(c: Color) -> StandardMaterial3D:
	if not _mats.has(c):
		var m := StandardMaterial3D.new()
		m.albedo_color = c
		m.roughness = 0.92
		_mats[c] = m
	return _mats[c]

func _primitive(id: StringName) -> PrimitiveMesh:
	if not _primitives.has(id):
		var mesh: PrimitiveMesh
		match id:
			&"round":
				var s := SphereMesh.new()
				s.radial_segments = 12
				s.rings = 6
				s.radius = 0.5
				s.height = 1.0
				mesh = s
			&"tube":
				var c := CylinderMesh.new()
				c.top_radius = 0.5
				c.bottom_radius = 0.5
				c.radial_segments = 12
				c.rings = 0
				mesh = c
				c.height = 1.0
			&"ring":
				var t := TorusMesh.new()
				t.inner_radius = 0.425
				t.outer_radius = 0.5
				t.rings = 16
				t.ring_segments = 6
				mesh = t
			_:
				mesh = BoxMesh.new()
		_primitives[id] = mesh
	return _primitives[id]

func _part(id: StringName, p: Vector3, size: Vector3, c: Color, angles := Vector3.ZERO) -> void:
	if not _parts.has(c):
		var st := SurfaceTool.new()
		st.begin(Mesh.PRIMITIVE_TRIANGLES)
		st.set_material(_mat(c))
		_parts[c] = st
	var tr := Transform3D(Basis.from_euler(angles).scaled_local(size), p)
	_parts[c].append_from(_primitive(id), 0, tr)

func _rod(a: Vector3, b: Vector3, diameter: float, color: Color) -> void:
	var direction := b - a
	var length := direction.length()
	if length < 0.001:
		return
	if not _parts.has(color):
		var st := SurfaceTool.new()
		st.begin(Mesh.PRIMITIVE_TRIANGLES)
		st.set_material(_mat(color))
		_parts[color] = st
	var rot := Basis(Quaternion(Vector3.UP, direction / length))
	_parts[color].append_from(_primitive(&"tube"), 0, Transform3D(rot.scaled_local(Vector3(diameter, length, diameter)), (a + b) * 0.5))

func _bake(id: String, build: Callable) -> Mesh:
	if _meshes.has(id):
		return _meshes[id]
	_parts.clear()
	build.call()
	var out := ArrayMesh.new()
	for color in _parts:
		var st: SurfaceTool = _parts[color]
		st.commit(out)
	_meshed(id, out)
	return out

func _meshed(id: String, result: Mesh) -> void:
	_meshes[id] = result
	_parts.clear()

func _show(parent: Node3D, id: String, mesh: Mesh, p := Vector3.ZERO) -> MeshInstance3D:
	var piece := MeshInstance3D.new()
	piece.name = id
	piece.mesh = mesh
	piece.position = p
	piece.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	parent.add_child(piece)
	return piece

func build(style: StringName, variation: int) -> Dictionary:
	if style not in STYLES:
		return {}
	var base := Node3D.new()
	base.name = "StationLifeVisual"
	# These compact composites have no behavior of their own.
	var moving: Array[Node3D] = []
	var variant := posmod(variation, 3)
	match style:
		&"tea_break":
			_show(base, "TeaCrate", _bake("tea_%s" % variant, _tea.bind(variant)))
			var steam := _show(base, "Steam", _steam(), Vector3(0.167, 0.665, -0.03))
			moving.append(steam)
		&"drying_mittens":
			_show(base, "DryingRack", _bake("rack", _rack))
			for i in 2:
				var p := Vector3(-0.15 + i * 0.265, 1.08, -0.03)
				var hand := _show(base, "Mitten%s" % i, _bake("wool_%s_%s" % [variant,i], _mitten.bind(variant, i)), p)
				moving.append(hand)
		&"brush_rack":
			_show(base, "BrushStand", _bake("entry", _entry))
			var brush := _show(base, "Brush", _bake("brush_%s" % variant, _brush.bind(variant)), Vector3(0.04, 1.25, -0.07))
			moving.append(brush)
	return {"visual":base, "parts":moving}

func _accent(v: int) -> Color:
	return [WOOL, Color("#657f79"), Color("#827759")][posmod(v,3)]

func _tea(v: int) -> void:
	# Low wooden crate, crossed strapping and spaced boards.
	for x in [-0.31, 0.31]:
		for z in [-0.175, 0.175]:
			_part(&"box", Vector3(x,0.245,z), Vector3(0.05,0.48,0.05), END_GRAIN)
	for y in [0.105, 0.27, 0.435]:
		for z in [-0.192, 0.192]:
			_part(&"box", Vector3(0,y,z), Vector3(0.67,0.145,0.025), WOOD)
		for x in [-0.335,0.335]:
			_part(&"box", Vector3(x,y,0), Vector3(0.024,0.145,0.40), WOOD)
	for z in [-0.14, 0.0, 0.14]:
		_part(&"box", Vector3(0,0.525,z), Vector3(0.7,0.055,0.127), END_GRAIN)
	# Ribbed thermos and narrow insulated stopper. Diameter/height distinct from pail or resource.
	_part(&"tube", Vector3(-0.13,0.728,0.035), Vector3(0.148,0.35,0.148), _accent(v))
	_part(&"round", Vector3(-0.13,0.904,0.035), Vector3(0.147,0.065,0.147), _accent(v))
	_part(&"tube", Vector3(-0.13,0.95,0.035), Vector3(0.095,0.075,0.095), IRON)
	for y in [0.57,0.607,0.835,0.865]:
		_part(&"ring", Vector3(-0.13,y,0.035), Vector3(0.154,0.12,0.154), IRON)
	# Enamel cup, lip, tea surface and side handle.
	_part(&"tube", Vector3(0.167,0.61,-0.03), Vector3(0.12,0.105,0.12), CREAM)
	_part(&"ring", Vector3(0.167,0.662,-0.03), Vector3(0.124,0.06,0.124), IRON)
	_part(&"tube", Vector3(0.167,0.663,-0.03), Vector3(0.104,0.003,0.104), Color("#5d4634"))
	_part(&"ring", Vector3(0.24,0.616,-0.03), Vector3(0.078,0.12,0.082), CREAM, Vector3(PI*0.5,0,0))

func _rack() -> void:
	for x in [-0.31, 0.31]:
		_part(&"box", Vector3(x,0.555,0.0), Vector3(0.045,1.08,0.045), WOOD)
		_part(&"box", Vector3(x,0.025,0), Vector3(0.072,0.045,0.34), END_GRAIN)
	_part(&"box", Vector3(0,1.09,0), Vector3(0.71,0.045,0.046), END_GRAIN)
	_part(&"box", Vector3(0,0.21,0.01), Vector3(0.64,0.043,0.043), WOOD)
	for x in [-0.15,0.115]:
		_part(&"box", Vector3(x,1.10,-0.031), Vector3(0.025,0.064,0.029), CREAM, Vector3(0,0,0.05))

func _mitten(v: int, side: int) -> void:
	var tint := _accent(v)
	var s := 1.0 if side == 0 else -1.0
	# Hanging by cuff, palms down: narrow welt, oval palm, bent thumb and fair-isle chevrons.
	_part(&"round", Vector3(0,-0.13,0), Vector3(0.143,0.196,0.076), tint)
	_part(&"box", Vector3(0,-0.044,0), Vector3(0.108,0.074,0.056), tint.darkened(0.18))
	_part(&"round", Vector3(0.067*s,-0.115,-0.006), Vector3(0.059,0.099,0.058), tint, Vector3(0,0,0.58*s))
	for x in [-0.042,-0.021,0.0,0.021,0.042]:
		_part(&"box", Vector3(x,-0.046,-0.028), Vector3(0.006,0.051,0.004), tint.lightened(0.12))
	for j in [-1,0,1]:
		var x := float(j)*0.031
		var z := -0.029 if j!=0 else -0.038
		_rod(Vector3(x-0.013,-0.119,z),Vector3(x,-0.134,z-0.001),0.008,CREAM)
		_rod(Vector3(x,-0.134,z-0.001),Vector3(x+0.013,-0.119,z),0.008,CREAM)

func _entry() -> void:
	# Stable narrow peg-rack beside an entrance; never placed automatically in passages.
	for x in [-0.17,0.17]:
		_part(&"box", Vector3(x,0.64,0.05), Vector3(0.046,1.25,0.06), WOOD)
		_part(&"box", Vector3(x,0.026,0.025), Vector3(0.08,0.052,0.30), IRON)
	_part(&"box", Vector3(0,1.255,0.04),Vector3(0.421,0.09,0.06),END_GRAIN)
	_part(&"box", Vector3(0,0.2,0.05),Vector3(0.356,0.055,0.04),WOOD)
	_rod(Vector3(0.04,1.24,0.01),Vector3(0.04,1.27,-0.07),0.022,IRON)

func _brush(v: int) -> void:
	# Birch-handled boot brush, bundled straw with slightly irregular cut edge.
	_part(&"ring",Vector3(0,-0.037,0),Vector3(0.055,0.10,0.09),IRON,Vector3(PI*0.5,0,0))
	_part(&"tube",Vector3(0,-0.39,0),Vector3(0.032,0.66,0.032),END_GRAIN)
	_part(&"round",Vector3(0,-0.782,0),Vector3(0.116,0.25,0.072),STRAW)
	for i in 11:
		var t := float(i-5)/5.0
		var expanse := 0.083
		var end_y := -1.025 + 0.022*absf(t) + 0.006*float(posmod(i+v,3))
		_rod(Vector3(t*0.038,-0.77,-0.016),Vector3(t*expanse,end_y,-0.019 + 0.007*cos(float(i))),0.018,STRAW if i%3 else STRAW.darkened(0.15))
	for y in [-0.77,-0.795]:
		_part(&"round",Vector3(0,y,0),Vector3(0.122,0.03,0.077),_accent(v))

func _steam() -> Mesh:
	if _meshes.has("steam"):
		return _meshes["steam"]
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var mat := StandardMaterial3D.new()
	mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	mat.vertex_color_use_as_albedo = true
	mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	mat.cull_mode = BaseMaterial3D.CULL_DISABLED
	st.set_material(mat)
	for w in 2:
		var prev := PackedVector3Array()
		var old_alpha := 0.0
		for i in 13:
			var u := float(i) / 12.0
			var x := (sin(u * 7.0 + w*1.6)*0.022*u + 0.025*u + 0.01*w)
			var z := (cos(u * 7.0 + w*0.8)*0.015*u - 0.008*w)
			var half_w := 0.001 + 0.010*sin(PI*u)
			var center := Vector3(x, 0.015+u*(0.19-0.025*w),z)
			var angle := u*PI + float(w)*1.3
			var side := Vector3(cos(angle),0,sin(angle))*half_w
			var cur := PackedVector3Array([center-side,center+side])
			var alpha := 0.19 * sin(PI*u)
			if i:
				for pair in [[prev[0],old_alpha],[cur[0],alpha],[prev[1],old_alpha],[prev[1],old_alpha],[cur[0],alpha],[cur[1],alpha]]:
					st.set_color(Color(0.93,0.97,0.98,pair[1]))
					st.set_normal(Vector3.BACK)
					st.add_vertex(pair[0])
			prev = cur
			old_alpha = alpha
	_meshes["steam"] = st.commit()
	return _meshes["steam"]
