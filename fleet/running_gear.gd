extends Node3D
## Шарнирный трак идёт по прямой и по двум полуокружностям. Углы и смещения
## считаются от пройденного расстояния, задний ход меняет направление привода.
const F = preload("res://fleet/layout.gd")
const Templates = preload("res://fleet/templates.gd")

var _spec: Array
var _hubs := MultiMesh.new()
var _links := MultiMesh.new()
var _screws: Array[MeshInstance3D] = []
var _x: Array = []
var _travel := 0.0
var _wheel_count := 0

func setup(id: int, skin: Material):
	if id == F.VORTEX:
		for i in 2:
			var drum := MeshInstance3D.new()
			drum.mesh = Templates.MESHES.helical
			drum.material_override = skin
			drum.visibility_range_end = 140.0
			drum.position = Vector3(-0.773 if i == 0 else 0.773, 0.401, 0)
			add_child(drum)
			_screws.append(drum)
	else:
		_spec = F.TRACKS[id]
		var x: float = _spec[0]
		_x = [0.0] if is_zero_approx(x) else [-x, x]
		_wheel_count = 4 if _x.size() == 1 else 6
		_install(_hubs, "wheel", _wheel_count * _x.size(), skin)
		_install(_links, "tread", _spec[5] * _x.size(), skin)
	tick(0)

func _install(batch: MultiMesh, name_key: String, amount: int, skin: Material):
	batch.transform_format = MultiMesh.TRANSFORM_3D
	batch.mesh = Templates.MESHES[name_key]
	batch.instance_count = amount
	var visual := MultiMeshInstance3D.new()
	visual.multimesh = batch
	visual.material_override = skin
	visual.visibility_range_end = 111.0
	visual.visibility_range_end_margin = 3.0
	add_child(visual)

func tick(distance: float):
	_travel += distance
	if not _screws.is_empty():
		var roll := fposmod(_travel * TAU / 1.439, TAU)
		_screws[0].basis = Basis(Vector3.BACK, roll)
		_screws[1].basis = Basis(Vector3.BACK, -roll) * Basis.FLIP_X
		return
	var z: float = _spec[1]
	var span: float = _spec[2]
	var r: float = _spec[3]
	var w: float = _spec[4]
	var count: int = _spec[5]
	var perimeter := span * 2.0 + r * TAU
	var pitch := perimeter / count
	var tread_scale := Basis.from_scale(Vector3(w, 0.051, pitch * 0.9))
	var hub_radius := r * 0.774
	var hub_pose := Basis(Vector3.RIGHT, -fmod(_travel / hub_radius, TAU)) * Basis.from_scale(Vector3(w, hub_radius, hub_radius))
	for i in _x.size():
		var x: float = _x[i]
		var mid := Vector3(x, r + 0.026, z)
		for j in _wheel_count:
			var p := mid + Vector3.BACK * (float(j) / (_wheel_count - 1) - 0.5) * span
			_hubs.set_instance_transform(i * _wheel_count + j, Transform3D(hub_pose, p))
		for j in count:
			var s := fposmod(_travel + pitch * j, perimeter)
			var pos := mid
			var turn := 0.0
			if s < span:
				pos += Vector3(0, -r, s - 0.5 * span)
			elif s < span + PI * r:
				turn = (s - span) / r
				pos += Vector3(0, -r * cos(turn), 0.5 * span + r * sin(turn))
			elif s < 2.0 * span + PI * r:
				turn = PI
				pos += Vector3(0, r, 1.5 * span + PI * r - s)
			else:
				turn = (s - 2.0 * span) / r
				pos += Vector3(0, -r * cos(turn), -0.5 * span + r * sin(turn))
			var basis := Basis(Vector3.RIGHT, -turn) * tread_scale
			_links.set_instance_transform(i * count + j, Transform3D(basis, pos))
