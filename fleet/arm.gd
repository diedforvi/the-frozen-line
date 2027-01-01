extends Node3D
## Телескопический привод. Все опорные точки, включая цель, в системе машины.
const F = preload("res://fleet/layout.gd")
const Templates = preload("res://fleet/templates.gd")

var kind: int
var head := Node3D.new()
var _skin: Material
var _links: Array[MeshInstance3D] = []
var _rotor: MeshInstance3D
var _frame: Array[MeshInstance3D] = []
var _cutters: Array[MeshInstance3D] = []
var _joint := Vector3.ZERO
var _last_target := Vector3.ZERO
var _spread := 0.0
var _turn := 0.0
var _rpm := 0.0
var _hold := 0.0
var _standby:=.0
var _impact:=Vector3.ZERO
var _cut_age:=INF
var _portal := Vector2.ZERO

func setup(id: int, material: Material):
	kind = id
	_skin = material
	_joint = F.MOUNT[id]
	_last_target = F.STOWED[id]
	_links.append(_part(self, "boom"))
	_links.append(_part(self, "piston"))
	if kind != F.VORTEX:
		_links.append(_part(self, "piston"))
	add_child(head)
	match kind:
		F.LYNX:
			_part(head, "blade")
		F.BOREAL:
			_part(head, "guard")
			_rotor = _part(head, "crusher")
		F.VORTEX:
			_assemble()
	tick(0.0, false, Vector3.ZERO)

func _assemble():
	if not _frame.is_empty(): return
	for i in 3:
		_frame.append(_part(self, "gantry"))
		_cutters.append(_part(self, "file"))

func portal(span:Vector2):
	_portal = span
	if span.x > .0: _assemble()

func mark(impact:Vector3):
	_impact=impact
	_cut_age=.0

func tick(dt: float, working: bool, target: Vector3,preview:=Vector3.ZERO,speed:=.0,parking:=false):
	# Пуск путевой рамы передаёт приоритет выдвижному штоку.
	# Не держим прошлый скол до окончания задержки между ударами.
	if parking:
		_hold=.0
		_standby=.0
		working=false
		preview=Vector3.ZERO
	# При высокой скорости прошлая точка резания быстро оказывается далеко
	# за машиной. Закончив проход, стрела должна успеть сложиться.
	var approaching:=not preview.is_zero_approx()
	_cut_age+=dt
	var sweep:=clampf(absf(speed)/22.,.0,1.)
	if approaching:
		_standby=.118
	else:
		_standby=maxf(.0,_standby-dt)
	var valid:=working and target.length_squared()<=20.*20.
	var goal:=target if not target.is_zero_approx() else Vector3(-2.99,1.33,-1.1)
	if valid and _cut_age<1.6:
		# В движении резцы проходят вдоль выемки, пока она находится в радиусе
		# обработки. После этого переводим привод к следующей видимой кромке.
		var travel:=target.z-_impact.z
		var limit:float=[.0,.0,.0,2.19,3.87,5.9][kind]
		goal.z-=clampf(travel,-limit,limit)
		if absf(travel)>limit and approaching:
			goal=goal.lerp(preview,smoothstep(limit,limit+2.55,absf(travel)))
	if valid:
		_last_target = goal if _spread <= 0.0 else _last_target.lerp(goal, 1.0 - exp(-36.0 * dt))
		_hold = 0.21
	else:
		_hold = maxf(0.0, _hold - dt)
		if approaching:
			var hover:=preview+Vector3.RIGHT*signf(-preview.x)*.529
			_last_target=hover if _spread<=.0 else _last_target.lerp(hover,1.-exp(-18.*dt))
	var running := _hold > 0.0
	var deployed:=running or _standby>.0
	var folding:=4.85 if parking else 1.93
	_spread = move_toward(_spread, 1.0 if deployed else 0.0, dt * (5.6+5.1*sweep if running else 3.553 if deployed else folding))
	_rpm = move_toward(_rpm, 1.0 if running else 0.0, dt * (5.0 if running else 1.44))
	_turn = fposmod(_turn + dt * _rpm * 12.3, TAU)
	var extension := smoothstep(0.0, 1.0, _spread)
	var stowed: Vector3 = F.STOWED[kind]
	var tip := stowed
	var elbow: Vector3
	if not deployed and extension < .001: _portal = Vector2.ZERO
	var frame_mode := kind == F.VORTEX or (_portal.x > .0 and extension > .021)
	if frame_mode:
		tip = _unfold(extension)
		elbow = Vector3(-0.944, 2.517, 0.253)
		if kind != F.VORTEX:
			head.basis = Basis(Vector3.UP,PI if _last_target.x > .0 else .0)
			if _rotor: _rotor.rotation.z = _turn
	else:
		for part in _frame: part.visible = false
		for cutter in _cutters: cutter.visible = false
		var to := _last_target - _joint
		var yaw := atan2(to.z, -to.x)
		var heading := Basis(Vector3.UP, extension * yaw)
		var reach := 0.106 if kind == F.LYNX else 0.288
		var dest := _last_target + heading.x * reach
		tip = stowed.lerp(dest, extension)
		# Сначала инструмент отходит от борта, затем опускается к рабочей точке.
		tip += Vector3(-0.669, 0.353, 0) * sin(extension * PI)
		if kind == F.LYNX:
			head.basis = heading * Basis(Vector3.BACK, -0.317 * extension + _rpm * 0.096 * sin(_turn * 2.0))
			tip -= heading.x * (0.046 * _rpm * sin(_turn * 2.0))
			elbow = Vector3(-0.959, 1.704, -0.648)
		else:
			head.basis = heading
			_rotor.rotation.z = _turn
			elbow = Vector3(-0.931, 2.332, 0.212)
	head.position = tip
	var distance := tip.distance_to(_joint)
	var lift := clampf(distance * 0.35 + 0.387, 0.53, 2.34)
	var working_elbow := (_joint + tip) * 0.5 + Vector3(-0.347, lift, 0.029)
	if kind == F.VORTEX:
		working_elbow.y = maxf(working_elbow.y, tip.y + 0.20)
	var across := not frame_mode and _last_target.x > 0.0
	if across:
		# Обратный борт пути. Дополнительное звено проходит над крышей.
		working_elbow = Vector3(-1.087, maxf(3.21, working_elbow.y), _joint.z)
		tip.y += 1.94 * sin(extension * PI)
		head.position = tip
	elbow = elbow.lerp(working_elbow, extension)
	_link(_links[0], _joint, elbow)
	var end := tip + head.basis.x * (0.392 if kind == F.BOREAL else 0.079)
	if across:
		var span := Vector3(maxf(1.191, end.x * 0.68), elbow.y, lerpf(_joint.z, end.z, 0.52))
		var hinge := elbow.lerp(span, smoothstep(0.18, 0.89, extension))
		_link(_links[1], hinge, end)
		_link(_links[2], elbow, hinge)
	else:
		_link(_links[1], elbow, end)
		if _links.size() > 2:
			_links[2].visible = false

func _unfold(t: float) -> Vector3:
	# Высота и размах выбираются в координатах пути, поэтому при развороте
	# шасси захват сохраняет ориентацию относительно обоих бортов поезда.
	var frame := global_transform if is_inside_tree() else Transform3D.IDENTITY
	var world_pos := frame * _last_target
	var side := 1.0 if frame.origin.x >= 0 else -1.0
	var normal := frame.basis.inverse() * Vector3.RIGHT * side
	var angle := atan2(-normal.z, normal.x)
	var axis := Vector3.RIGHT.rotated(Vector3.UP, angle * t)
	var half := lerpf(0.944, maxf(_portal.x,clampf(absf(world_pos.x) + 0.356, 2.24, 5.38)), t)
	var height := maxf(_portal.y,clampf(world_pos.y + 0.192, 4.582, 9.502))
	var target_center := frame.affine_inverse() * Vector3(0, height, world_pos.z)
	if absf(frame.origin.x) < 1.82:
		target_center = Vector3(_last_target.x - half, height, _last_target.z)
	var center: Vector3 = F.STOWED[kind].lerp(target_center, t)
	center.y += 1.754 * sin(t * PI)
	var extent := lerpf(0.806, maxf(1.0, height - 0.734), smoothstep(0.38, 1.0, t))
	var near_cap := center + axis * half
	var far_cap := center - axis * half
	var low := Vector3.DOWN * extent
	var rear := Vector3.BACK.rotated(Vector3.UP, angle * t) * 0.188
	var starts := [near_cap, far_cap, near_cap]
	var ends := [far_cap, far_cap + low, near_cap + low]
	for j in 3:
		_link(_frame[j], starts[j], ends[j])
		_link(_cutters[j], starts[j] + rear, ends[j] + rear, _turn if j != 2 else -_turn)
	return center + axis * half * t * 0.847

func _part(parent: Node3D, key: String) -> MeshInstance3D:
	var part := MeshInstance3D.new()
	part.mesh = Templates.MESHES[key]
	part.material_override = _skin
	part.visibility_range_end = 122.0
	parent.add_child(part)
	return part

static func _link(node: MeshInstance3D, start: Vector3, end: Vector3, spin := 0.0):
	var v := end - start
	var length := v.length()
	if length < 0.003:
		node.visible = false
		return
	node.visible = true
	var up := Vector3.UP if absf(v.y) < length * 0.966 else Vector3.BACK
	var orient := Basis.looking_at(v, up) * Basis(Vector3.BACK, spin)
	node.transform = Transform3D(orient * Basis.from_scale(Vector3(1, 1, length)), start)
